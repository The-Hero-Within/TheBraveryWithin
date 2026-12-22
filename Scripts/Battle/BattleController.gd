extends Node2D
class_name BattleController

signal battle_won
signal battle_lost
signal wave_won(wave_number: int, total_waves: int)
signal waiting_for_next_wave(next_wave_number: int, total_waves: int)
signal next_wave_revealed(next_wave_number: int, total_waves: int)

@onready var turn_ring: Node2D = $TurnRing
@onready var camera: Camera2D = $Camera2D
@onready var battle_ui: BattleUI = $BattleUI
@onready var camera_rig: BattleCameraRig = $BattleCameraRig
@onready var camera_pan: BattleCameraPan = $BattleCameraPan
@onready var ui_combat_toggle: BattleUiCombatToggle = $BattleUiCombatToggle
@onready var targeting_fade: BattleTargetingFade = $BattleTargetingFade

var battle_logic   # BattleLogic
var wave_manager   # WaveManager
var _minigame: MiniGame
var _dodge_prompt: CanvasLayer
var _dodge_key_label: Label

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
var _turn_random_ranks: Dictionary = {}
var current_actor: BattleActor = null
var menu_mode: String = "main"
var pending_attacker: BattleActor = null
var selected_move: BattleMoveData = null
var target_candidates: Array[BattleActor] = []

# Combo state — reset each turn
var _combo_active: bool = false
var _any_crit_this_turn: bool = false

# Dodge state
var _dodge_window_active: bool = false
var _dodge_key_expected: StringName = &""
var _dodge_succeeded_flag: bool = false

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

	_build_dodge_prompt()

	turn_ring.visible = false
	wave_manager.actor_will_be_cleared.connect(_on_actor_will_be_cleared)
	battle_ui.attack_pressed.connect(_on_attack_pressed)
	battle_ui.item_pressed.connect(_on_item_pressed)
	battle_ui.flee_pressed.connect(_on_flee_pressed)
	battle_ui.move_chosen.connect(_on_move_chosen)
	battle_ui.set_battle_hud_visible(false)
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


func _build_dodge_prompt() -> void:
	_dodge_prompt = CanvasLayer.new()
	_dodge_prompt.layer = 150
	_dodge_prompt.visible = false
	add_child(_dodge_prompt)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -90
	panel.offset_right = 90
	panel.offset_top = -28
	panel.offset_bottom = 28
	_dodge_prompt.add_child(panel)

	_dodge_key_label = Label.new()
	_dodge_key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dodge_key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(_dodge_key_label)


func _input(event: InputEvent) -> void:
	if not battle_active:
		return

	if _dodge_window_active and event is InputEventKey and (event as InputEventKey).pressed:
		if event.is_action_pressed(_dodge_key_expected):
			_dodge_succeeded_flag = true
			_dodge_window_active = false
			_dodge_prompt.visible = false
			if camera_pan != null:
				camera_pan.set_dodge_blocking(false)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("move_left") or event.is_action_pressed("move_right") or event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("ui_cancel"):
		if menu_mode == "moves" or menu_mode == "targeting":
			menu_mode = "main"
			_set_targeting_fade(false)
			battle_ui.show_main_menu()
			_ease_camera_toward_actor(current_actor)

	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if menu_mode == "targeting":
				var clicked: BattleActor = _get_target_under_mouse()
				if clicked != null:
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
	setup_current_wave()


func handle_wave_won() -> void:
	if not battle_active:
		return
	_end_battle_state()
	wave_won.emit(wave_manager.current_wave_number, wave_manager.intended_wave_count)
	if not _is_endless_encounter() and wave_manager.current_wave_number >= wave_manager.intended_wave_count:
		battle_won.emit()
		get_tree().change_scene_to_file(next_scene_path)
		return
	wave_manager.waiting_for_wave_start = true
	waiting_for_next_wave.emit(wave_manager.current_wave_number + 1, wave_manager.intended_wave_count)
	if _is_endless_encounter():
		_auto_advance_next_wave()


