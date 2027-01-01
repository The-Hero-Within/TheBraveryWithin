extends CutsceneStep
class_name CutsceneAnimationStep

## Plays one of the actor's sprite animations.

@export var actor: NodePath
@export var animation: StringName
## How long to play it. 0 plays it through once.
@export var seconds: float = 0.0
## Stay on the last frame instead of going back to standing.
@export var hold_last_frame: bool = false

var _actor: CutsceneActor
var _left: float = 0.0


func begin(stage: CutsceneStage) -> void:
	_actor = stage.actor(actor)
	if _actor == null:
		return
	if not _actor.has_animation(animation):
		push_warning("Cutscene: %s has no animation named %s" % [actor, animation])
		_actor = null
		return
	_left = seconds if seconds > 0.0 else _actor.animation_length(animation)
	_actor.play(animation)


func tick(delta: float) -> bool:
	if _actor == null or not _actor.is_valid():
		return true
	_left -= delta
	if _left > 0.0:
		return false
	finish()
	return true


func finish() -> void:
	if _actor == null or not _actor.is_valid():
		return
	if hold_last_frame:
		_actor.freeze_on_last_frame(animation)
	else:
		_actor.stand()
