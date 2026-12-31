extends RefCounted
class_name BattleSlow

## Slow cuts Speed by 20% for the remaining turns.


const STATUS_ID := "slow"
const SPEED_REMAINING := 0.80


static func apply_to_speed(actor: BattleActor, speed: int) -> int:
	if actor == null or not actor.has_status(STATUS_ID):
		return speed
	var cut: float = float(speed) * SPEED_REMAINING
	return max(BattleStatRound.to_whole(cut, actor), 1)