func _auto_advance_next_wave() -> void:
	battle_ui.show_message("Wave " + str(wave_manager.current_wave_number) + " cleared! Next wave incoming...")
	await get_tree().create_timer(2.5).timeout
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
	for actor in player_actors + enemy_actors:
		if actor != null and not actor.is_defeated():
			turn_times[actor] = float(turn_index)


func begin_turn() -> void:
	current_actor = _actor_at_turn_index()
	var actor: BattleActor = current_actor
	if actor == null:
		return

	actor.tick_cooldowns()

	turn_ring.global_position = actor.global_position
	turn_ring.visible = true

	battle_ui.set_battle_hud_visible(true)
	_set_targeting_fade(false)
	battle_ui.refresh_turn_order(BattleTurnOrder.forecast(turn_order, turn_index, battle_ui.turn_order_visible_slots), player_actors)
	battle_ui.set_active_actor(actor)
	_ease_camera_toward_actor(actor)

	if player_actors.has(actor):
		menu_mode = "main"
		pending_attacker = actor
		battle_ui.show_main_menu()
		battle_ui.show_info(battle_ui.turn_info_text(actor))
	else:
		battle_ui.hide_ui()
		call_deferred("run_enemy_turn", actor)


func next_turn() -> void:
	_combo_active = false
	_any_crit_this_turn = false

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
	if target == null:
		_end_battle_state()
		battle_lost.emit()
		return

	var move: BattleMoveData = actor.unit_data.moves[0]

	# Flash target and announce
	_flash_actor_red(target)
	battle_ui.show_message(actor.get_display_name() + " targets " + target.get_display_name() + "!")
	await get_tree().create_timer(0.6).timeout

	if not battle_active:
		return

	# Dodge window
	var dodged: bool = await _run_dodge_window(target)
	if dodged:
		battle_ui.show_message(target.get_display_name() + " dodged!")
		await get_tree().create_timer(0.4).timeout
		if battle_active:
			next_turn()
		return

	battle_ui.show_message(actor.get_display_name() + " used " + move.display_name + "!")
	await get_tree().create_timer(battle_ui.enemy_turn_pause_seconds).timeout
	await use_move(actor, target, move, false)


func _flash_actor_red(actor: BattleActor) -> void:
	var tween := create_tween().set_loops(2)
	tween.tween_property(actor, "modulate", Color(1.5, 0.3, 0.3), 0.15)
	tween.tween_property(actor, "modulate", Color(1.0, 1.0, 1.0), 0.15)


func _run_dodge_window(_target: BattleActor) -> bool:
	var actions: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
	var labels: Array[String] = ["A", "D", "W", "S"]
	var pick: int = randi() % 4

	_dodge_key_expected = actions[pick]
	_dodge_succeeded_flag = false
	_dodge_window_active = true
	if camera_pan != null:
		camera_pan.set_dodge_blocking(true)
	_dodge_key_label.text = "Press [" + labels[pick] + "] to dodge!"
	_dodge_prompt.visible = true

	var elapsed: float = 0.0
	while elapsed < 1.5 and _dodge_window_active:
		await get_tree().process_frame
		elapsed += get_process_delta_time()

	_dodge_window_active = false
	_dodge_prompt.visible = false
	if camera_pan != null:
		camera_pan.set_dodge_blocking(false)
	return _dodge_succeeded_flag


