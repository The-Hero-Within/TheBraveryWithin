class_name BattleBuffApply
extends RefCounted

## Applies a teammate buff. Buffs have no accuracy and always land.


static func bravery_for_grade(move: BattleMoveData, grade: String) -> int:
	if move == null:
		return 0
	if grade == "perfect":
		return move.bravery_perfect_amount
	if grade == "bad":
		return move.bravery_fail_amount
	return move.bravery_amount


static func status_turns_for_grade(move: BattleMoveData, grade: String) -> int:
	if move == null:
		return 0
	var turns: int = move.apply_status_turns
	if grade == "perfect":
		turns += move.perfect_status_extra_turns
	return turns


static func apply(target: BattleActor, move: BattleMoveData, grade: String) -> Dictionary:
	var result := {
		"landed": false,
		"bravery_gained": 0,
		"status_applied": false,
		"status_id": "",
	}
	if target == null or move == null or target.unit_data == null or target.is_defeated():
		return result
	if BattleBandageUp.is_bandage(move):
		return BattleBandageUp.apply(target, grade)
	result["landed"] = true
	var bravery: int = bravery_for_grade(move, grade)
	if bravery != 0:
		result["bravery_gained"] = BattleBravery.gain(target, bravery)
	var status_id: String = move.apply_status.strip_edges()
	if status_id != "":
		result["status_applied"] = BattleStatusApply.apply(target, status_id, status_turns_for_grade(move, grade))
		result["status_id"] = status_id
		target.refresh_health_bar()
	return result
