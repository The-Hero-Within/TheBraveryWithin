extends Node
class_name BattleLogic

# CTB (Conditional Turn-Based) timing: every unit owns a "next act time" on a
# shared tick counter. A turn costs TURN_TIME_BASE / speed ticks, so faster
# units come up more often. Time never advances while a command menu is open.
const TURN_TIME_BASE: float = 100.0

@export var min_damage_floor: int = 1


func percent_chance(value: float) -> float:
	if value > 1.0:
		value /= 100.0
	return clampf(value, 0.0, 1.0)


func true_hit_chance(
	_attacker: BattleActor = null,
	_target: BattleActor = null,
	accuracy_bonus: float = 0.0,
	move: BattleMoveData = null
) -> float:
	if move != null and move.lands_without_accuracy():
		return 1.0
	var accuracy: float = 0.90
	if move != null:
		accuracy = percent_chance(move.accuracy)
	return clampf(accuracy + accuracy_bonus, 0.01, 0.99)


func dodge_trigger_chance(target: BattleActor) -> float:
	if target == null or target.unit_data == null:
		return 0.0
	return percent_chance(target.unit_data.dodge_chance)


func save_chance(target: BattleActor) -> float:
	if target == null or target.unit_data == null:
		return 0.0
	return percent_chance(target.unit_data.save + target.unit_data.luck)


func status_resist_chance(attacker: BattleActor, target: BattleActor) -> float:
	if target == null or target.unit_data == null:
		return 0.0
	var resistance: float = percent_chance(target.unit_data.resistance)
	var attacker_luck: float = 0.0
	var target_luck: float = percent_chance(target.unit_data.luck)
	if attacker != null and attacker.unit_data != null:
		attacker_luck = percent_chance(attacker.unit_data.luck)
	return clampf(resistance - attacker_luck + target_luck, 0.0, 1.0)


func calculate_damage(attacker: BattleActor, target: BattleActor, move: BattleMoveData, modifiers: Dictionary = {}) -> Dictionary:
	return resolve_hit(attacker, target, move, randf(), randf(), randf(), randf(), modifiers)


## Resolve one hit. Crit is checked before weak hit, and a hit cannot be both.
## Resistance is checked after Accuracy and before damage.
## Hit chance is the move's base accuracy plus or minus the minigame bonus, clamped to 1%-99%.
## Dodge is not rolled here. A dodge happens only after a successful defense minigame.
func resolve_hit(
	attacker: BattleActor,
	target: BattleActor,
	move: BattleMoveData,
	hit_roll: float,
	crit_roll: float,
	weak_roll: float,
	resist_roll: float = 1.0,
	modifiers: Dictionary = {}
) -> Dictionary:
	if attacker == null or target == null or move == null or attacker.unit_data == null or target.unit_data == null:
		return {"damage": 0, "was_crit": false, "was_weak": false, "missed": true, "dodged": false, "status_resisted": true}

	if modifiers.get("guaranteed_miss", false):
		return {"damage": 0, "was_crit": false, "was_weak": false, "missed": true, "dodged": false, "status_resisted": true}

	var accuracy_bonus: float = float(modifiers.get("accuracy_bonus", 0.0))
	var skip_accuracy: bool = modifiers.get("guaranteed_hit", false) or move.lands_without_accuracy()
	if not skip_accuracy and hit_roll > true_hit_chance(attacker, target, accuracy_bonus, move):
		return {"damage": 0, "was_crit": false, "was_weak": false, "missed": true, "dodged": false, "status_resisted": true}

	var status_resisted: bool = resist_roll < status_resist_chance(attacker, target)

	var random_bonus: int = randi_range(move.random_damage_min, move.random_damage_max)
	var move_base: float = float(attacker.unit_data.base_damage)
	if move.base_damage >= 0:
		move_base = float(move.base_damage)
	var base_damage: float = move_base + float(modifiers.get("base_damage_bonus", 0.0))
	var raw_damage: float = (base_damage + float(random_bonus)) * move.damage_multiplier
	var final_damage: int = BattleDamageRound.to_whole(raw_damage, attacker, target) - target.unit_data.defense

	var was_crit: bool = false
	var was_weak: bool = false
	var crit_chance: float = attacker.unit_data.crit_chance + move.crit_chance_bonus + float(modifiers.get("crit_bonus", 0.0))
	if move.crit_chance >= 0.0:
		crit_chance = move.crit_chance + float(modifiers.get("crit_bonus", 0.0))
	var weak_chance: float = attacker.unit_data.weak_chance + move.weak_hit_chance

	if crit_roll <= crit_chance:
		final_damage = BattleDamageRound.to_whole(float(final_damage) * attacker.unit_data.crit_multiplier, attacker, target)
		was_crit = true
	elif weak_roll <= weak_chance:
		final_damage = BattleDamageRound.to_whole(float(final_damage) * attacker.unit_data.weak_hit_multiplier, attacker, target)
		was_weak = true

	var damage: int = max(final_damage, min_damage_floor)
	var damage_scale: float = float(modifiers.get("damage_scale", 1.0))
	if not is_equal_approx(damage_scale, 1.0):
		damage = max(BattleDamageRound.to_whole(float(damage) * damage_scale, attacker, target), min_damage_floor)

	return {
		"damage": damage,
		"was_crit": was_crit,
		"was_weak": was_weak,
		"missed": false,
		"dodged": false,
		"status_resisted": status_resisted,
	}


func turn_delay(actor: BattleActor) -> float:
	var speed: int = actor.effective_speed() if actor != null else 1
	return TURN_TIME_BASE / float(max(speed, 1))


# Deterministic tie-break: earlier act time wins; on a tie the faster unit
# goes first, and players beat enemies.
func _acts_before(a: BattleActor, b: BattleActor, times: Dictionary) -> bool:
	var time_a: float = times[a]
	var time_b: float = times[b]
	if not is_equal_approx(time_a, time_b):
		return time_a < time_b
	var speed_a: int = a.effective_speed() if a != null else 1
	var speed_b: int = b.effective_speed() if b != null else 1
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
