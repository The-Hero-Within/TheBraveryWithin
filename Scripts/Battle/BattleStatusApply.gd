class_name BattleStatusApply
extends RefCounted

## Applies a status from resource data. Reapplying keeps the longer remaining timer.


static func apply(target: BattleActor, status_id: String, turns: int = 0) -> bool:
	if target == null or target.is_defeated():
		return false
	var key: String = status_id.strip_edges()
	if key.is_empty() or BattleStatusCatalog.is_blocked(key):
		return false
	if key == BattleStatusCatalog.AFRAID or key == BattleStatusCatalog.TERRIFIED:
		return BattleFearApply.apply_afraid(target, "status")
	var data: BattleStatusData = BattleStatusCatalog.get_status(key)
	var duration: int = turns
	if duration <= 0 and data != null:
		duration = data.default_turns
	if duration <= 0:
		duration = 1
	target.set_status_turns(key, duration)
	if key == BattleStatusCatalog.FEELS_SAFE:
		BattleFearApply.cleanse_afraid(target)
	return true


static func try_apply_on_hit(
	target: BattleActor,
	move: BattleMoveData,
	status_resisted: bool,
	chance_roll: float = -1.0
) -> bool:
	if target == null or move == null or status_resisted:
		return false
	var status_id: String = move.on_hit_apply_status.strip_edges()
	if status_id.is_empty():
		return false
	var chance: float = move.on_hit_status_chance
	if chance > 1.0:
		chance /= 100.0
	chance = clampf(chance, 0.0, 1.0)
	var roll: float = chance_roll if chance_roll >= 0.0 else randf()
	if roll > chance:
		return false
	return apply(target, status_id, move.on_hit_status_turns)
