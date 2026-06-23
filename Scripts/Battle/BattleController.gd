extends Node2D
class_name BattleController

signal battle_won
signal battle_lost
signal battle_fled
signal wave_won(wave_number: int, total_waves: int)
signal waiting_for_next_wave(next_wave_number: int, total_waves: int)
signal next_wave_revealed(next_wave_number: int, total_waves: int)

@onready var player_slots_root: Node2D = $PlayerSlots
@onready var enemy_slots_root: Node2D = $EnemySlots
@onready var turn_ring: Node2D = $TurnRing
@onready var camera: Camera2D = $Camera2D

var battle_logic   # BattleLogic
var wave_manager   # WaveManager
var battle_ui      # BattleUI

@export var encounter_data: Resource
@export var intended_wave_count: int = 1
@export var flee_success_chance: float = 1.0
@export var target_click_radius: float = 32.0
@export var battle_camera_zoom: Vector2 = Vector2(1.5, 1.5)

var battle_active: bool = false
var player_actors: Array[BattleActor] = []
var enemy_actors: Array[BattleActor] = []
var turn_order: Array[BattleActor] = []
var current_turn_index: int = 0
var menu_mode: String = "main"
var pending_attacker: BattleActor = null
var selected_move: BattleMoveData = null
var target_candidates: Array[BattleActor] = []


func _ready() -> void:
	battle_logic = preload("res://Scripts/Battle/BattleLogic.gd").new()
	battle_logic.name = "BattleLogic"
	add_child(battle_logic)

	wave_manager = preload("res://Scripts/Battle/WaveManager.gd").new()
	wave_manager.name = "WaveManager"
	add_child(wave_manager)

	battle_ui = preload("res://Scripts/Battle/BattleUI.gd").new()
	battle_ui.name = "BattleUI"
	add_child(battle_ui)

	turn_ring.visible = false
	wave_manager.actor_will_be_cleared.connect(_on_actor_will_be_cleared)
	battle_ui.attack_pressed.connect(_on_attack_pressed)
	battle_ui.item_pressed.connect(_on_item_pressed)
	battle_ui.flee_pressed.connect(_on_flee_pressed)
	battle_ui.move_chosen.connect(_on_move_chosen)


func _input(event: InputEvent) -> void:
	if not battle_active:
		return

	if event.is_action_pressed("ui_cancel"):
		if menu_mode == "moves" or menu_mode == "targeting":
			menu_mode = "main"
			battle_ui.show_main_menu()

	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if menu_mode == "targeting":
				var clicked: BattleActor = _get_target_under_mouse()
				if clicked != null:
					await use_move(pending_attacker, clicked, selected_move)


func start_battle(wave_count_override: int = -1, encounter_override: Resource = null) -> void:
	battle_ui.create_ui()
	camera.zoom = battle_camera_zoom

	if encounter_override != null:
		encounter_data = encounter_override

	wave_manager.initialize(encounter_data, wave_count_override if wave_count_override > 0 else intended_wave_count)
	setup_current_wave()


func setup_current_wave(begin_immediately: bool = true) -> void:
	if wave_manager.active_encounter_waves.size() > 0:
		wave_manager.spawn_current_wave(enemy_slots_root)

	collect_battle_actors()

	for actor in player_actors + enemy_actors:
		_play_idle_animation(actor)

	move_units_to_battle_slots()
	battle_ui.create_health_bars(player_actors + enemy_actors)
	build_turn_order()

	if begin_immediately:
		battle_active = true
		begin_turn()
	else:
		battle_active = false
		turn_ring.visible = false
		battle_ui.hide()


func reveal_next_wave() -> void:
	if not wave_manager.waiting_for_wave_start:
		push_warning("reveal_next_wave() called but not waiting for a wave.")
		return
	wave_manager.current_wave_number += 1
	wave_manager.waiting_for_wave_start = false
	wave_manager.wave_is_revealed_waiting_to_start = true
	battle_active = false
	setup_current_wave(false)
	next_wave_revealed.emit(wave_manager.current_wave_number, wave_manager.intended_wave_count)


func start_next_wave() -> void:
	if wave_manager.wave_is_revealed_waiting_to_start:
		wave_manager.wave_is_revealed_waiting_to_start = false
		battle_active = true
		begin_turn()
		return
	if not wave_manager.waiting_for_wave_start:
		push_warning("start_next_wave() called but not waiting for a wave.")
		return
	wave_manager.current_wave_number += 1
	wave_manager.waiting_for_wave_start = false
	battle_active = true
	setup_current_wave()


func handle_wave_won() -> void:
	if not battle_active:
		return
	_end_battle_state()
	wave_won.emit(wave_manager.current_wave_number, wave_manager.intended_wave_count)
	if wave_manager.current_wave_number >= wave_manager.intended_wave_count:
		battle_won.emit()
		return
	wave_manager.waiting_for_wave_start = true
	waiting_for_next_wave.emit(wave_manager.current_wave_number + 1, wave_manager.intended_wave_count)


func _end_battle_state() -> void:
	battle_active = false
	wave_manager.waiting_for_wave_start = false
	wave_manager.wave_is_revealed_waiting_to_start = false
	turn_ring.visible = false
	battle_ui.hide()


func _on_actor_will_be_cleared(actor: BattleActor) -> void:
	enemy_actors.erase(actor)
	turn_order.erase(actor)
	battle_ui.remove_health_bar(actor)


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


