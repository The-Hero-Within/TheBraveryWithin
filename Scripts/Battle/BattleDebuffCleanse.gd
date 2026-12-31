extends RefCounted
class_name BattleDebuffCleanse

## Removes debuffs from a unit. Buffs such as Feels Safe stay.


static func debuff_ids(target: BattleActor) -> PackedStringArray:
	var ids: PackedStringArray = []
	if target == null:
		return ids
	for status in target.active_statuses:
		if _is_debuff(status):
			ids.append(status)
	return ids


static func has_debuff(target: BattleActor) -> bool:
	return not debuff_ids(target).is_empty()


static func cleanse_one(target: BattleActor, forced_index: int = -1) -> String:
	var ids: PackedStringArray = debuff_ids(target)
	if ids.is_empty():
		return ""
	var index: int = forced_index
	if index < 0 or index >= ids.size():
		index = randi() % ids.size()
	var status_id: String = ids[index]
	_clear(target, status_id)
	return status_id


static func cleanse_all(target: BattleActor) -> PackedStringArray:
	var ids: PackedStringArray = debuff_ids(target)
	for status_id in ids:
		_clear(target, status_id)
	return ids


static func _is_debuff(status_id: String) -> bool:
	var data: BattleStatusData = BattleStatusCatalog.get_status(status_id)
	if data != null:
		return data.is_debuff()
	return status_id == BattleStatusCatalog.AFRAID or status_id == BattleStatusCatalog.TERRIFIED


static func _clear(target: BattleActor, status_id: String) -> void:
	if target == null:
		return
	if status_id == BattleStatusCatalog.AFRAID or status_id == BattleStatusCatalog.TERRIFIED:
		BattleFearApply.cleanse_afraid(target)
		return
	target.clear_status(status_id)
