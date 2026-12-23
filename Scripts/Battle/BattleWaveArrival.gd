extends Node
class_name BattleWaveArrival

## Walks or slides actors onto combat markers during the between-wave transition.

const ARRIVAL_SPEED := 48.0
const ARRIVE_DISTANCE := 0.75

var _arriving: bool = false
var _speed: float = ARRIVAL_SPEED
var _keep_walk_on_arrive: bool = false
var _actors: Array[Node2D] = []
var _targets: Array[Vector2] = []


func start_arrival(actors: Array[Node2D], targets: Array[Vector2], speed: float = ARRIVAL_SPEED, keep_walk_on_arrive: bool = false) -> void:
	_actors.clear()
	_targets.clear()
	_speed = speed
	_keep_walk_on_arrive = keep_walk_on_arrive
	_arriving = true
	var count: int = mini(actors.size(), targets.size())
	for i in range(count):
		var actor: Node2D = actors[i]
		if actor == null or not is_instance_valid(actor):
			continue
		_actors.append(actor)
		_targets.append(targets[i])
		_ensure_walk(actor)


func is_arriving() -> bool:
	return _arriving


func stop_arrival() -> void:
	_arriving = false
	for actor in _actors:
		if actor is BattleActor and is_instance_valid(actor):
			if _keep_walk_on_arrive:
				_ensure_walk(actor)
			else:
				(actor as BattleActor).play_idle()
	_actors.clear()
	_targets.clear()


func _ensure_walk(actor: Node2D) -> void:
	if actor is BattleActor and not (actor as BattleActor).is_walking():
		(actor as BattleActor).play_walk()


func _process(delta: float) -> void:
	if not _arriving:
		return
	var remaining: int = 0
	for i in range(_actors.size()):
		var actor: Node2D = _actors[i]
		if actor == null or not is_instance_valid(actor):
			continue
		var target: Vector2 = _targets[i]
		var offset: Vector2 = target - actor.global_position
		var distance: float = offset.length()
		if distance <= ARRIVE_DISTANCE:
			actor.global_position = target
			if _keep_walk_on_arrive:
				_ensure_walk(actor)
			continue
		remaining += 1
		var step: float = minf(_speed * delta, distance)
		actor.global_position += offset.normalized() * step
	if remaining == 0:
		stop_arrival()
