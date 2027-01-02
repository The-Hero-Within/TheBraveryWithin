extends Node2D
class_name BattleController

## How long a turn shows "too afraid" before it passes.
const FROZEN_TURN_SECONDS := 1.2

signal battle_won
signal battle_lost
signal wave_won(wave_number: int, total_waves: int)
signal waiting_for_next_wave(next_wave_number: int, total_waves: int)
signal next_wave_revealed(next_wave_number: int, total_waves: int)
signal turn_started(actor: BattleActor, is_player: bool)
## `result` keys: landed_hit, any_crit, is_combo, and minigame ("none", "missed", "hit" or "perfect").
signal move_finished(attacker: BattleActor, target: BattleActor, move: BattleMoveData, result: Dictionary)
signal dodge_finished(target: BattleActor, dodged: bool)
signal minigame_starting(attacker: BattleActor, move: BattleMoveData)

@onready var turn_ring: TurnIndicator = $TurnRing
@onready var camera: Camera2D = $Camera2D
@onready var battle_ui: BattleUI = $BattleUI
@onready var camera_rig: BattleCameraRig = $BattleCameraRig
@onready var camera_pan: BattleCameraPan = $BattleCameraPan
@onready var ui_combat_toggle: BattleUiCombatToggle = $BattleUiCombatToggle
@onready var targeting_fade: BattleTargetingFade = $BattleTargetingFade

var battle_logic   # BattleLogic
var wave_manager   # WaveManager
var _minigame: MiniGame
var _attack_minigame: BattleAttackMinigame
var _fan_shot_rings: BattleFanShotRings
var _fan_shot_attack: BattleFanShotAttack
var _combo_chain: BattleComboChain
var _defense_minigame: BattleDefenseMinigame
var _combat_apply: BattleCombatApply
var _animation_speed: BattleAnimationSpeed
var wait_point: BattleWaitPoint
var party_inventory: BattlePartyInventory
var party_gold: BattlePartyGold

@export var encounter_data: Resource
@export var intended_wave_count: int = 1
@export var target_click_radius: float = 32.0
@export var battle_camera_zoom: Vector2 = UILayoutConstants.BATTLE_CAMERA_ZOOM
@export_range(0.0, 0.35, 0.01) var battle_camera_turn_blend: float = UILayoutConstants.BATTLE_CAMERA_TURN_BLEND
@export var battle_camera_ease_seconds: float = UILayoutConstants.BATTLE_CAMERA_EASE_SECONDS
@export_file("*.tscn") var next_scene_path: String = "res://Scenes/FreeRoam.tscn"

var battle_active: bool = false
var player_actors: Array[BattleActor] = []
var enemy_actors: Array[BattleActor] = []
var turn_times: Dictionary = {}
var turn_order: Array[BattleActor] = []
var turn_index: int = 0
var _turn_serial: int = 0
var _turn_random_ranks: Dictionary = {}
var current_actor: BattleActor = null
## While set and still standing, every enemy attacks this teammate. Lessons use it.
var enemy_target_override: BattleActor = null
var menu_mode: String = "main"
var _hold_camera_on_arrived_wave: bool = false
var pending_attacker: BattleActor = null
var selected_move: BattleMoveData = null
var selected_item: BattleItemData = null
var item_turn_use: BattleItemTurnUse
var target_candidates: Array[BattleActor] = []
var last_fallen_player: BattleActor = null

## The tutorial fight turns combos off.
var combos_enabled: bool = true

# Combo state — reset each turn
var _combo_active: bool = false

