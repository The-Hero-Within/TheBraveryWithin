extends Node
class_name BattleLogic

@export var min_damage_floor: int = 1


func calculate_damage(attacker: BattleActor, target: BattleActor, move: BattleMoveData) -> Dictionary:
	var random_bonus: int = randi_range(move.random_damage_min, move.random_damage_max)
	var raw_damage: float = float(attacker.unit_data.base_damage + random_bonus) * move.damage_multiplier
	var final_damage: int = roundi(raw_damage) - target.unit_data.defense

	var was_crit: bool = false
	var was_weak: bool = false

	if randf() <= attacker.unit_data.crit_chance + move.crit_chance_bonus:
		final_damage = roundi(float(final_damage) * move.crit_multiplier)
		was_crit = true

	if randf() <= attacker.unit_data.weak_chance + move.weak_hit_chance:
		final_damage = roundi(float(final_damage) * move.weak_hit_multiplier)
		was_weak = true

	return {
		"damage": max(final_damage, min_damage_floor),
		"was_crit": was_crit,
		"was_weak": was_weak,
	}


func sort_by_speed_descending(a: BattleActor, b: BattleActor) -> bool:
	return a.unit_data.speed > b.unit_data.speed
