class_name BattleBraveryCombat
extends RefCounted

## Bravery changes from attacks, misses, and enemy dodges.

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


static func after_hit(
	attacker: BattleActor,
	target: BattleActor,
	result: Dictionary,
	battle_ui: BattleUI = null,
	forced_roll: int = -1
) -> int:
	if attacker == null or result.is_empty():
		return 0
	if BattleBravery.is_friendly(attacker):
		return _friendly_attack(attacker, result, battle_ui, forced_roll)
	if BattleBravery.is_friendly(target):
		return _enemy_attack(target, result, battle_ui, forced_roll)
	return 0


static func friendly_timeout_miss(attacker: BattleActor, battle_ui: BattleUI = null, forced_roll: int = -1) -> int:
	if not BattleBravery.is_friendly(attacker):
		return 0
	var loss: int = forced_roll if forced_roll >= 0 else randi_range(FRIENDLY_MISS_MIN, FRIENDLY_MISS_MAX)
	return BattleBravery.lose(attacker, loss, battle_ui)


static func _friendly_attack(attacker: BattleActor, result: Dictionary, battle_ui: BattleUI, forced_roll: int) -> int:
	if result.get("dodged", false):
		var dodge_loss: int = forced_roll if forced_roll >= 0 else randi_range(ENEMY_DODGE_MIN, ENEMY_DODGE_MAX)
		return -BattleBravery.lose(attacker, dodge_loss, battle_ui)
	if result.get("missed", false):
		var miss_loss: int = forced_roll if forced_roll >= 0 else randi_range(FRIENDLY_MISS_MIN, FRIENDLY_MISS_MAX)
		return -BattleBravery.lose(attacker, miss_loss, battle_ui)
	var gain: int = forced_roll if forced_roll >= 0 else randi_range(FRIENDLY_HIT_MIN, FRIENDLY_HIT_MAX)
	return BattleBravery.gain(attacker, gain, battle_ui)


static func _enemy_attack(target: BattleActor, result: Dictionary, battle_ui: BattleUI, forced_roll: int) -> int:
	if result.get("dodged", false):
		return 0
	if result.get("missed", false):
		var gain: int = forced_roll if forced_roll >= 0 else randi_range(ENEMY_MISS_MIN, ENEMY_MISS_MAX)
		return BattleBravery.gain(target, gain, battle_ui)
	var loss: int = forced_roll if forced_roll >= 0 else randi_range(ENEMY_HIT_MIN, ENEMY_HIT_MAX)
	return -BattleBravery.lose(target, loss, battle_ui)
