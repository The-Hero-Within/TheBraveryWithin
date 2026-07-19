extends Node
class_name BattleLogic

# CTB (Conditional Turn-Based) timing: every unit owns a "next act time" on a
# shared tick counter. A turn costs TURN_TIME_BASE / speed ticks, so faster
# units come up more often. Time never advances while a command menu is open.
const TURN_TIME_BASE: float = 100.0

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


func turn_delay(actor: BattleActor) -> float:
	var speed: int = actor.unit_data.speed if actor.unit_data != null else 1
	return TURN_TIME_BASE / float(max(speed, 1))


# Deterministic tie-break: earlier act time wins; on a tie the faster unit
# goes first, and players beat enemies.
func _acts_before(a: BattleActor, b: BattleActor, times: Dictionary) -> bool:
	var time_a: float = times[a]
	var time_b: float = times[b]
	if not is_equal_approx(time_a, time_b):
		return time_a < time_b
	var speed_a: int = a.unit_data.speed if a.unit_data != null else 1
	var speed_b: int = b.unit_data.speed if b.unit_data != null else 1
	if speed_a != speed_b:
		return speed_a > speed_b
	return a.is_in_group("battle_players") and not b.is_in_group("battle_players")


func pick_next_actor(times: Dictionary) -> BattleActor:
	var next_actor: BattleActor = null
	for actor in times.keys():
		if next_actor == null or _acts_before(actor, next_actor, times):
			next_actor = actor
	return next_actor


# Simulates the timeline forward to forecast the next `count` turns.
# The first entry is the actor whose turn it currently is.
func forecast_turns(times: Dictionary, count: int) -> Array[BattleActor]:
	var upcoming: Array[BattleActor] = []
	var sim: Dictionary = times.duplicate()
	while upcoming.size() < count and not sim.is_empty():
		var actor: BattleActor = pick_next_actor(sim)
		if actor == null:
			break
		upcoming.append(actor)
		sim[actor] = sim[actor] + turn_delay(actor)
	return upcoming
