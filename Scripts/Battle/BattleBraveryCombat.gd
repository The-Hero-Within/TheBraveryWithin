class_name BattleBraveryCombat
extends RefCounted

## Bravery changes from attacks, misses, dodges, and multi-hit shots.

const ENEMY_HIT_MIN := 1
const ENEMY_HIT_MAX := 3
const ENEMY_MISS_MIN := 1
const ENEMY_MISS_MAX := 3
const FRIENDLY_HIT_MIN := 1
const FRIENDLY_HIT_MAX := 3
const FRIENDLY_MISS_MIN := 2
const FRIENDLY_MISS_MAX := 4
const ENEMY_DODGE_MIN := 3
const ENEMY_DODGE_MAX := 5
const MULTI_HIT_GAIN_MIN := 1
const MULTI_HIT_GAIN_MAX := 2
const MULTI_HIT_PERFECT := 2
const MULTI_HIT_LOSS_MIN := 1
const MULTI_HIT_LOSS_MAX := 2
const PLAYER_DODGE_MIN := 2
const PLAYER_DODGE_MAX := 3


static func after_hit(
	attacker: BattleActor,
	target: BattleActor,
	result: Dictionary,
	battle_ui: BattleUI = null,
	forced_roll: int = -1,
	move: BattleMoveData = null,
	modifiers: Dictionary = {}
) -> int:
	if attacker == null or result.is_empty():
		return 0
	if BattleBravery.is_friendly(attacker):
		return _friendly_attack(attacker, result, battle_ui, forced_roll, move, modifiers)
	if BattleBravery.is_friendly(target):
		return _enemy_attack(target, result, battle_ui, forced_roll)
	return 0


static func friendly_timeout_miss(attacker: BattleActor, battle_ui: BattleUI = null, forced_roll: int = -1) -> int:
	if not BattleBravery.is_friendly(attacker):
		return 0
	var loss: int = forced_roll if forced_roll >= 0 else randi_range(FRIENDLY_MISS_MIN, FRIENDLY_MISS_MAX)
	return BattleBravery.lose(attacker, loss, battle_ui)


static func friendly_dodge(target: BattleActor, battle_ui: BattleUI = null, forced_roll: int = -1) -> int:
	if not BattleBravery.is_friendly(target):
		return 0
	var gain: int = forced_roll if forced_roll >= 0 else randi_range(PLAYER_DODGE_MIN, PLAYER_DODGE_MAX)
	return BattleBravery.gain(target, gain, battle_ui)


static func is_multi_hit(move: BattleMoveData) -> bool:
	return move != null and (move.hit_count > 1 or move.uses_multi_shot_rings())


static func _friendly_attack(
	attacker: BattleActor,
	result: Dictionary,
	battle_ui: BattleUI,
	forced_roll: int,
	move: BattleMoveData,
	modifiers: Dictionary
) -> int:
	var multi_hit: bool = is_multi_hit(move)
	if result.get("dodged", false) or result.get("missed", false):
		var loss_min: int = MULTI_HIT_LOSS_MIN if multi_hit else (ENEMY_DODGE_MIN if result.get("dodged", false) else FRIENDLY_MISS_MIN)
		var loss_max: int = MULTI_HIT_LOSS_MAX if multi_hit else (ENEMY_DODGE_MAX if result.get("dodged", false) else FRIENDLY_MISS_MAX)
		var loss: int = forced_roll if forced_roll >= 0 else randi_range(loss_min, loss_max)
		return -BattleBravery.lose(attacker, loss, battle_ui)
	var gain: int
	if multi_hit and str(modifiers.get("grade", "")) == "perfect":
		gain = MULTI_HIT_PERFECT
	elif multi_hit:
		gain = forced_roll if forced_roll >= 0 else randi_range(MULTI_HIT_GAIN_MIN, MULTI_HIT_GAIN_MAX)
	else:
		gain = forced_roll if forced_roll >= 0 else randi_range(FRIENDLY_HIT_MIN, FRIENDLY_HIT_MAX)
	return BattleBravery.gain(attacker, gain, battle_ui)


static func _enemy_attack(target: BattleActor, result: Dictionary, battle_ui: BattleUI, forced_roll: int) -> int:
	if result.get("dodged", false):
		return 0
	if result.get("missed", false):
		var gain: int = forced_roll if forced_roll >= 0 else randi_range(ENEMY_MISS_MIN, ENEMY_MISS_MAX)
		return BattleBravery.gain(target, gain, battle_ui)
	var loss: int = forced_roll if forced_roll >= 0 else randi_range(ENEMY_HIT_MIN, ENEMY_HIT_MAX)
	return -BattleBravery.lose(target, loss, battle_ui)
