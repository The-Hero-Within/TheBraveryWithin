extends CutsceneStep
class_name CutsceneFadeStep

enum Direction { FROM_BLACK, TO_BLACK }

@export var direction: Direction = Direction.FROM_BLACK
@export var seconds: float = 0.45

var _fade: CutsceneFade
var _from: float
var _elapsed: float = 0.0


func begin(stage: CutsceneStage) -> void:
	_fade = stage.fade
	_from = 1.0 if direction == Direction.FROM_BLACK else _fade.darkness()
	_fade.set_darkness(_from)


func tick(delta: float) -> bool:
	_elapsed += delta
	if _elapsed >= seconds:
		finish()
		return true
	_fade.set_darkness(lerpf(_from, _goal(), _elapsed / seconds))
	return false


func finish() -> void:
	_fade.set_darkness(_goal())


func _goal() -> float:
	return 0.0 if direction == Direction.FROM_BLACK else 1.0
