class_name BattleDefeatRewards
extends RefCounted

## Awards gold and a possible item drop when an enemy dies.

static func award_enemy_death(
	enemy: BattleActor,
	gold: BattlePartyGold,
	inventory: BattlePartyInventory,
	battle_ui: BattleUI,
	forced_gold: int = -1,
	force_drop: bool = false,
	forced_item: BattleItemData = null,
	show_popup: bool = true
) -> Dictionary:
	var earned: int = BattleGoldAward.amount_for(enemy, forced_gold)
	if gold != null:
		gold.add(earned)
	if show_popup and battle_ui != null and earned > 0:
		battle_ui.show_gold(enemy, earned)
	var dropped: BattleItemData = BattleItemDrop.maybe_drop(force_drop, forced_item)
	if dropped != null and inventory != null:
		inventory.add_item(dropped)
	return {"gold": earned, "item": dropped}
