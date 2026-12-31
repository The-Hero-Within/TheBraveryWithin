extends Node
class_name BattleComboChain

## Picks the next combo move in list order and tracks this turn's combo state.
## A combo needs the move off cooldown, its resource condition met, and a
## successful minigame on the attack right before it.

const PREVIOUS_LANDED := "previous_landed"
const ANY_CRIT_THIS_TURN := "any_crit_this_turn"
const TARGET_BURNING := "target_burning"
const TARGET_BLEEDING := "target_bleeding"
const PERFECT_BONUS_MIN := 1
const PERFECT_BONUS_MAX := 2

var previous_minigame_success: bool = false
var previous_landed: bool = false
var any_crit_this_turn: bool = false
var next_base_bonus: float = 0.0


func reset_turn() -> void:
	previous_minigame_success = false
	previous_landed = false
	any_crit_this_turn = false
	next_base_bonus = 0.0


func consume_base_bonus() -> float:
	var bonus: float = next_base_bonus
	next_base_bonus = 0.0
	return bonus


func record_attack(minigame_success: bool, landed: bool, any_crit: bool, perfect: bool) -> void:
	previous_minigame_success = minigame_success
	previous_landed = landed
	if any_crit:
		any_crit_this_turn = true
	if minigame_success and perfect:
		next_base_bonus = float(randi_range(PERFECT_BONUS_MIN, PERFECT_BONUS_MAX))
	else:
		next_base_bonus = 0.0


func can_combo(move: BattleMoveData) -> bool:
	return move != null and move.combo_condition.strip_edges() != ""


func condition_met(move: BattleMoveData, target: BattleActor = null) -> bool:
	if move == null:
		return false
	match move.combo_condition.strip_edges():
		PREVIOUS_LANDED:
			return previous_landed
		ANY_CRIT_THIS_TURN:
			return any_crit_this_turn
		TARGET_BURNING:
			return target != null and target.has_status("burning")
		TARGET_BLEEDING:
			return target != null and target.has_status("bleeding")
		_:
			return false


func next_combo_move(attacker: BattleActor, current_move: BattleMoveData, target: BattleActor = null) -> BattleMoveData:
	if attacker == null or attacker.unit_data == null or current_move == null:
		return null
	if not previous_minigame_success:
		return null
	var moves: Array[BattleMoveData] = attacker.unit_data.moves
	var start_index: int = moves.find(current_move) + 1
	if start_index <= 0:
		return null
	for index in range(start_index, moves.size()):
		var move: BattleMoveData = moves[index]
		if not can_combo(move):
			continue
		if attacker.is_move_on_cooldown(move):
			continue
		if condition_met(move, target):
			return move
	return null
