extends RefCounted
class_name BattleDamageRound

## Player attacks round up. Damage players take rounds down.


static func to_whole(value: float, attacker: BattleActor, target: BattleActor) -> int:
	if attacker != null and attacker.is_in_group("battle_players"):
		return ceili(value)
	if target != null and target.is_in_group("battle_players"):
		return floori(value)
	return roundi(value)
