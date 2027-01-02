extends Node
class_name BattleAttackMinigame

## Starts the attack minigame assigned to a move and maps performance to hit modifiers.
## "random" is the only type that picks a minigame instead of using the move assignment.
## Battle animations slow to 0.2 before the prompt, then restore when it ends.
## Sheriff and Deputy shots use the ring minigame. The timing bar stays available.

const AVAILABLE_TYPES: PackedStringArray = ["timing_bar", "shot_ring"]
const SHOT_RING_TYPE := "shot_ring"
const TIMING_BAR_TYPE := "timing_bar"
const PERFECT_QUALITY := 0.99
const WORST_SUCCESS_QUALITY := 0.1

var minigame: MiniGame
var shot_ring: BattleShotRingMinigame
var animation_speed: BattleAnimationSpeed
var battle_root: Node


func setup(attack_minigame: MiniGame, speed: BattleAnimationSpeed = null, root: Node = null) -> void:
	minigame = attack_minigame
	animation_speed = speed
	battle_root = root
	_ensure_shot_ring()


func has_minigame(move: BattleMoveData) -> bool:
	if move == null:
		return false
	return move.minigame_type.strip_edges() != "none"


func assigned_type(move: BattleMoveData) -> String:
	if move == null:
		return TIMING_BAR_TYPE
	var requested: String = move.minigame_type.strip_edges()
	if requested == "random":
		return AVAILABLE_TYPES[randi() % AVAILABLE_TYPES.size()]
	if requested.is_empty():
		return TIMING_BAR_TYPE
	return requested


func modifiers_from_quality(quality: float, timed_out: bool = false) -> Dictionary:
	if timed_out or quality <= 0.0:
		return {
			"grade": "bad",
			"quality": 0.0 if timed_out else quality,
			"timed_out": timed_out,
			"guaranteed_miss": true,
			"guaranteed_hit": false,
			"accuracy_bonus": 0.0,
			"crit_bonus": 0.0,
			"base_damage_bonus": 0.0,
		}
	if quality >= PERFECT_QUALITY:
		return {
			"grade": "perfect",
			"quality": quality,
			"timed_out": false,
			"guaranteed_miss": false,
			"guaranteed_hit": true,
			"accuracy_bonus": 0.0,
			"crit_bonus": 0.10,
			"base_damage_bonus": 3.0,
		}
	var span: float = max(PERFECT_QUALITY - WORST_SUCCESS_QUALITY, 0.01)
	var t: float = clampf((quality - WORST_SUCCESS_QUALITY) / span, 0.0, 1.0)
	return {
		"grade": "other",
		"quality": quality,
		"timed_out": false,
		"guaranteed_miss": false,
		"guaranteed_hit": false,
		"accuracy_bonus": lerpf(0.01, 0.05, t),
		"crit_bonus": 0.0,
		"base_damage_bonus": lerpf(-5.0, 3.0, t),
	}


func run_for_move(move: BattleMoveData, target: BattleActor = null, attacker: BattleActor = null) -> Dictionary:
	if not has_minigame(move):
		return modifiers_from_quality(0.0)
	if animation_speed != null:
		animation_speed.slow_on_screen(battle_root)
	var kind: String = assigned_type(move)
	var result: Dictionary = {}
	if kind == SHOT_RING_TYPE:
		_ensure_shot_ring()
		if shot_ring == null:
			if animation_speed != null:
				animation_speed.restore()
			return modifiers_from_quality(0.0, true)
		shot_ring.run(battle_root, target)
		result = await shot_ring.completed
	else:
		if minigame == null:
			if animation_speed != null:
				animation_speed.restore()
			return modifiers_from_quality(0.0)
		minigame.run(kind, attacker)
		result = await minigame.completed
	if animation_speed != null:
		animation_speed.restore()
	return modifiers_from_quality(
		float(result.get("quality", 0.0)),
		bool(result.get("timed_out", false))
	)


func _ensure_shot_ring() -> void:
	if battle_root == null:
		return
	shot_ring = battle_root.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	if shot_ring != null:
		return
	shot_ring = BattleShotRingMinigame.new()
	shot_ring.name = "BattleShotRingMinigame"
	battle_root.add_child(shot_ring)