func _ready() -> void:
	battle_logic = preload("res://Scripts/Battle/BattleLogic.gd").new()
	battle_logic.name = "BattleLogic"
	add_child(battle_logic)

	wave_manager = preload("res://Scripts/Battle/WaveManager.gd").new()
	wave_manager.name = "WaveManager"
	add_child(wave_manager)

	_minigame = preload("res://Scripts/Battle/MiniGame.gd").new()
	_minigame.name = "MiniGame"
	add_child(_minigame)

	_animation_speed = preload("res://Scripts/Battle/BattleAnimationSpeed.gd").new()
	_animation_speed.name = "BattleAnimationSpeed"
	add_child(_animation_speed)

	_attack_minigame = preload("res://Scripts/Battle/BattleAttackMinigame.gd").new()
	_attack_minigame.name = "BattleAttackMinigame"
	add_child(_attack_minigame)
	_attack_minigame.setup(_minigame, _animation_speed, self)

	_fan_shot_rings = preload("res://Scripts/Battle/BattleFanShotRings.gd").new()
	_fan_shot_rings.name = "BattleFanShotRings"
	add_child(_fan_shot_rings)

	_combat_apply = preload("res://Scripts/Battle/BattleCombatApply.gd").new()
	_combat_apply.name = "BattleCombatApply"
	add_child(_combat_apply)
	_combat_apply.setup(battle_logic, battle_ui)

	_fan_shot_attack = preload("res://Scripts/Battle/BattleFanShotAttack.gd").new()
	_fan_shot_attack.name = "BattleFanShotAttack"
	add_child(_fan_shot_attack)
	_fan_shot_attack.setup(_fan_shot_rings, _attack_minigame, _combat_apply, battle_ui, _animation_speed, self)

	_combo_chain = preload("res://Scripts/Battle/BattleComboChain.gd").new()
	_combo_chain.name = "BattleComboChain"
	add_child(_combo_chain)

	_defense_minigame = preload("res://Scripts/Battle/BattleDefenseMinigame.gd").new()
	_defense_minigame.name = "BattleDefenseMinigame"
	add_child(_defense_minigame)
	_defense_minigame.setup(camera_pan, _animation_speed, self)

	wait_point = BattleWaitPoint.new()
	wait_point.name = "BattleWaitPoint"
	add_child(wait_point)

	party_inventory = BattlePartyInventory.new()
	party_gold = BattlePartyGold.new()
	item_turn_use = BattleItemTurnUse.new()
	var shop := BattleShopEncounter.new()
	shop.name = "BattleShopEncounter"
	add_child(shop)
	shop.setup(self)
	var shop_skip := BattleShopSkipHotkey.new()
	shop_skip.name = "BattleShopSkipHotkey"
	add_child(shop_skip)

	turn_ring.visible = false
	wave_manager.actor_will_be_cleared.connect(_on_actor_will_be_cleared)
	battle_ui.attack_pressed.connect(_on_attack_pressed)
	battle_ui.item_pressed.connect(_on_item_pressed)
	battle_ui.flee_pressed.connect(_on_flee_pressed)
	battle_ui.move_chosen.connect(_on_move_chosen)
	battle_ui.item_chosen.connect(_on_item_chosen)
	battle_ui.menu_closed.connect(_close_menu)
	battle_ui.set_battle_hud_visible(false)
	var dialogue_text: Label = get_node_or_null("DialogueBox/Panel/DialogueText") as Label
	if dialogue_text != null:
		BraveryUITypography.apply_description_label(dialogue_text)
	_set_flow_battle_active(false)
	_place_party_on_spawn_points()


func _frame_battle_camera() -> void:
	if camera_rig != null:
		camera_rig.apply_battle_zoom()
	else:
		camera.zoom = battle_camera_zoom


func _capture_camera_home() -> void:
	if camera_rig != null:
		camera_rig.capture_home()


func _ease_camera_home() -> void:
	if camera_rig != null:
		camera_rig.ease_home()


func _ease_camera_toward_actor(actor: BattleActor) -> void:
	if camera_rig != null:
		camera_rig.ease_toward_actor(actor)


func _set_flow_battle_active(active: bool) -> void:
	if camera_pan != null:
		camera_pan.set_battle_active(active)
	if ui_combat_toggle != null:
		ui_combat_toggle.set_battle_active(active)
	if not active:
		_set_targeting_fade(false)


func _set_targeting_fade(active: bool) -> void:
	if targeting_fade != null:
		targeting_fade.set_targeting_active(active)
	if ui_combat_toggle != null:
		ui_combat_toggle.set_targeting_active(active)


func _input(event: InputEvent) -> void:
	if not battle_active:
		return

	if event.is_action_pressed("ui_cancel"):
		_close_menu()

	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if menu_mode == "targeting":
				var clicked: BattleActor = _get_target_under_mouse()
				if clicked != null:
					if selected_item != null:
						use_item(pending_attacker, clicked, selected_item)
					else:
						await use_move(pending_attacker, clicked, selected_move, false)


func _unhandled_input(event: InputEvent) -> void:
	if not battle_active or menu_mode == "targeting" or menu_mode == "busy":
		return
	if not player_actors.has(current_actor):
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			_handle_inspect_click()


func start_battle(wave_count_override: int = -1, encounter_override: Resource = null) -> void:
	if encounter_override != null:
		encounter_data = encounter_override
	var encounter: BattleEncounterData = encounter_data as BattleEncounterData
	BattleBravery.loss_enabled = encounter == null or encounter.bravery_loss_enabled
	BattleStatusCatalog.effects_enabled = encounter == null or encounter.status_effects_enabled
	_defense_minigame.enabled = encounter == null or encounter.dodging_enabled

	if party_gold != null:
		party_gold.reset()
	if party_inventory != null:
		party_inventory.clear()
	_fill_party_bravery()
	last_fallen_player = null

	_capture_camera_home()
	wave_manager.initialize(encounter_data, wave_count_override if wave_count_override > 0 else intended_wave_count)
	setup_current_wave()


