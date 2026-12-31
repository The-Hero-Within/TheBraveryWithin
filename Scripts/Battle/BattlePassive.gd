extends RefCounted
class_name BattlePassive

## Checks authored passives whenever their conditions can fire, on anyone's turn.


static func is_passive_move(move: BattleMoveData) -> bool:
	return move != null and (move.is_passive or move.move_kind.strip_edges() == "passive")


static func description_for(move: BattleMoveData) -> String:
	if move == null:
		return ""
	if move.description.strip_edges() != "":
		return move.description
	if BattleDazzle.is_dazzle(move):
		return BattleDazzle.DESCRIPTION
	return move.display_name


static func after_hit(
	attacker: BattleActor,
	target: BattleActor,
	result: Dictionary,
	chance_roll: float = -1.0
) -> Dictionary:
	var triggered := {
		"dazzle": false,
		"status_id": "",
		"status_target": null,
	}
	if attacker == null or target == null or result.is_empty():
		return triggered
	if BattleDazzle.try_trigger(target, attacker, target, result, chance_roll):
		triggered["dazzle"] = true
		triggered["status_id"] = BattleDazed.STATUS_ID
		triggered["status_target"] = attacker
	return triggered
