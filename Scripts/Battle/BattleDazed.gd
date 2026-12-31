extends RefCounted
class_name BattleDazed

## Dazed lowers accuracy by 15 percentage points.


const STATUS_ID := "dazed"
const ACCURACY_PENALTY := 15.0


static func apply_to_accuracy(actor: BattleActor, accuracy: float) -> float:
	if actor == null or not actor.has_status(STATUS_ID):
		return accuracy
	var percent: float = accuracy * 100.0 if accuracy <= 1.0 else accuracy
	var lowered: float = percent - ACCURACY_PENALTY
	var whole: int = BattleStatRound.to_whole(lowered, actor)
	return clampf(float(whole) / 100.0, 0.0, 1.0)
