class_name BattleEnemyTiers
extends RefCounted

## Hidden gold tiers for current enemies.
## Snake and Coyote are tier 1. Buzzard and Skeleton are tier 2.

const TIER_1_IDS: PackedStringArray = ["snake", "coyote"]
const TIER_2_IDS: PackedStringArray = ["buzzard", "skeleton"]


static func tier_for(actor: BattleActor) -> int:
	if actor == null or actor.unit_data == null:
		return 0
	if actor.unit_data.tier > 0:
		return actor.unit_data.tier
	var unit_id: String = actor.unit_data.id.strip_edges().to_lower()
	if TIER_1_IDS.has(unit_id):
		return 1
	if TIER_2_IDS.has(unit_id):
		return 2
	return 0


static func missing_tier_name(actor: BattleActor) -> String:
	if actor == null or actor.unit_data == null:
		return "unknown enemy"
	if not actor.unit_data.display_name.is_empty():
		return actor.unit_data.display_name
	if not actor.unit_data.id.is_empty():
		return actor.unit_data.id
	return String(actor.name)
