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


func spend(gold: int) -> bool:
	if gold <= 0 or amount < gold:
		return false
	amount -= gold
	return true
