class_name BattleBraveryTurn
extends RefCounted

## Start-of-turn Bravery drain for a friendly unit.

const DRAIN_MIN := 2
const DRAIN_MAX := 5
const AFRAID_MIN := 2
const AFRAID_MAX := 3


static func start_of_turn(
	actor: BattleActor,
	battle_ui: BattleUI = null,
	drain_roll: int = -1,
	afraid_roll: int = -1
) -> Dictionary:
	var result := {"drain": 0, "afraid_drain": 0}
	if not BattleBravery.is_friendly(actor) or actor.is_defeated():
		return result
	var drain: int = drain_roll if drain_roll >= 0 else randi_range(DRAIN_MIN, DRAIN_MAX)
	result["drain"] = BattleBravery.lose(actor, drain, battle_ui)
	if actor.has_status(BattleStatusCatalog.AFRAID) or actor.has_status(BattleStatusCatalog.TERRIFIED):
		var afraid_drain: int = afraid_roll if afraid_roll >= 0 else randi_range(AFRAID_MIN, AFRAID_MAX)
		result["afraid_drain"] = BattleBravery.lose(actor, afraid_drain, battle_ui)
	return result