func setup_current_wave(begin_immediately: bool = true) -> void:
	_place_party_on_spawn_points()
	if wave_manager.can_spawn_wave():
		wave_manager.spawn_current_wave(self)

	collect_battle_actors()
	_place_enemies_on_spawn_points()

	for actor in player_actors + enemy_actors:
		actor.play_idle()
		actor.refresh_health_bar()

	build_timeline()
	_frame_battle_camera()

	if begin_immediately:
		battle_active = true
		_set_flow_battle_active(true)
		begin_turn()
	else:
		battle_active = false
		_set_flow_battle_active(false)
		turn_ring.visible = false
		battle_ui.set_battle_hud_visible(false)


func reveal_next_wave() -> void:
	if not wave_manager.waiting_for_wave_start:
		push_warning("reveal_next_wave() called but not waiting for a wave.")
		return
	wave_manager.current_wave_number += 1
	wave_manager.waiting_for_wave_start = false
	wave_manager.wave_is_revealed_waiting_to_start = true
	battle_active = false
	_set_flow_battle_active(false)
	setup_current_wave(false)
	next_wave_revealed.emit(wave_manager.current_wave_number, wave_manager.intended_wave_count)


func start_next_wave() -> void:
	if wave_manager.wave_is_revealed_waiting_to_start:
		wave_manager.wave_is_revealed_waiting_to_start = false
		battle_active = true
		_set_flow_battle_active(true)
		begin_turn()
		return
	if not wave_manager.waiting_for_wave_start:
		push_warning("start_next_wave() called but not waiting for a wave.")
		return
	wave_manager.current_wave_number += 1
	wave_manager.waiting_for_wave_start = false
	battle_active = true
	_set_flow_battle_active(true)
	var transition: BattleWaveTransition = get_node_or_null("BattleWaveTransition") as BattleWaveTransition
	if transition != null and transition.consume_arrived_in_place():
		setup_arrived_wave()
		return
	setup_current_wave()


func setup_arrived_wave() -> void:
	collect_battle_actors()
	for actor in player_actors + enemy_actors:
		actor.play_idle()
		actor.refresh_health_bar()
	build_timeline()
	_frame_battle_camera()
	battle_active = true
	_set_flow_battle_active(true)
	_hold_camera_on_arrived_wave = true
	begin_turn()


func handle_wave_won() -> void:
	if not battle_active:
		return
	_end_battle_state()
	wave_won.emit(wave_manager.current_wave_number, wave_manager.intended_wave_count)
	if not _is_endless_encounter() and wave_manager.current_wave_number >= wave_manager.intended_wave_count:
		battle_won.emit()
		# Empty when something else, such as a cutscene, takes over after the win.
		if next_scene_path != "":
			get_tree().change_scene_to_file(next_scene_path)
		return
	wave_manager.waiting_for_wave_start = true
	waiting_for_next_wave.emit(wave_manager.current_wave_number + 1, wave_manager.intended_wave_count)
	if _is_endless_encounter():
		_auto_advance_next_wave()


func _auto_advance_next_wave() -> void:
	var transition: BattleWaveTransition = get_node_or_null("BattleWaveTransition") as BattleWaveTransition
	if transition != null:
		await transition.play(wave_manager.current_wave_number + 1)
		return
	battle_ui.show_message("Wave " + str(wave_manager.current_wave_number) + " cleared! Next wave incoming...")
	await get_tree().create_timer(2.5, false).timeout
	if wave_manager.waiting_for_wave_start:
		start_next_wave()


func _is_endless_encounter() -> bool:
	return encounter_data != null and encounter_data.has_method("is_endless") and encounter_data.call("is_endless")


func _end_battle_state() -> void:
	battle_active = false
	_set_flow_battle_active(false)
	wave_manager.waiting_for_wave_start = false
	wave_manager.wave_is_revealed_waiting_to_start = false
	turn_ring.visible = false
	battle_ui.set_battle_hud_visible(false)


func _on_actor_will_be_cleared(actor: BattleActor) -> void:
	enemy_actors.erase(actor)
	turn_times.erase(actor)


func _use_revival_stone(item: BattleItemData) -> void:
	if current_actor == null or item == null:
		return
	if item_turn_use != null and item_turn_use.already_used(item):
		menu_mode = "items"
		selected_item = null
		battle_ui.show_item_refuse(party_inventory, item_turn_use.refuse_reason(item))
		return
	var party: Array[BattleActor] = _party_including_fallen()
	var fallen: BattleActor = BattleRevivalStone.fallen_actor(last_fallen_player, party)
	var reason: String = BattleRevivalStone.refuse_reason(last_fallen_player, party)
	if fallen == null or not reason.is_empty():
		menu_mode = "items"
		selected_item = null
		battle_ui.show_item_refuse(party_inventory, reason if not reason.is_empty() else BattleRevivalStone.NO_FALLEN)
		return
	use_item(current_actor, fallen, item)


