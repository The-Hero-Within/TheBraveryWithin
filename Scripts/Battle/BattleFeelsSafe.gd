class_name BattleFeelsSafe
extends RefCounted

## Feels Safe blocks Afraid and Terrified, and cleanses Afraid already on the unit.


static func blocks_afraid(target: BattleActor) -> bool:
	return target != null and target.has_status(BattleStatusCatalog.FEELS_SAFE)


static func can_apply_afraid(target: BattleActor) -> bool:
	return target != null and not blocks_afraid(target)
