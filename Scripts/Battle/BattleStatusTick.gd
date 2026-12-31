class_name BattleStatusTick
extends RefCounted

## Start-of-turn status ticks. Bleeding damages first, then every timer counts down.


static func start_of_turn(target: BattleActor, bleeding_damage: int = -1) -> Dictionary:
	var result := {
		"bleeding_damage": 0,
		"defeated": false,
		"expired": PackedStringArray(),
	}
	if target == null or target.is_defeated():
		return result
	if target.has_status(BattleStatusCatalog.BLEEDING):
		result["bleeding_damage"] = BattleBleeding.apply_tick(target, bleeding_damage)
		if target.is_defeated():
			result["defeated"] = true
			target.clear_all_statuses()
			return result
	result["expired"] = target.tick_status_timers()
	return result
