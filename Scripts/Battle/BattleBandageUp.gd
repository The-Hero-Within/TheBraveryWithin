extends RefCounted
class_name BattleBandageUp

## Bandage Up heals one ally and can cleanse debuffs. It always lands.


const MOVE_NAME := "Bandage Up"
const HEAL_NORMAL := 12
const HEAL_NO_DEBUFF := 15
const HEAL_FAIL := 4
const HEAL_PERFECT_BONUS := 3


static func is_bandage(move: BattleMoveData) -> bool:
	return move != null and move.display_name.strip_edges() == MOVE_NAME


static func heal_for_grade(target: BattleActor, grade: String) -> int:
	if grade == "bad":
		return HEAL_FAIL
	var amount: int = HEAL_NO_DEBUFF if not BattleDebuffCleanse.has_debuff(target) else HEAL_NORMAL
	if grade == "perfect":
		amount += HEAL_PERFECT_BONUS
	return amount


static func apply(target: BattleActor, grade: String, cleanse_index: int = -1) -> Dictionary:
	var result := {
		"landed": false,
		"bravery_gained": 0,
		"status_applied": false,
		"status_id": "",
		"healed": 0,
		"cleansed": PackedStringArray(),
	}
	if target == null or target.unit_data == null or target.is_defeated():
		return result
	result["landed"] = true
	var heal: int = heal_for_grade(target, grade)
	var before: int = target.current_hp
	target.current_hp = min(target.current_hp + heal, target.unit_data.max_hp)
	result["healed"] = target.current_hp - before
	if grade == "perfect":
		result["cleansed"] = BattleDebuffCleanse.cleanse_all(target)
	elif grade != "bad":
		var removed: String = BattleDebuffCleanse.cleanse_one(target, cleanse_index)
		if removed != "":
			result["cleansed"] = PackedStringArray([removed])
	target.refresh_health_bar()
	return result
