extends Node
class_name WaveManager

signal actor_will_be_cleared(actor: BattleActor)

@export var remove_scene_enemies_on_spawn: bool = true
@export var enemy_spawn_spacing: Vector2 = Vector2(52, 12)

var current_wave_number: int = 0
var intended_wave_count: int = 1
var waiting_for_wave_start: bool = false
var wave_is_revealed_waiting_to_start: bool = false
var active_encounter_waves: Array[Resource] = []

var _encounter: Resource = null
var _enemy_spawn_anchor: Vector2 = Vector2.ZERO


func initialize(encounter: Resource, wave_count_fallback: int) -> void:
	_encounter = encounter
	_enemy_spawn_anchor = Vector2.ZERO
	active_encounter_waves.clear()
	current_wave_number = 1
	waiting_for_wave_start = false
	wave_is_revealed_waiting_to_start = false

	if encounter != null and encounter.has_method("reset_selection"):
		encounter.call("reset_selection")

	if encounter == null or not encounter.has_method("get_waves"):
		intended_wave_count = max(wave_count_fallback, 1)
		return

	for wave in encounter.get_waves():
		if wave is Resource and wave.has_method("get_enemy_scenes"):
			active_encounter_waves.append(wave)

	if _is_endless():
		intended_wave_count = 9999
	elif active_encounter_waves.size() > 0:
		intended_wave_count = active_encounter_waves.size()
	else:
		intended_wave_count = max(wave_count_fallback, 1)


func can_spawn_wave() -> bool:
	return active_encounter_waves.size() > 0 or _is_endless()


func spawn_current_wave(parent: Node, place_on_markers: bool = true) -> void:
	spawn_wave_number(parent, current_wave_number, place_on_markers)


func spawn_wave_number(parent: Node, wave_number: int, place_on_markers: bool = true) -> void:
	var wave_index: int = wave_number - 1
	var wave: Resource = null

	if wave_index >= 0 and wave_index < active_encounter_waves.size():
		wave = active_encounter_waves[wave_index]
	elif _is_endless() and _encounter.has_method("get_wave_for_number"):
		wave = _encounter.call("get_wave_for_number", wave_number)
	else:
		push_warning("No wave data for wave number " + str(wave_number))
		return

	if not wave.has_method("get_enemy_scenes"):
		push_warning("Wave data missing get_enemy_scenes()")
		return

	var enemy_scenes: Array[PackedScene] = wave.get_enemy_scenes()
	var spawn_points: BattleSpawnPoints = parent.get_node_or_null("BattleSpawnPoints") as BattleSpawnPoints

	if wave_number == 1 and not _is_endless():
		var placed: Array[BattleActor] = _scene_placed_enemies(parent)
		if placed.size() > 0:
			_place_enemies_on_points(placed, spawn_points)
			for actor in placed:
				if actor.unit_data != null:
					actor.current_hp = actor.unit_data.max_hp
					actor.current_bp = actor.unit_data.max_bp
			if placed.size() >= enemy_scenes.size() and enemy_scenes.size() > 0:
				_apply_enemy_display_labels(parent)
				_apply_terror(parent)
				return
			_spawn_enemy_scenes(parent, enemy_scenes, spawn_points, placed.size(), wave_number, place_on_markers)
			_apply_enemy_display_labels(parent)
			_apply_terror(parent)
			return

	if remove_scene_enemies_on_spawn:
		clear_all_enemies()

	_spawn_enemy_scenes(parent, enemy_scenes, spawn_points, 0, wave_number, place_on_markers)
	_apply_enemy_display_labels(parent)
	_apply_terror(parent)


