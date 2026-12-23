class_name BattleItemTurnUse
extends RefCounted

## Tracks which item types were already used during the current unit's turn.
## A second copy of the same item type is refused even if the party owns more than one.

var _used_ids: PackedStringArray = []


func reset() -> void:
	_used_ids.clear()


func already_used(item: BattleItemData) -> bool:
	return item != null and not item.id.is_empty() and _used_ids.has(item.id)


func mark_used(item: BattleItemData) -> void:
	if item == null or item.id.is_empty() or _used_ids.has(item.id):
		return
	_used_ids.append(item.id)


func refuse_reason(item: BattleItemData) -> String:
	if already_used(item):
		return "That item was already used this turn."
	return ""
