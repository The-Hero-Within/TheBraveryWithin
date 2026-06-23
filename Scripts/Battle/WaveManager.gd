extends Node
class_name WaveManager

# Emitted before each enemy is freed when clearing a wave.
# BattleController listens to clean up health bars and actor arrays.
signal actor_will_be_cleared(actor: BattleActor)

@export var remove_scene_enemies_on_spawn: bool = true

var current_wave_number: int = 0
var intended_wave_count: int = 1
var waiting_for_wave_start: bool = false
var wave_is_revealed_waiting_to_start: bool = false
var active_encounter_waves: Array[Resource] = []


func initialize(encounter: Resource, wave_count_fallback: int) -> void:
	active_encounter_waves.clear()
	current_wave_number = 1
	waiting_for_wave_start = false
	wave_is_revealed_waiting_to_start = false

	if encounter == null or not encounter.has_method("get_waves"):
		intended_wave_count = max(wave_count_fallback, 1)
		return

	for wave in encounter.get_waves():
		if wave is Resource and wave.has_method("get_enemy_scenes"):
			active_encounter_waves.append(wave)

	intended_wave_count = active_encounter_waves.size() if active_encounter_waves.size() > 0 else max(wave_count_fallback, 1)


func spawn_current_wave(parent: Node) -> void:
	var wave_index: int = current_wave_number - 1

	if wave_index < 0 or wave_index >= active_encounter_waves.size():
		push_warning("No wave data for wave number " + str(current_wave_number))
		return

	if remove_scene_enemies_on_spawn:
		clear_all_enemies()

	var wave: Resource = active_encounter_waves[wave_index]
	if not wave.has_method("get_enemy_scenes"):
		push_warning("Wave data missing get_enemy_scenes()")
		return

	var i: int = 0
	for packed in wave.get_enemy_scenes():
		i += 1
		var scene := packed as PackedScene
		if scene == null:
			continue
		var instance := scene.instantiate()
		instance.name = "Wave" + str(current_wave_number) + "Enemy" + str(i)
		parent.add_child(instance)
		instance.add_to_group("battle_enemies")
		if instance is BattleActor:
			var actor := instance as BattleActor
			if actor.unit_data != null:
				actor.current_hp = actor.unit_data.max_hp


func clear_all_enemies() -> void:
	var enemies: Array[Node] = get_tree().get_nodes_in_group("battle_enemies")

	for enemy in enemies:
		if enemy == null:
			continue

		enemy.remove_from_group("battle_enemies")

		if enemy is BattleActor:
			actor_will_be_cleared.emit(enemy as BattleActor)

		enemy.queue_free()
