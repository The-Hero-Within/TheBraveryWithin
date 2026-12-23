class_name BattlePartyInventory
extends RefCounted

## Items currently in the party's possession.
## A run starts empty. Drops add items during combat.

var _items: Array[BattleItemData] = []


func owned_items() -> Array[BattleItemData]:
	return _items.duplicate()


func is_empty() -> bool:
	return _items.is_empty()


func add_item(item: BattleItemData) -> void:
	if item == null:
		return
	_items.append(item)


func consume_item(item: BattleItemData) -> bool:
	if item == null:
		return false
	for i in range(_items.size()):
		var owned: BattleItemData = _items[i]
		if owned == item or (owned != null and owned.id == item.id):
			_items.remove_at(i)
			return true
	return false


func clear() -> void:
	_items.clear()