func move_units_to_battle_slots() -> void:
	var player_slots: Array[Node] = player_slots_root.get_children()
	var enemy_slots: Array[Node] = enemy_slots_root.get_children()

	for i in range(player_actors.size()):
		if i < player_slots.size() and player_slots[i] is Node2D:
			player_actors[i].global_position = (player_slots[i] as Node2D).global_position

	for i in range(enemy_actors.size()):
		if i < enemy_slots.size() and enemy_slots[i] is Node2D:
			enemy_actors[i].global_position = (enemy_slots[i] as Node2D).global_position


func build_turn_order() -> void:
	turn_order.clear()
	current_turn_index = 0
	for actor in player_actors + enemy_actors:
		if actor != null and not actor.is_defeated():
			turn_order.append(actor)
	turn_order.sort_custom(battle_logic.sort_by_speed_descending)


func get_current_actor() -> BattleActor:
	if turn_order.is_empty():
		return null
	current_turn_index = clamp(current_turn_index, 0, turn_order.size() - 1)
	return turn_order[current_turn_index]


func begin_turn() -> void:
	var actor: BattleActor = get_current_actor()
	if actor == null:
		return
	if actor.is_defeated():
		next_turn()
		return

	turn_ring.global_position = actor.global_position
	turn_ring.visible = true

	var upcoming: Array[BattleActor] = []
	for i in range(battle_ui.turn_order_visible_slots):
		var idx: int = (current_turn_index + i) % turn_order.size()
		if not turn_order[idx].is_defeated():
			upcoming.append(turn_order[idx])
	battle_ui.refresh_turn_order(upcoming)

	if player_actors.has(actor):
		menu_mode = "main"
		pending_attacker = actor
		battle_ui.show_main_menu()
	else:
		battle_ui.hide()
		call_deferred("run_enemy_turn", actor)


func next_turn() -> void:
	if turn_order.is_empty():
		return
	current_turn_index = (current_turn_index + 1) % turn_order.size()
	begin_turn()


func run_enemy_turn(actor: BattleActor) -> void:
	if not battle_active or actor == null or actor.is_queued_for_deletion() or actor.is_defeated():
		next_turn()
		return
	if actor.unit_data == null or actor.unit_data.moves.is_empty():
		next_turn()
		return

	var target: BattleActor = _get_first_living_player()
	if target == null:
		_end_battle_state()
		battle_lost.emit()
		return

	var move: BattleMoveData = actor.unit_data.moves[0]
	battle_ui.show_message(actor.unit_data.display_name + " used " + move.display_name + "!")
	await get_tree().create_timer(battle_ui.enemy_turn_pause_seconds).timeout
	await use_move(actor, target, move)


func use_move(attacker: BattleActor, target: BattleActor, move: BattleMoveData) -> void:
	if attacker == null or target == null or move == null:
		return

	battle_ui.hide()
	menu_mode = "busy"
	await _play_move_animation(attacker, move)

	if randf() > move.accuracy:
		battle_ui.show_damage(target, { "missed": true })
		await get_tree().create_timer(0.25).timeout
		if battle_active:
			next_turn()
		return

	var result: Dictionary = battle_logic.calculate_damage(attacker, target, move)
	target.current_hp = max(target.current_hp - result["damage"], 0)
	battle_ui.update_health_bar(target)
	battle_ui.show_damage(target, result)

	if target.is_defeated():
		await get_tree().create_timer(0.45).timeout
		player_actors.erase(target)
		enemy_actors.erase(target)
		turn_order.erase(target)
		battle_ui.remove_health_bar(target)
		target.visible = false

		if enemy_actors.is_empty():
			handle_wave_won()
			return
		if player_actors.is_empty():
			_end_battle_state()
			battle_lost.emit()
			return

	if battle_active:
		next_turn()


func _on_attack_pressed() -> void:
	pending_attacker = get_current_actor()
	if pending_attacker == null:
		return
	menu_mode = "moves"
	battle_ui.show_move_buttons(pending_attacker.unit_data.moves)


func _on_item_pressed() -> void:
	battle_ui.show_message("Items are not set up yet.")


func _on_flee_pressed() -> void:
	if randf() <= flee_success_chance:
		_end_battle_state()
		battle_fled.emit()
	else:
		battle_ui.show_message("Couldn't get away!")
		menu_mode = "main"
		battle_ui.show_main_menu()


func _on_move_chosen(move: BattleMoveData) -> void:
	selected_move = move
	pending_attacker = get_current_actor()
	menu_mode = "targeting"
	target_candidates.clear()
	var pool: Array[BattleActor] = enemy_actors if move.target_enemies else player_actors
	for actor in pool:
		if actor != null and not actor.is_defeated():
			target_candidates.append(actor)
	battle_ui.enter_targeting_mode(move)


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


func _get_first_living_player() -> BattleActor:
	for player in player_actors:
		if player != null and not player.is_queued_for_deletion() and not player.is_defeated():
			return player
	return null


func _play_move_animation(attacker: BattleActor, move: BattleMoveData) -> void:
	if attacker == null or move == null or move.animation_name == "":
		await get_tree().create_timer(0.35).timeout
		return

	var sprite: AnimatedSprite2D = attacker.get_sprite()
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(move.animation_name):
		await get_tree().create_timer(0.35).timeout
		return

	var frame_count: int = sprite.sprite_frames.get_frame_count(move.animation_name)
	var speed: float = max(sprite.sprite_frames.get_animation_speed(move.animation_name), 8.0)
	sprite.play(move.animation_name)
	await get_tree().create_timer(float(frame_count) / speed).timeout
	_play_idle_animation(attacker)


func _play_idle_animation(actor: BattleActor) -> void:
	var sprite: AnimatedSprite2D = actor.get_sprite()
	if sprite == null:
		return
	var idle: StringName = actor.get_idle_animation_name()
	if idle != StringName(""):
		sprite.play(idle)
