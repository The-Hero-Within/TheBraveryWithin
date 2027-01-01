extends CutsceneStep
class_name CutsceneWaitStep

@export var seconds: float = 1.0

var _left: float = 0.0


func begin(_stage: CutsceneStage) -> void:
	_left = seconds


func tick(delta: float) -> bool:
	_left -= delta
	return _left <= 0.0
