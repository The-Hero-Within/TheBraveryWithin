extends CutsceneStep
class_name CutsceneCameraStep

## Pans the current camera to a point. In a battle it stays inside the arena.

## A node to center on, such as a Marker2D or an actor. When empty, `point` is used.
@export var target: NodePath
@export var point: Vector2
## 0 cuts there at once.
@export var seconds: float = 1.0

var _camera: Camera2D
var _from: Vector2
var _goal: Vector2
var _elapsed: float = 0.0


func begin(stage: CutsceneStage) -> void:
	_camera = stage.take_camera()
	if _camera == null:
		push_warning("Cutscene: no camera to pan")
		return
	_from = _camera.global_position
	_goal = stage.clamp_camera(stage.point(target, point))


func tick(delta: float) -> bool:
	if _camera == null or not is_instance_valid(_camera):
		return true
	_elapsed += delta
	if _elapsed >= seconds:
		finish()
		return true
	_camera.global_position = _from.lerp(_goal, 0.5 - 0.5 * cos(PI * _elapsed / seconds))
	return false


func finish() -> void:
	if _camera != null and is_instance_valid(_camera):
		_camera.global_position = _goal
