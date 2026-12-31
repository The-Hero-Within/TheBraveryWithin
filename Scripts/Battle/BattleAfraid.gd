class_name BattleAfraid
extends RefCounted

## Afraid lasts until its source is removed. It does not use a turn timer.


static func is_active(actor: BattleActor) -> bool:
	return actor != null and (actor.has_status(BattleStatusCatalog.AFRAID) or actor.has_status(BattleStatusCatalog.TERRIFIED))
