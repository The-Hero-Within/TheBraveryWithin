extends CutsceneStep
class_name CutsceneMoveStep

## Walks an actor in a straight line to a point. Collisions are ignored.

@export var actor: NodePath
## A node to walk to, such as a Marker2D. When empty, `point` is used.
@export var target: NodePath
@export var point: Vector2
## Pixels per second. 0 places the actor there at once.
@export var speed: float = 55.0
## Played on the way instead of the walk, such as a run.
@export var animation: StringName

var _actor: CutsceneActor
var _goal: Vector2


func begin(stage: CutsceneStage) -> void:
	_actor = stage.actor(actor)
	_goal = stage.point(target, point)
	if _actor != null and speed > 0.0 and not _actor.position().is_equal_approx(_goal):
		_actor.face_along(_goal - _actor.position())
		_actor.walk()
		if animation != &"":
			_actor.play(animation)


func tick(delta: float) -> bool:
	if _actor == null or not _actor.is_valid():
		return true
	if speed > 0.0:
		_actor.set_position(_actor.position().move_toward(_goal, speed * delta))
		if not _actor.position().is_equal_approx(_goal):
			return false
	finish()
	return true


func finish() -> void:
	if _actor == null or not _actor.is_valid():
		return
	_actor.face_along(_goal - _actor.position())
	_actor.set_position(_goal)
	_actor.stand()
