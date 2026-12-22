extends RefCounted
class_name BattleWaveSelector

## Equal-chance prefab pick. The same template cannot return for the next 2 waves.

const NO_REPEAT_WAVES := 2

var _templates: Array[Resource] = []
var _recent: Array[int] = []


func setup(templates: Array[Resource]) -> void:
	_templates.clear()
	for template in templates:
		if template != null and template.has_method("get_enemy_scenes"):
			_templates.append(template)
	_recent.clear()


func pick() -> Resource:
	if _templates.is_empty():
		return null
	var eligible: Array[int] = _eligible_indices()
	var chosen: int = eligible[randi() % eligible.size()]
	_recent.append(chosen)
	while _recent.size() > NO_REPEAT_WAVES:
		_recent.pop_front()
	return _templates[chosen]


func recent_indices() -> Array[int]:
	return _recent.duplicate()


func template_count() -> int:
	return _templates.size()


func _eligible_indices() -> Array[int]:
	var eligible: Array[int] = []
	for i in range(_templates.size()):
		if not _recent.has(i):
			eligible.append(i)
	if eligible.is_empty():
		for i in range(_templates.size()):
			eligible.append(i)
	return eligible