func _restore_revived_player(actor: BattleActor) -> void:
	if actor == null:
		return
	if not player_actors.has(actor):
		player_actors.append(actor)
	if last_fallen_player == actor:
		last_fallen_player = null
	actor.visible = true
	actor.clear_death_hold()
	actor.play_idle()
	actor.refresh_health_bar()


func _party_including_fallen() -> Array[BattleActor]:
	var party: Array[BattleActor] = player_actors.duplicate()
	for node in get_tree().get_nodes_in_group("battle_players"):
		if node is BattleActor and not party.has(node):
			party.append(node as BattleActor)
	return party


func _fill_party_bravery() -> void:
	for node in get_tree().get_nodes_in_group("battle_players"):
		if node is BattleActor:
			BattleBravery.fill(node as BattleActor)


func _place_party_on_spawn_points() -> void:
	var spawn_points: BattleSpawnPoints = get_node_or_null("BattleSpawnPoints") as BattleSpawnPoints
	if spawn_points != null:
		spawn_points.place_players(self)


func _place_enemies_on_spawn_points() -> void:
	var spawn_points: BattleSpawnPoints = get_node_or_null("BattleSpawnPoints") as BattleSpawnPoints
	if spawn_points == null:
		return
	var ordered: Array[BattleActor] = enemy_actors.duplicate()
	ordered.sort_custom(func(a: BattleActor, b: BattleActor) -> bool:
		return String(a.name) < String(b.name)
	)
	spawn_points.place_enemies(ordered)


func collect_battle_actors() -> void:
	player_actors.clear()
	enemy_actors.clear()

	for node in get_tree().get_nodes_in_group("battle_players"):
		if node is BattleActor:
			player_actors.append(node as BattleActor)

	for node in get_tree().get_nodes_in_group("battle_enemies"):
		if node == null or node.is_queued_for_deletion():
			continue
		if node is BattleActor:
			var actor := node as BattleActor
			if actor.unit_data != null and actor.current_hp <= 0:
				actor.current_hp = actor.unit_data.max_hp
			enemy_actors.append(actor)


func build_timeline() -> void:
	turn_times.clear()
	current_actor = null
	recalculate_turn_order()


func recalculate_turn_order() -> void:
	## Rebuild only at match/wave start or when a unit's speed changes.
	turn_order = BattleTurnOrder.build_cycle(player_actors + enemy_actors, _turn_random_ranks)
	turn_index = 0
	_refresh_turn_times()


func refresh_turn_order_after_speed_change() -> void:
	_recalculate_turn_order_keeping_current()


func _recalculate_turn_order_keeping_current() -> void:
	var acting: BattleActor = current_actor
	turn_order = BattleTurnOrder.build_cycle(player_actors + enemy_actors, _turn_random_ranks)
	turn_index = 0
	if acting != null:
		var found: int = turn_order.find(acting)
		if found >= 0:
			turn_index = found
	_refresh_turn_times()
	if battle_ui != null:
		battle_ui.refresh_turn_order(BattleTurnOrder.forecast(turn_order, turn_index, battle_ui.turn_order_visible_slots), player_actors)


func _refresh_turn_times() -> void:
	for actor in player_actors + enemy_actors:
		if actor != null and not actor.is_defeated():
			turn_times[actor] = float(turn_index)


func begin_turn() -> void:
	_turn_serial += 1
	current_actor = _actor_at_turn_index()
	var actor: BattleActor = current_actor
	if actor == null:
		return

	actor.tick_cooldowns()
	if item_turn_use != null:
		item_turn_use.reset()
	if actor.tick_speed_bonus():
		_recalculate_turn_order_keeping_current()
	BattleFearApply.apply_terror_to_party(player_actors, enemy_actors, battle_ui)
	var status_tick: Dictionary = BattleStatusTick.start_of_turn(actor)
	var expired: PackedStringArray = status_tick.get("expired", PackedStringArray())
	if expired.has(BattleSlow.STATUS_ID):
		_recalculate_turn_order_keeping_current()
	var bleed_damage: int = int(status_tick.get("bleeding_damage", 0))
	if bleed_damage > 0 and battle_ui != null:
		battle_ui.show_damage(actor, {"damage": bleed_damage})
		battle_ui.refresh_actor_status(actor)
	if actor.is_defeated():
		await _resolve_defeated_actor(actor)
		return
	BattleBraveryTurn.start_of_turn(actor, battle_ui)

	turn_ring.mark(actor)
	turn_ring.visible = true

	battle_ui.set_battle_hud_visible(true)
	_set_targeting_fade(false)
	battle_ui.refresh_turn_order(BattleTurnOrder.forecast(turn_order, turn_index, battle_ui.turn_order_visible_slots), player_actors)
	battle_ui.set_active_actor(actor)
	if _hold_camera_on_arrived_wave:
		_hold_camera_on_arrived_wave = false
	else:
		_ease_camera_toward_actor(actor)

	turn_started.emit(actor, player_actors.has(actor))
	if wait_point.is_held():
		menu_mode = "busy"
		battle_ui.hide_ui()
		if not await _pass_wait_point():
			return

	if player_actors.has(actor):
		if BattleZeroBravery.is_blocked(actor) and party_inventory.is_empty():
			await _skip_frozen_turn(actor)
			return
		menu_mode = "main"
		pending_attacker = actor
		battle_ui.show_main_menu()
		battle_ui.show_info(battle_ui.turn_info_text(actor))
	else:
		battle_ui.hide_ui()
		call_deferred("run_enemy_turn", actor)


