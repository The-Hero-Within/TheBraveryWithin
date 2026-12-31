extends RefCounted
class_name BattleStatRound

## Slow and Dazed round to a whole number: up for players, down for enemies.


static func to_whole(value: float, actor: BattleActor) -> int:
	if actor != null and actor.is_in_group("battle_players"):
		return ceili(value)
	return floori(value)
