extends Node
class_name BattleAttackMinigame

## Starts the attack minigame assigned to a move and maps performance to hit modifiers.
## "random" is the only type that picks a minigame instead of using the move assignment.

const AVAILABLE_TYPES: PackedStringArray = ["timing_bar"]
const PERFECT_QUALITY := 0.99
const WORST_SUCCESS_QUALITY := 0.1

var minigame: MiniGame


func setup(attack_minigame: MiniGame) -> void:
	minigame = attack_minigame


func assigned_type(move: BattleMoveData) -> String:
	if move == null:
		return "timing_bar"
	var requested: String = move.minigame_type.strip_edges()
	if requested == "random":
		return AVAILABLE_TYPES[randi() % AVAILABLE_TYPES.size()]
	if requested.is_empty():
		return "timing_bar"
	return requested


func modifiers_from_quality(quality: float) -> Dictionary:
	if quality <= 0.0:
		return {
			"grade": "bad",
			"quality": quality,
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
		"guaranteed_miss": false,
		"guaranteed_hit": false,
		"accuracy_bonus": lerpf(0.01, 0.05, t),
		"crit_bonus": 0.0,
		"base_damage_bonus": lerpf(-5.0, 3.0, t),
	}


func run_for_move(move: BattleMoveData) -> Dictionary:
	if minigame == null:
		return modifiers_from_quality(0.0)
	minigame.run(assigned_type(move))
	var result: Dictionary = await minigame.completed
	return modifiers_from_quality(float(result.get("quality", 0.0)))
