extends Resource
class_name DesertTier1EncounterData

## Arcade Desert tier 1. Every wave, including 5th and 10th, picks from these templates.

@export var encounter_name: String = "Desert Tier 1"
@export var templates: Array[Resource] = []

var _selector: BattleWaveSelector


func get_waves() -> Array[Resource]:
	return []


func is_endless() -> bool:
	return true


func reset_selection() -> void:
	_selector = null


func get_wave_for_number(_wave_number: int) -> Resource:
	_ensure_selector()
	return _selector.pick()


func template_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for template in templates:
		if template != null and "wave_name" in template:
			names.append(str(template.wave_name))
	return names


func _ensure_selector() -> void:
	if _selector != null:
		return
	_selector = BattleWaveSelector.new()
	_selector.setup(templates)
