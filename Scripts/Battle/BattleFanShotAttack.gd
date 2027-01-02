extends Node
class_name BattleFanShotAttack

## Resolves a multi-ring shot move. The crosshairs come first, one per shot: the first on
## the chosen target, each of the rest on a random living enemy. Then the attack plays
## once, with a gunshot for every shot, and the shots land one after another. A missed
## crosshair misses only that shot.

## Between one shot landing and the next.
const SHOT_GAP_SECONDS := 0.12
## Between gunshot sounds. The muzzle flashes sit two frames apart at 24 frames a second.
const SHOT_SOUND_GAP_SECONDS := 2.0 / 24.0

## On, the shot at the chosen target cannot miss. The tutorial fight turns this on.
var first_shot_always_hits: bool = false

var fan_rings: BattleFanShotRings
var attack_minigame: BattleAttackMinigame
var combat_apply: BattleCombatApply
var battle_ui: BattleUI
var animation_speed: BattleAnimationSpeed
var battle_root: Node


func setup(
	rings: BattleFanShotRings,
	minigame: BattleAttackMinigame,
	apply: BattleCombatApply,
	ui: BattleUI,
	speed: BattleAnimationSpeed,
	root: Node
) -> void:
	fan_rings = rings
	attack_minigame = minigame
	combat_apply = apply
	battle_ui = ui
	animation_speed = speed
	battle_root = root


func execute(
	attacker: BattleActor,
	target: BattleActor,
	move: BattleMoveData,
	inspecting: bool,
	combo_base_bonus: float = 0.0
) -> Dictionary:
	var landed_hit: bool = false
	var any_crit: bool = false
	var minigame_success: bool = false
	var perfect: bool = false
	if attacker == null or target == null or move == null or fan_rings == null or attack_minigame == null:
		return {"landed_hit": false, "any_crit": false, "minigame_success": false, "perfect": false}

	if animation_speed != null:
		animation_speed.slow_on_screen(battle_root)

	var targets: Array[BattleActor] = _pick_targets(target, max(move.shot_ring_count, 1))
	await fan_rings.run(battle_root, targets, maxf(move.shot_ring_interval, 0.0))
	if animation_speed != null:
		animation_speed.restore()

	var combat_sounds: BattleCombatSounds = null
	if battle_root != null:
		combat_sounds = battle_root.get_node_or_null("BattleCombatSounds") as BattleCombatSounds
	# Not waited for: the shots land while the attack plays.
	attacker.play_move_animation(move)
	var started_msec: int = Time.get_ticks_msec()
	await attacker.wait_battle_seconds(move.fire_seconds)
	if combat_sounds != null:
		_play_shot_sounds(combat_sounds, attacker, targets.size())

	for index in range(targets.size()):
		var shot_target: BattleActor = targets[index]
		if not is_instance_valid(shot_target) or shot_target.is_defeated():
			var living: Array[BattleActor] = _living_enemies()
			if living.is_empty():
				break
			shot_target = living.pick_random()
		var performance: Dictionary = fan_rings.result_at(index)
		if performance.is_empty():
			performance = {"quality": 0.0, "timed_out": true, "grade": "bad"}
		var hit_modifiers: Dictionary = attack_minigame.modifiers_from_quality(
			float(performance.get("quality", 0.0)),
			bool(performance.get("timed_out", false))
		)
		if str(hit_modifiers.get("grade", "")) != "bad":
			minigame_success = true
		if str(hit_modifiers.get("grade", "")) == "perfect":
			perfect = true
		hit_modifiers["base_damage_bonus"] = float(hit_modifiers.get("base_damage_bonus", 0.0)) + combo_base_bonus
		if index == 0 and first_shot_always_hits:
			hit_modifiers["guaranteed_miss"] = false
			hit_modifiers["guaranteed_hit"] = true
		var applied: Dictionary = await combat_apply.apply_move(
			attacker,
			shot_target,
			move,
			hit_modifiers,
			inspecting
		)
		if applied.get("landed_hit", false):
			landed_hit = true
		if applied.get("any_crit", false):
			any_crit = true
		await attacker.wait_battle_seconds(SHOT_GAP_SECONDS)

	var animation_left: float = attacker.move_animation_seconds(move) - (Time.get_ticks_msec() - started_msec) / 1000.0
	if animation_left > 0.0:
		await attacker.wait_battle_seconds(animation_left)
	fan_rings.stop()
	return {
		"landed_hit": landed_hit,
		"any_crit": any_crit,
		"minigame_success": minigame_success,
		"perfect": perfect,
	}


## One gunshot per shot, in step with the muzzle flashes rather than the damage numbers.
func _play_shot_sounds(combat_sounds: BattleCombatSounds, attacker: BattleActor, count: int) -> void:
	for shot in range(count):
		if shot > 0:
			await attacker.wait_battle_seconds(SHOT_SOUND_GAP_SECONDS)
		combat_sounds.on_shot(attacker)


## The chosen target always takes one shot. Every other shot picks any living enemy.
func _pick_targets(target: BattleActor, count: int) -> Array[BattleActor]:
	var targets: Array[BattleActor] = [target]
	var living: Array[BattleActor] = _living_enemies()
	for _shot in range(1, count):
		targets.append(target if living.is_empty() else living.pick_random())
	return targets


func _living_enemies() -> Array[BattleActor]:
	var living: Array[BattleActor] = []
	var battle: BattleController = battle_root as BattleController
	if battle == null:
		return living
	for enemy in battle.enemy_actors:
		if is_instance_valid(enemy) and not enemy.is_defeated() and enemy.visible:
			living.append(enemy)
	return living