func use_move(attacker: BattleActor, target: BattleActor, move: BattleMoveData, is_combo: bool) -> void:
	if attacker == null or target == null or move == null:
		return

	battle_ui.hide_ui()
	menu_mode = "busy"
	_set_targeting_fade(false)
	await attacker.play_move_animation(move)

	# Mini-game
	_minigame.run(move.minigame_type)
	var mg: Dictionary = await _minigame.completed

	# Combo broken on mini-game failure
	if not mg["success"] and _combo_active:
		battle_ui.show_message("Combo broken!")
		await get_tree().create_timer(0.4).timeout
		if battle_active:
			next_turn()
		return

	var quality_mult: float = 1.0 + mg["quality"] * 0.5
	var hit_count: int = max(move.hit_count, 1)
	var landed_hit: bool = false

	for _hit_index in range(hit_count):
		if target.is_defeated():
			break
		var result: Dictionary = battle_logic.calculate_damage(attacker, target, move)
		if result.get("missed", false):
			battle_ui.show_damage(target, result)
			await get_tree().create_timer(0.25).timeout
			continue

		landed_hit = true
		result["damage"] = roundi(float(result["damage"]) * quality_mult)
		if result["was_crit"]:
			_any_crit_this_turn = true
		if move.on_hit_apply_status != "" and not result.get("status_resisted", false):
			target.apply_status(move.on_hit_apply_status)

		target.current_hp = max(target.current_hp - result["damage"], 0)
		target.refresh_health_bar()
		battle_ui.refresh_actor_status(target)
		if menu_mode == "inspect" and battle_ui.get_status_actor() == target:
			battle_ui.show_inspect(target)
		battle_ui.show_damage(target, result)

	attacker.start_move_cooldown(move, not is_combo)

	if not landed_hit:
		if battle_active:
			next_turn()
		return

	if target.is_defeated():
		await get_tree().create_timer(0.45).timeout
		player_actors.erase(target)
		enemy_actors.erase(target)
		turn_times.erase(target)
		target.visible = false

		if enemy_actors.is_empty():
			handle_wave_won()
			return
		if player_actors.is_empty():
			_end_battle_state()
			battle_lost.emit()
			return

	if battle_active:
		var move_index: int = attacker.unit_data.moves.find(move)
		_try_chain_next_combo(attacker, target, move_index)


func _try_chain_next_combo(attacker: BattleActor, target: BattleActor, current_move_index: int) -> void:
	if attacker.unit_data == null:
		next_turn()
		return

	var moves: Array[BattleMoveData] = attacker.unit_data.moves
	var next_index: int = current_move_index + 1

	if next_index >= moves.size():
		next_turn()
		return

	var next_move: BattleMoveData = moves[next_index]

	if attacker.is_move_combo_blocked(next_move):
		next_turn()
		return

	if not _combo_condition_met(next_move, target):
		next_turn()
		return

	_combo_active = true
	battle_ui.show_message("Combo!")
	await get_tree().create_timer(0.3).timeout
	await use_move(attacker, target, next_move, true)


func _combo_condition_met(move: BattleMoveData, target: BattleActor) -> bool:
	match move.combo_condition:
		"":
			return true
		"target_burning":
			return target.has_status("burning")
		"any_crit_this_turn":
			return _any_crit_this_turn
		_:
			return false


func _on_attack_pressed() -> void:
	pending_attacker = current_actor
	if pending_attacker == null:
		return
	menu_mode = "moves"
	_set_targeting_fade(false)
	_ease_camera_home()
	battle_ui.show_move_buttons(pending_attacker.unit_data.moves, pending_attacker)


func _on_item_pressed() -> void:
	battle_ui.show_info("Items are not available yet.")


func _on_flee_pressed() -> void:
	# Arcade runs disable flee via BattleUI; do not treat flee as wave win.
	if not battle_ui.is_flee_enabled():
		return
	handle_wave_won()


func _on_move_chosen(move: BattleMoveData) -> void:
	selected_move = move
	pending_attacker = current_actor
	menu_mode = "targeting"
	target_candidates.clear()
	var pool: Array[BattleActor] = enemy_actors if move.target_enemies else player_actors
	for actor in pool:
		if actor != null and not actor.is_defeated():
			target_candidates.append(actor)
	battle_ui.enter_targeting_mode(move)
	_set_targeting_fade(true)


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
