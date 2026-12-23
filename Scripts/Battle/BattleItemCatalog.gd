class_name BattleItemCatalog
extends RefCounted

## The first three word-only battle items. Use effects are not authored yet.

const HEALING_POTION_PATH := "res://Resources/BattleItems/HealingPotion.tres"
const BRAVE_JUICE_PATH := "res://Resources/BattleItems/BraveJuice.tres"
const SUGAR_CUBE_PATH := "res://Resources/BattleItems/SugarCube.tres"


static func all_items() -> Array[BattleItemData]:
	var items: Array[BattleItemData] = []
	for path in [HEALING_POTION_PATH, BRAVE_JUICE_PATH, SUGAR_CUBE_PATH]:
		var item: BattleItemData = load(path) as BattleItemData
		if item != null:
			items.append(item)
	return items


static func random_item() -> BattleItemData:
	var items: Array[BattleItemData] = all_items()
	if items.is_empty():
		return null
	return items[randi() % items.size()]