## At 0 Bravery with no items there is nothing to choose, so the turn passes.
func _skip_frozen_turn(actor: BattleActor) -> void:
	menu_mode = "busy"
	battle_ui.show_message(actor.get_display_name() + ": " + BattleZeroBravery.refuse_line())
	await get_tree().create_timer(FROZEN_TURN_SECONDS, false).timeout
	if battle_active:
		next_turn()


## Stops here while the wait point is held. Returns false if the battle moved on meanwhile.
func _pass_wait_point() -> bool:
	if not wait_point.is_held():
		return true
	var turn: int = _turn_serial
	await wait_point.pass_through()
	return battle_active and turn == _turn_serial


func next_turn() -> void:
	_combo_active = false
	if _combo_chain != null:
		_combo_chain.reset_turn()

	if turn_order.is_empty():
		return
	_advance_turn_index()
	begin_turn()


func run_enemy_turn(actor: BattleActor) -> void:
	if not battle_active or actor == null or actor.is_queued_for_deletion() or actor.is_defeated():
		next_turn()
		return
	if actor.unit_data == null or actor.unit_data.moves.is_empty():
		next_turn()
		return

	var target: BattleActor = _get_random_living_player()
	if is_instance_valid(enemy_target_override) and not enemy_target_override.is_defeated():
		target = enemy_target_override
	if target == null:
		_end_battle_state()
		battle_lost.emit()
		return

	var move: BattleMoveData = actor.unit_data.moves[0]

	# Flash target and announce
	_flash_actor_red(target)
	battle_ui.show_message(actor.get_display_name() + " targets " + target.get_display_name() + "!")
	var dodge_ready: bool = _defense_minigame != null and _defense_minigame.should_trigger(target, battle_logic)
	if dodge_ready:
		_defense_minigame.begin_dodge_sequence()
	await get_tree().create_timer(0.6, false).timeout

	if not battle_active:
		if dodge_ready:
			_defense_minigame.cancel_dodge_sequence()
		return

	var defense_scale: float = 1.0
	if dodge_ready:
		var dodged: bool = await _defense_minigame.run(target)
		if dodged:
			battle_ui.show_message(target.get_display_name() + " dodged!")
			battle_ui.show_damage(target, {"missed": true, "dodged": true})
			BattleBraveryCombat.friendly_dodge(target, battle_ui)
			dodge_finished.emit(target, true)
			await get_tree().create_timer(0.4, false).timeout
			if await _pass_wait_point() and battle_active:
				next_turn()
			return
		defense_scale = BattleDefenseMinigame.FAIL_DAMAGE_SCALE
		dodge_finished.emit(target, false)
		if not await _pass_wait_point():
			return

	battle_ui.show_message(actor.get_display_name() + " used " + move.display_name + "!")
	await get_tree().create_timer(battle_ui.enemy_turn_pause_seconds, false).timeout
	var hit_modifiers: Dictionary = {"damage_scale": defense_scale}
	if dodge_ready:
		hit_modifiers["guaranteed_hit"] = true
	await use_move(actor, target, move, false, hit_modifiers)


func _flash_actor_red(actor: BattleActor) -> void:
	var tween := create_tween().set_loops(2)
	tween.tween_property(actor, "modulate", Color(1.5, 0.3, 0.3), 0.15)
	tween.tween_property(actor, "modulate", Color(1.0, 1.0, 1.0), 0.15)


