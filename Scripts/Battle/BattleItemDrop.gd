class_name BattleItemDrop
extends RefCounted

## Each enemy death has a 7 percent chance to drop one of the three items.

const DROP_CHANCE := 0.07


static func maybe_drop(force_drop: bool = false, forced_item: BattleItemData = null) -> BattleItemData:
	if forced_item != null:
		return forced_item
	if not force_drop and randf() >= DROP_CHANCE:
		return null
	return BattleItemCatalog.random_item()
