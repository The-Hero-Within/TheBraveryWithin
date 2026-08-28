@tool
extends Resource
class_name EndlessSnakeEncounterData

# Attach this resource to BattleController.encounter_data for an endless run.
# Waves generate procedurally: snake count grows every few waves, never ends.

@export var snake_scene: PackedScene
# Add 1 extra snake every N waves (wave 1 = 1, wave 4 = 2, wave 7 = 3, ...).
@export var snakes_per_increment: int = 3
@export var max_snakes_per_wave: int = 5


func get_waves() -> Array[Resource]:
	return []  # WaveManager calls get_wave_for_number() for endless encounters


func is_endless() -> bool:
	return true


func get_wave_for_number(wave_number: int) -> Resource:
	var count: int = mini(
		1 + (wave_number - 1) / snakes_per_increment,
		max_snakes_per_wave
	)
	return _ProceduralSnakeWave.new(snake_scene, count)


# Inner class — not exported as a named resource, used only at runtime.
class _ProceduralSnakeWave:
	extends Resource

	var _scene: PackedScene
	var _count: int

	func _init(scene: PackedScene, count: int) -> void:
		_scene = scene
		_count = count

	func get_enemy_scenes() -> Array[PackedScene]:
		var result: Array[PackedScene] = []
		for _i in range(_count):
			result.append(_scene)
		return result