func use_move(
	attacker: BattleActor,
	target: BattleActor,
	move: BattleMoveData,
	is_combo: bool,
	modifiers: Dictionary = {}
) -> void:
	if attacker == null or target == null or move == null:
		return
	if BattleZeroBravery.is_blocked(attacker) and player_actors.has(attacker):
		battle_ui.show_info(BattleZeroBravery.refuse_line())
		return

	battle_ui.hide_ui()
	menu_mode = "busy"
	_set_targeting_fade(false)

	var combat_sounds: BattleCombatSounds = get_node_or_null("BattleCombatSounds") as BattleCombatSounds
	var player_attack_minigame: bool = attacker.is_in_group("battle_players") and _attack_minigame != null and _attack_minigame.has_minigame(move)
	if not player_attack_minigame and combat_sounds != null:
		combat_sounds.on_attack(attacker, move)

	if not is_combo:
		await BattleMinigameTiming.wait_declare_pause(get_tree())

	if player_attack_minigame:
		minigame_starting.emit(attacker, move)
		if not await _pass_wait_point():
			return

	var combo_base_bonus: float = 0.0
	if is_combo and _combo_chain != null:
		combo_base_bonus = _combo_chain.consume_base_bonus()

	var hit_modifiers: Dictionary = modifiers.duplicate()
	var applied: Dictionary = {"landed_hit": false, "any_crit": false}
	var minigame_success: bool = not player_attack_minigame
	var perfect_minigame: bool = false
	var minigame_grade: String = "other"
	if player_attack_minigame and move.uses_multi_shot_rings() and _fan_shot_attack != null:
		applied = await _fan_shot_attack.execute(
			attacker,
			target,
			move,
			menu_mode == "inspect",
			combo_base_bonus
		)
		minigame_success = bool(applied.get("minigame_success", false))
		perfect_minigame = bool(applied.get("perfect", false))
		_record_combo_attack(minigame_success, applied, perfect_minigame)
		_start_move_cooldown_if_manual(attacker, move, is_combo)
		if not await _announce_move_finished(attacker, target, move, applied, is_combo, _minigame_result(true, minigame_success, perfect_minigame)):
			return
		await _finish_move(attacker, target, move, applied)
		return
	if player_attack_minigame:
		var performance: Dictionary = await _attack_minigame.run_for_move(move, target, attacker)
		if performance.get("timed_out", false) and not move.is_buff():
			battle_ui.show_damage(target, {"missed": true})
			BattleBraveryCombat.friendly_timeout_miss(attacker, battle_ui)
			await get_tree().create_timer(0.25, false).timeout
			_record_combo_attack(false, {"landed_hit": false, "any_crit": false}, false)
			_start_move_cooldown_if_manual(attacker, move, is_combo)
			if not await _announce_move_finished(attacker, target, move, applied, is_combo, "missed"):
				return
			if battle_active:
				next_turn()
			return
		if performance.get("timed_out", false) and move.is_buff():
			performance = {
				"grade": "bad",
				"quality": 0.0,
				"timed_out": true,
				"guaranteed_miss": false,
				"guaranteed_hit": true,
				"accuracy_bonus": 0.0,
				"crit_bonus": 0.0,
				"base_damage_bonus": 0.0,
			}
		hit_modifiers.merge(performance, true)
		minigame_grade = str(performance.get("grade", "other"))
		minigame_success = minigame_grade != "bad"
		perfect_minigame = minigame_grade == "perfect"
		if combat_sounds != null:
			combat_sounds.on_attack(attacker, move)

	hit_modifiers["base_damage_bonus"] = float(hit_modifiers.get("base_damage_bonus", 0.0)) + combo_base_bonus

	await attacker.play_move_animation(move)

	if move.is_buff():
		applied = _apply_buff_move(attacker, target, move, minigame_grade)
	else:
		applied = await _combat_apply.apply_move(
			attacker,
			target,
			move,
			hit_modifiers,
			menu_mode == "inspect"
		)
	_record_combo_attack(minigame_success, applied, perfect_minigame)

	_start_move_cooldown_if_manual(attacker, move, is_combo)
	if not await _announce_move_finished(attacker, target, move, applied, is_combo, _minigame_result(player_attack_minigame, minigame_success, perfect_minigame)):
		return
	await _finish_move(attacker, target, move, applied)


func _minigame_result(played: bool, success: bool, perfect: bool) -> String:
	if not played:
		return "none"
	if perfect:
		return "perfect"
	return "hit" if success else "missed"


func _announce_move_finished(
	attacker: BattleActor,
	target: BattleActor,
	move: BattleMoveData,
	applied: Dictionary,
	is_combo: bool,
	minigame: String
) -> bool:
	move_finished.emit(attacker, target, move, {
		"landed_hit": bool(applied.get("landed_hit", false)),
		"any_crit": bool(applied.get("any_crit", false)),
		"is_combo": is_combo,
		"minigame": minigame,
	})
	return await _pass_wait_point()


func _start_move_cooldown_if_manual(attacker: BattleActor, move: BattleMoveData, is_combo: bool) -> void:
	if attacker == null or move == null or is_combo:
		return
	attacker.start_move_cooldown(move, true)


