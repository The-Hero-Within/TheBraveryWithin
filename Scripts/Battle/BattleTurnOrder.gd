extends RefCounted
class_name BattleTurnOrder

## Speed order with extra turns from the slowest living unit on screen.
## Accuracy is used in ties only when both units have a set accuracy value.

const ENEMY_ROLE_ORDER: PackedStringArray = [
	"Support",
	"Magic",
	"CC",
	"Burst",
	"Brute",
	"Tank",
]
const PLAYER_SUPPORT_TYPE := "Support"


static func build_cycle(actors: Array[BattleActor], random_ranks: Dictionary) -> Array[BattleActor]:
	var living: Array[BattleActor] = _living_actors(actors)
	var cycle: Array[BattleActor] = []
	if living.is_empty():
		return cycle
	_assign_random_ranks(living, random_ranks)
	living.sort_custom(func(a: BattleActor, b: BattleActor) -> bool:
		return acts_before(a, b, random_ranks)
	)
	var slowest: int = _slowest_speed(living)
	var max_turns: int = 1
	var turns_by_actor: Dictionary = {}
	for actor in living:
		var turns: int = extra_turns(actor, slowest)
		turns_by_actor[actor] = turns
		max_turns = max(max_turns, turns)
	for pass_index in range(max_turns):
		for actor in living:
			if int(turns_by_actor[actor]) > pass_index:
				cycle.append(actor)
	return cycle


static func extra_turns(actor: BattleActor, slowest_speed: int) -> int:
	var speed: int = unit_speed(actor)
	var baseline: int = max(slowest_speed, 1)
	return max(1, int(speed / baseline))


static func forecast(cycle: Array[BattleActor], start_index: int, count: int) -> Array[BattleActor]:
	var upcoming: Array[BattleActor] = []
	if cycle.is_empty() or count <= 0:
		return upcoming
	var index: int = start_index
	var guard: int = 0
	var limit: int = cycle.size() * max(count, 1) + cycle.size()
	while upcoming.size() < count and guard < limit:
		var actor: BattleActor = cycle[index % cycle.size()]
		if _is_living(actor):
			upcoming.append(actor)
		index += 1
		guard += 1
	return upcoming


static func acts_before(a: BattleActor, b: BattleActor, random_ranks: Dictionary) -> bool:
	var speed_a: int = unit_speed(a)
	var speed_b: int = unit_speed(b)
	if speed_a != speed_b:
		return speed_a > speed_b
	var a_player: bool = _is_player(a)
	var b_player: bool = _is_player(b)
	if a_player != b_player:
		return a_player
	if a_player:
		var a_support: bool = _player_type(a) == PLAYER_SUPPORT_TYPE
		var b_support: bool = _player_type(b) == PLAYER_SUPPORT_TYPE
		if a_support != b_support:
			return a_support
	else:
		var role_a: int = _enemy_role_rank(a)
		var role_b: int = _enemy_role_rank(b)
		if role_a != role_b:
			return role_a < role_b
	var attack_a: int = unit_attack(a)
	var attack_b: int = unit_attack(b)
	if attack_a != attack_b:
		return attack_a > attack_b
	if a.current_hp != b.current_hp:
		return a.current_hp < b.current_hp
	var accuracy_a: float = unit_accuracy(a)
	var accuracy_b: float = unit_accuracy(b)
	if accuracy_a >= 0.0 and accuracy_b >= 0.0 and not is_equal_approx(accuracy_a, accuracy_b):
		return accuracy_a > accuracy_b
	return int(random_ranks.get(a, 0)) < int(random_ranks.get(b, 0))


static func unit_speed(actor: BattleActor) -> int:
	if actor == null or actor.unit_data == null:
		return 1
	return max(actor.unit_data.speed, 1)


static func unit_attack(actor: BattleActor) -> int:
	if actor == null or actor.unit_data == null:
		return 0
	return actor.unit_data.base_damage


static func unit_accuracy(actor: BattleActor) -> float:
	if actor == null or actor.unit_data == null:
		return BattleUnitData.UNSET_STAT
	return actor.unit_data.accuracy


static func _living_actors(actors: Array[BattleActor]) -> Array[BattleActor]:
	var living: Array[BattleActor] = []
	for actor in actors:
		if _is_living(actor):
			living.append(actor)
	return living


static func _is_living(actor: BattleActor) -> bool:
	return actor != null and not actor.is_queued_for_deletion() and not actor.is_defeated() and actor.unit_data != null


static func _slowest_speed(actors: Array[BattleActor]) -> int:
	var slowest: int = unit_speed(actors[0])
	for actor in actors:
		slowest = min(slowest, unit_speed(actor))
	return slowest


static func _assign_random_ranks(actors: Array[BattleActor], random_ranks: Dictionary) -> void:
	random_ranks.clear()
	var ranks: Array[int] = []
	for i in range(actors.size()):
		ranks.append(i)
	ranks.shuffle()
	for i in range(actors.size()):
		random_ranks[actors[i]] = ranks[i]


static func _is_player(actor: BattleActor) -> bool:
	return actor != null and actor.is_in_group("battle_players")


static func _player_type(actor: BattleActor) -> String:
	if actor == null or actor.unit_data == null:
		return ""
	return actor.unit_data.unit_type


static func _enemy_role_rank(actor: BattleActor) -> int:
	if actor == null or actor.unit_data == null:
		return ENEMY_ROLE_ORDER.size()
	var role: String = actor.unit_data.hidden_role
	var index: int = ENEMY_ROLE_ORDER.find(role)
	if index < 0:
		return ENEMY_ROLE_ORDER.size()
	return index
