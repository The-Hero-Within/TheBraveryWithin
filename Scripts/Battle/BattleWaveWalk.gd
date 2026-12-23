extends Node
class_name BattleWaveWalk

## Between waves, living characters walk to the right. Dead characters stay put.

const WALK_SPEED := 42.0

var _walking: bool = false
var _actors: Array[BattleActor] = []


func start_walk(battle: BattleController) -> void:
	_actors.clear()
	_walking = true
	if battle == null:
		return
	for actor in _living_characters(battle):
		actor.play_walk()
		_actors.append(actor)


func stop_walk() -> void:
	_walking = false
	for actor in _actors:
		if actor != null and is_instance_valid(actor) and not actor.is_defeated():
			actor.play_idle()
	_actors.clear()


func is_walking() -> bool:
	return _walking


func walking_actors() -> Array[BattleActor]:
	return _actors.duplicate()


func _process(delta: float) -> void:
	if not _walking:
		return
	for actor in _actors:
		if actor == null or not is_instance_valid(actor) or actor.is_defeated() or not actor.visible:
			continue
		actor.global_position.x += WALK_SPEED * delta


func _living_characters(battle: BattleController) -> Array[BattleActor]:
	var living: Array[BattleActor] = []
	for actor in battle.player_actors + battle.enemy_actors:
		if actor == null or not is_instance_valid(actor):
			continue
		if actor.is_defeated() or actor.is_queued_for_deletion() or not actor.visible:
			continue
		living.append(actor)
	return living