func _apply_buff_move(attacker: BattleActor, target: BattleActor, move: BattleMoveData, grade: String) -> Dictionary:
	var applied: Dictionary = BattleBuffApply.apply(target, move, grade)
	if battle_ui != null:
		battle_ui.refresh_actor_status(target)
		if int(applied.get("bravery_gained", 0)) != 0:
			battle_ui.show_status_word(target, "+%d Bravery" % int(applied.get("bravery_gained", 0)))
		if int(applied.get("healed", 0)) != 0:
			battle_ui.show_status_word(target, "+%d HP" % int(applied.get("healed", 0)))
	return {
		"landed_hit": bool(applied.get("landed", false)),
		"any_crit": false,
	}


func _finish_move(attacker: BattleActor, target: BattleActor, move: BattleMoveData, applied: Dictionary) -> void:
	# A move that spreads its hits can fell more than its chosen target.
	var fallen: Array[BattleActor] = []
	if target.is_defeated():
		fallen.append(target)
	for enemy in enemy_actors:
		if enemy.is_defeated() and not fallen.has(enemy):
			fallen.append(enemy)
	if not fallen.is_empty():
		for actor in fallen:
			await _remove_defeated_actor(actor)
		_continue_after_defeat()
		return

	if battle_active:
		if BattleZeroBravery.is_blocked(attacker):
			next_turn()
			return
		await _try_chain_next_combo(attacker, target, move)


func _resolve_defeated_actor(target: BattleActor) -> void:
	if target == null:
		return
	await _remove_defeated_actor(target)
	_continue_after_defeat()


## Rewards, the death animation, then off the field. Does not move the battle on.
func _remove_defeated_actor(target: BattleActor) -> void:
	if enemy_actors.has(target):
		if target.unit_data != null and target.unit_data.is_terror:
			BattleFearApply.clear_terror(player_actors, target, battle_ui)
		var rewards: Dictionary = BattleDefeatRewards.award_enemy_death(
			target,
			party_gold,
			party_inventory,
			battle_ui,
			-1,
			false,
			null,
			false
		)
		await BattleCombatPopupQueue.show_gold_after_hit(
			battle_ui,
			target,
			int(rewards.get("gold", 0))
		)
	var played_death: bool = await target.play_death()
	if played_death:
		target.hold_death_frame()
	else:
		await get_tree().create_timer(0.45, false).timeout
	if target.is_in_group("battle_players"):
		last_fallen_player = target
	player_actors.erase(target)
	enemy_actors.erase(target)
	turn_times.erase(target)
	target.visible = false


func _continue_after_defeat() -> void:
	if enemy_actors.is_empty():
		handle_wave_won()
		return
	if player_actors.is_empty():
		_end_battle_state()
		battle_lost.emit()
		return
	if battle_active:
		next_turn()


func _record_combo_attack(minigame_success: bool, applied: Dictionary, perfect: bool) -> void:
	if _combo_chain == null:
		return
	_combo_chain.record_attack(
		minigame_success,
		bool(applied.get("landed_hit", false)),
		bool(applied.get("any_crit", false)),
		perfect
	)


func _try_chain_next_combo(attacker: BattleActor, target: BattleActor, current_move: BattleMoveData) -> void:
	if not combos_enabled or attacker == null or attacker.unit_data == null or _combo_chain == null:
		next_turn()
		return
	if target == null or not is_instance_valid(target) or target.is_defeated():
		next_turn()
		return

	var next_move: BattleMoveData = _combo_chain.next_combo_move(attacker, current_move, target)
	if next_move == null:
		next_turn()
		return

	_combo_active = true
	if battle_ui != null:
		battle_ui.show_combo_activated(attacker)
	await use_move(attacker, target, next_move, true)


func _on_attack_pressed() -> void:
	pending_attacker = current_actor
	if pending_attacker == null:
		return
	if BattleZeroBravery.is_blocked(pending_attacker):
		battle_ui.show_info(BattleZeroBravery.refuse_line())
		return
	menu_mode = "moves"
	_set_targeting_fade(false)
	_ease_camera_home()
	battle_ui.show_move_buttons(pending_attacker.unit_data.moves, pending_attacker)


func _on_item_pressed() -> void:
	if current_actor == null:
		return
	menu_mode = "items"
	selected_item = null
	_set_targeting_fade(false)
	battle_ui.show_item_list(party_inventory)


func _on_flee_pressed() -> void:
	# Arcade runs disable flee via BattleUI; do not treat flee as wave win.
	if not battle_ui.is_flee_enabled():
		return
	handle_wave_won()


## Backs out of the attack list, the inventory or target selection to Attack and Items.
func _close_menu() -> void:
	if menu_mode == "moves" or menu_mode == "items" or menu_mode == "targeting":
		menu_mode = "main"
		selected_item = null
		selected_move = null
		_set_targeting_fade(false)
		battle_ui.show_main_menu()
		_ease_camera_toward_actor(current_actor)


