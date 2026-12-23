class_name BattleGoldAward
extends RefCounted

## Gold from a dead enemy. Terror uses 4-7 even if the enemy also has a tier.

const TIER_1_MIN := 1
const TIER_1_MAX := 3
const TIER_2_MIN := 2
const TIER_2_MAX := 5
const TERROR_MIN := 4
const TERROR_MAX := 7


static func amount_for(actor: BattleActor, forced_amount: int = -1) -> int:
	if forced_amount >= 0:
		return forced_amount
	if actor != null and actor.unit_data != null and actor.unit_data.is_terror:
		return randi_range(TERROR_MIN, TERROR_MAX)
	var tier: int = BattleEnemyTiers.tier_for(actor)
	if tier == 1:
		return randi_range(TIER_1_MIN, TIER_1_MAX)
	if tier == 2:
		return randi_range(TIER_2_MIN, TIER_2_MAX)
	push_error("Enemy has no gold tier: %s" % BattleEnemyTiers.missing_tier_name(actor))
	return 0


static func popup_text(amount: int) -> String:
	return "+%d Gold" % amount
