class_name BattleBleeding
extends RefCounted

## Bleeding deals a random 3-7 HP at the start of the affected unit's turn.


static func tick_damage(data: BattleStatusData = null) -> int:
	var low: int = 3
	var high: int = 7
	if data != null and data.has_tick_damage():
		low = data.tick_damage_min
		high = max(data.tick_damage_max, low)
	return randi_range(low, high)


static func apply_tick(target: BattleActor, forced_damage: int = -1) -> int:
	if target == null or target.is_defeated() or not target.has_status(BattleStatusCatalog.BLEEDING):
		return 0
	var data: BattleStatusData = BattleStatusCatalog.get_status(BattleStatusCatalog.BLEEDING)
	var damage: int = forced_damage if forced_damage >= 0 else tick_damage(data)
	damage = max(damage, 0)
	target.current_hp = max(target.current_hp - damage, 0)
	target.refresh_health_bar()
	return damage
