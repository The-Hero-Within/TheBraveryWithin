extends Node
class_name BattleFanShotAttack

## Resolves a multi-ring shot move one ring at a time. Each ring maps to its
## own hit, shoot animation, and damage. A missed ring misses only that shot.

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

	var ring_count: int = max(move.shot_ring_count, 1)
	var interval: float = maxf(move.shot_ring_interval, 0.0)
	fan_rings.run(battle_root, target, ring_count, interval)

	var combat_sounds: BattleCombatSounds = null
	if battle_root != null:
		combat_sounds = battle_root.get_node_or_null("BattleCombatSounds") as BattleCombatSounds

	for index in range(ring_count):
		while fan_rings.result_at(index).is_empty() and fan_rings.is_running():
			await get_tree().process_frame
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
		if combat_sounds != null:
			combat_sounds.on_attack(attacker)
		await attacker.play_move_animation(move)
		if target == null or not is_instance_valid(target) or target.is_defeated():
			break
		var applied: Dictionary = await combat_apply.apply_move(
			attacker,
			target,
			move,
			hit_modifiers,
			inspecting
		)
		if applied.get("landed_hit", false):
			landed_hit = true
		if applied.get("any_crit", false):
			any_crit = true
		if target.is_defeated():
			break

	if animation_speed != null:
		animation_speed.restore()
	fan_rings.stop()
	return {
		"landed_hit": landed_hit,
		"any_crit": any_crit,
		"minigame_success": minigame_success,
		"perfect": perfect,
	}