func _spawn_enemy_scenes(
	parent: Node,
	enemy_scenes: Array[PackedScene],
	spawn_points: BattleSpawnPoints,
	start_index: int,
	wave_number: int,
	place_on_markers: bool
) -> void:
	var i: int = start_index
	for packed in enemy_scenes.slice(start_index):
		i += 1
		var scene := packed as PackedScene
		if scene == null:
			continue
		var instance := scene.instantiate()
		instance.name = "Wave" + str(wave_number) + "Enemy" + str(i)
		parent.add_child(instance)
		instance.add_to_group("battle_enemies")

		if instance is Node2D:
			_place_enemy_instance(instance as Node2D, spawn_points, i - 1)
			if not place_on_markers:
				(instance as Node2D).global_position.x += BattleWaveTransition.ENEMY_OFFSTAGE_OFFSET

		if instance is BattleActor:
			var actor := instance as BattleActor
			if actor.unit_data != null:
				actor.current_hp = actor.unit_data.max_hp
				actor.current_bp = actor.unit_data.max_bp
				actor.refresh_health_bar()


func _place_enemies_on_points(actors: Array[BattleActor], spawn_points: BattleSpawnPoints) -> void:
	if spawn_points != null:
		spawn_points.place_enemies(actors)
		return
	for i in range(actors.size()):
		_place_enemy_instance(actors[i], null, i)


func _place_enemy_instance(actor: Node2D, spawn_points: BattleSpawnPoints, index: int) -> void:
	if actor == null:
		return
	if spawn_points != null:
		spawn_points.place_enemy(actor, index)
		return
	if _enemy_spawn_anchor != Vector2.ZERO:
		actor.global_position = _enemy_spawn_anchor
	if index == 0 and _enemy_spawn_anchor == Vector2.ZERO:
		_enemy_spawn_anchor = actor.global_position
	if index > 0:
		actor.position += Vector2(
			enemy_spawn_spacing.x * float(index),
			enemy_spawn_spacing.y * float(index % 2)
		)


func clear_all_enemies() -> void:
	var enemies: Array[Node] = get_tree().get_nodes_in_group("battle_enemies")
	for enemy in enemies:
		if enemy == null:
			continue
		enemy.remove_from_group("battle_enemies")
		if enemy is BattleActor:
			actor_will_be_cleared.emit(enemy as BattleActor)
		enemy.queue_free()


func _apply_enemy_display_labels(parent: Node) -> void:
	## Show each enemy's name. Duplicate names keep A/B/C so two Snakes stay distinct.
	var enemies: Array[BattleActor] = _wave_enemies(parent)
	var counts: Dictionary = {}
	for actor in enemies:
		if actor.unit_data == null:
			continue
		var unit_name: String = actor.unit_data.display_name
		counts[unit_name] = int(counts.get(unit_name, 0)) + 1
	var seen: Dictionary = {}
	for actor in enemies:
		if actor.unit_data == null:
			continue
		var unit_name: String = actor.unit_data.display_name
		if int(counts.get(unit_name, 0)) <= 1:
			actor.display_label = ""
		else:
			var index: int = int(seen.get(unit_name, 0)) + 1
			seen[unit_name] = index
			actor.display_label = unit_name + " " + char(64 + index)
		actor.refresh_health_bar()


func _wave_enemies(parent: Node) -> Array[BattleActor]:
	var enemies: Array[BattleActor] = []
	if parent == null:
		return enemies
	for child in parent.get_children():
		if child == null or child.is_queued_for_deletion():
			continue
		if child is BattleActor and child.is_in_group("battle_enemies"):
			enemies.append(child as BattleActor)
	return enemies


func _apply_terror(parent: Node) -> void:
	var enemies: Array[BattleActor] = []
	for node in get_tree().get_nodes_in_group("battle_enemies"):
		if node == null or node.is_queued_for_deletion():
			continue
		if node is BattleActor and parent.is_ancestor_of(node):
			enemies.append(node as BattleActor)
	BattleTerrorApply.maybe_apply(enemies)


func _is_endless() -> bool:
	return _encounter != null and _encounter.has_method("is_endless") and _encounter.call("is_endless")


func _scene_placed_enemies(parent: Node) -> Array[BattleActor]:
	var result: Array[BattleActor] = []
	for node in get_tree().get_nodes_in_group("battle_enemies"):
		if node == null or node.is_queued_for_deletion():
			continue
		if not node is BattleActor or not parent.is_ancestor_of(node):
			continue
		if String(node.name).begins_with("Wave"):
			continue
		result.append(node as BattleActor)
	return result
