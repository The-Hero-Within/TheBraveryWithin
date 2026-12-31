class_name BattleItemCatalog
extends RefCounted

## The first three word-only battle items. Use effects are not authored yet.

const HEALING_POTION_PATH := "res://Resources/BattleItems/HealingPotion.tres"
const BRAVE_JUICE_PATH := "res://Resources/BattleItems/BraveJuice.tres"
const SUGAR_CUBE_PATH := "res://Resources/BattleItems/SugarCube.tres"
const REVIVAL_STONE_PATH := "res://Resources/BattleItems/RevivalStone.tres"


static func all_items() -> Array[BattleItemData]:
	return _load_items([HEALING_POTION_PATH, BRAVE_JUICE_PATH, SUGAR_CUBE_PATH])


static func shop_items() -> Array[BattleItemData]:
	return _load_items([HEALING_POTION_PATH, BRAVE_JUICE_PATH, SUGAR_CUBE_PATH, REVIVAL_STONE_PATH])


static func revival_stone() -> BattleItemData:
	return load(REVIVAL_STONE_PATH) as BattleItemData


static func _load_items(paths: Array) -> Array[BattleItemData]:
	var items: Array[BattleItemData] = []
	for path in paths:
		var item: BattleItemData = load(str(path)) as BattleItemData
		if item != null:
			items.append(item)
	return items


static func random_item() -> BattleItemData:
	var items: Array[BattleItemData] = all_items()
	if items.is_empty():
		return null
	return items[randi() % items.size()]
