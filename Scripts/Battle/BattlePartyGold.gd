class_name BattlePartyGold
extends RefCounted

## Gold earned during the current run. Tracked behind the scenes.

var amount: int = 0


func reset() -> void:
	amount = 0


func add(gold: int) -> void:
	if gold <= 0:
		return
	amount += gold
