extends Node
class_name BattleCameraRig

## Shared battle camera tween, home capture, turn-focus, and Attack-reset.
## WASD pans go through `ease_to_player_pan`, which then owns the camera so
## turn-focus and Attack-reset cannot yank the chosen pan away.

@export var camera_path: NodePath = NodePath("../Camera2D")
@export var battle_camera_zoom: Vector2 = UILayoutConstants.BATTLE_CAMERA_ZOOM
@export_range(0.0, 0.35, 0.01) var turn_blend: float = UILayoutConstants.BATTLE_CAMERA_TURN_BLEND
@export var ease_seconds: float = UILayoutConstants.BATTLE_CAMERA_EASE_SECONDS

var camera_home: Vector2 = Vector2.ZERO
var player_owns_camera: bool = false

var _camera: Camera2D
var _tween: Tween = null


func _ready() -> void:
	_camera = get_node_or_null(camera_path) as Camera2D
	if _camera != null:
		camera_home = _camera.position


func capture_home() -> void:
	if _camera == null:
		return
	camera_home = _camera.position
	player_owns_camera = false


func apply_battle_zoom() -> void:
	if _camera == null:
		return
	_camera.zoom = battle_camera_zoom


func ease_home() -> void:
	if player_owns_camera:
		return
	ease_to(camera_home)


func ease_toward_actor(actor: BattleActor) -> void:
	if player_owns_camera:
		return
	ease_to(_focus_for_actor(actor))


func ease_to_player_pan(target: Vector2) -> void:
	player_owns_camera = true
	ease_to(target)


func ease_to(target: Vector2) -> void:
	if _camera == null:
		return
	var clamped: Vector2 = BattleArenaBounds.clamp_camera_position(
		target,
		BattleArenaBounds.rect_from_scene(get_parent())
	)
	if _tween != null:
		_tween.kill()
		_tween = null
	if _camera.position.distance_to(clamped) < 0.5:
		_camera.position = clamped
		return
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_camera, "position", clamped, ease_seconds)


func _focus_for_actor(actor: BattleActor) -> Vector2:
	if actor == null or not actor is Node2D:
		return camera_home
	var actor_pos: Vector2 = (actor as Node2D).position
	return camera_home.lerp(actor_pos, turn_blend)
