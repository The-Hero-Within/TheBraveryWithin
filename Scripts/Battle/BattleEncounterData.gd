extends Resource
class_name BattleEncounterData

# VERSION CHECK: BattleEncounterData reusable wave slots FIX1 - Resource fallback

# Each slot holds a reusable BattleWaveData resource.
# These are typed as Resource instead of BattleWaveData so Godot will not break
# if BattleWaveData.gd has not finished saving/reloading yet.
# BattleController can still call get_enemy_scenes() on each wave.
@export var encounter_name: String = "Battle Encounter"

@export var wave_1: Resource
@export var wave_2: Resource
@export var wave_3: Resource
@export var wave_4: Resource
@export var wave_5: Resource


func get_waves() -> Array[Resource]:
	var waves: Array[Resource] = []

	_add_wave_if_valid(waves, wave_1)
	_add_wave_if_valid(waves, wave_2)
	_add_wave_if_valid(waves, wave_3)
	_add_wave_if_valid(waves, wave_4)
	_add_wave_if_valid(waves, wave_5)

	return waves


func _add_wave_if_valid(waves: Array[Resource], wave: Resource) -> void:
	if wave == null:
		return

	if not wave.has_method("get_enemy_scenes"):
		push_warning("Encounter wave slot does not have get_enemy_scenes(). Make sure this slot uses a BattleWaveData resource.")
		return

	waves.append(wave)


func get_wave_count() -> int:
	return get_waves().size()


func get_wave_at_index(index: int) -> Resource:
	var waves: Array[Resource] = get_waves()

	if index < 0 or index >= waves.size():
		return null

	return waves[index]