func _on_move_chosen(move: BattleMoveData) -> void:
	if current_actor != null and current_actor.is_move_on_cooldown(move):
		return
	if BattlePassive.is_passive_move(move):
		battle_ui.show_passive_info(BattlePassive.description_for(move))
		return
	selected_move = move
	selected_item = null
	pending_attacker = current_actor
	menu_mode = "targeting"
	target_candidates.clear()
	var pool: Array[BattleActor] = enemy_actors if move.target_enemies else player_actors
	for actor in pool:
		if actor != null and not actor.is_defeated():
			target_candidates.append(actor)
	battle_ui.enter_targeting_mode(move)
	_set_targeting_fade(true)


func _on_item_chosen(item: BattleItemData) -> void:
	if item == null or current_actor == null:
		return
	if BattleRevivalStone.is_revival(item):
		_use_revival_stone(item)
		return
	selected_item = item
	selected_move = null
	pending_attacker = current_actor
	menu_mode = "targeting"
	target_candidates.clear()
	if item.self_only:
		target_candidates.append(current_actor)
	else:
		for actor in player_actors:
			if actor != null and not actor.is_defeated():
				target_candidates.append(actor)
	battle_ui.enter_targeting_mode()
	_set_targeting_fade(true)


func use_item(user: BattleActor, target: BattleActor, item: BattleItemData) -> void:
	if user == null or target == null or item == null or party_inventory == null:
		return
	if item_turn_use != null and item_turn_use.already_used(item):
		menu_mode = "items"
		selected_item = null
		_set_targeting_fade(false)
		battle_ui.show_item_refuse(party_inventory, item_turn_use.refuse_reason(item))
		return
	var result: Dictionary
	if BattleRevivalStone.is_revival(item):
		result = BattleRevivalStone.apply(target)
		if result.get("used", false):
			_restore_revived_player(target)
	else:
		result = BattleItemUse.apply(item, target)
	if not result.get("used", false):
		menu_mode = "items"
		selected_item = null
		_set_targeting_fade(false)
		battle_ui.show_item_refuse(party_inventory, str(result.get("reason", "That item cannot be used.")))
		return
	party_inventory.consume_item(item)
	if item_turn_use != null:
		item_turn_use.mark_used(item)
	selected_item = null
	_set_targeting_fade(false)
	if result.get("speed_changed", false) or result.get("revived", null) != null:
		_recalculate_turn_order_keeping_current()
	if battle_ui != null:
		battle_ui.refresh_actor_status(target)
		if battle_ui.get_status_actor() == user:
			battle_ui.refresh_actor_status(user)
		menu_mode = "main"
		battle_ui.show_main_menu()
		if current_actor != null:
			battle_ui.show_info(battle_ui.turn_info_text(current_actor))


func _handle_inspect_click() -> void:
	var living: Array[BattleActor] = []
	for actor in player_actors + enemy_actors:
		if actor != null and not actor.is_queued_for_deletion() and not actor.is_defeated():
			living.append(actor)
	var clicked: BattleActor = BattleUnitInspect.actor_under_mouse(
		living,
		get_global_mouse_position(),
		target_click_radius
	)
	if clicked == null or clicked == current_actor:
		_return_from_inspect()
		return
	menu_mode = "inspect"
	battle_ui.show_inspect(clicked)
	get_viewport().set_input_as_handled()


func _return_from_inspect() -> void:
	if menu_mode != "inspect":
		return
	menu_mode = "main"
	if current_actor != null:
		battle_ui.set_active_actor(current_actor)
	battle_ui.show_main_menu()
	if current_actor != null:
		battle_ui.show_info(battle_ui.turn_info_text(current_actor))
	get_viewport().set_input_as_handled()


func _get_target_under_mouse() -> BattleActor:
	var mouse_pos: Vector2 = get_global_mouse_position()
	var closest: BattleActor = null
	var closest_dist: float = INF
	for target in target_candidates:
		if target == null or target.is_defeated():
			continue
		var dist: float = mouse_pos.distance_to(target.global_position)
		var radius: float = target_click_radius * max(0.75, target.unit_data.unit_size_rating)
		if dist <= radius and dist < closest_dist:
			closest = target
			closest_dist = dist
	return closest


func _advance_turn_index() -> void:
	if turn_order.is_empty():
		return
	turn_index = (turn_index + 1) % turn_order.size()


func _actor_at_turn_index() -> BattleActor:
	if turn_order.is_empty():
		return null
	var guard: int = 0
	while guard < turn_order.size():
		var actor: BattleActor = turn_order[turn_index]
		if actor != null and not actor.is_queued_for_deletion() and not actor.is_defeated():
			return actor
		_advance_turn_index()
		guard += 1
	return null


func _get_random_living_player() -> BattleActor:
	var living: Array[BattleActor] = []
	for player in player_actors:
		if player != null and not player.is_queued_for_deletion() and not player.is_defeated():
			living.append(player)
	if living.is_empty():
		return null
	return living.pick_random()
