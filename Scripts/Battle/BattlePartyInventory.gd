class_name BattlePartyInventory
extends RefCounted

## Items currently in the party's possession.
## This pass starts empty. The three items and currency come later.

var _items: Array[BattleItemData] = []


func owned_items() -> Array[BattleItemData]:
	return _items.duplicate()


func is_empty() -> bool:
	return _items.is_empty()


func add_item(item: BattleItemData) -> void:
	if item == null:
		return
	_items.append(item)
