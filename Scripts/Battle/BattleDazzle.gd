extends RefCounted
class_name BattleDazzle

## When an enemy crits Missy, that enemy can become Dazed.


const MOVE_NAME := "Dazzle (Passive)"
const PASSIVE_ID := "dazzle"
const CHANCE := 0.15
const DAZED_TURNS := 1
const DESCRIPTION := "When an enemy lands a crit on Missy, that enemy has a 15% chance to become Dazed for 1 turn. Dazed lowers accuracy by 15%."


static func is_dazzle(move: BattleMoveData) -> bool:
	if move == null:
		return false
	if move.passive_id.strip_edges() == PASSIVE_ID:
		return true
	return move.display_name.strip_edges() == MOVE_NAME


static func owner_has_dazzle(actor: BattleActor) -> bool:
	if actor == null or actor.unit_data == null:
		return false
	for move in actor.unit_data.moves:
		if is_dazzle(move):
			return true
	return false


static func try_trigger(
	owner: BattleActor,
	attacker: BattleActor,
	target: BattleActor,
	result: Dictionary,
	chance_roll: float = -1.0
) -> bool:
	if owner == null or attacker == null or target == null:
		return false
	if owner != target:
		return false
	if not owner_has_dazzle(owner):
		return false
	if not attacker.is_in_group("battle_enemies"):
		return false
	if attacker.is_defeated():
		return false
	if result.get("missed", false) or not result.get("was_crit", false):
		return false
	var roll: float = chance_roll if chance_roll >= 0.0 else randf()
	if roll > CHANCE:
		return false
	return BattleStatusApply.apply(attacker, BattleDazed.STATUS_ID, DAZED_TURNS)
