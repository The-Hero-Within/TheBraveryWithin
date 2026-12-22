extends Node
class_name BattleCameraRig

## Shared battle camera tween, home capture, turn-focus, and Attack-reset.
## Battle home comes from `BattleCameraMarkers/BattleCameraDefault`.
## Holding WASD pans through `ease_to_player_pan`, which owns the camera so
## turn-focus and Attack-reset cannot yank the held pan away. Releasing the
## last pan key calls `return_from_player_pan` and eases back to Default.

const DEFAULT_MARKER_PATH := "BattleCameraMarkers/BattleCameraDefault"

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
		camera_home = _default_home_position()


func capture_home() -> void:
	if _camera == null:
		return
	camera_home = _default_home_position()
	_camera.position = BattleArenaBounds.clamp_camera_position(
		camera_home,
		BattleArenaBounds.rect_from_scene(get_parent())
	)
	camera_home = _camera.position
	player_owns_camera = false


func _default_home_position() -> Vector2:
	var root: Node = get_parent()
	if root != null:
		var marker: Node2D = root.get_node_or_null(DEFAULT_MARKER_PATH) as Node2D
		if marker != null:
			return marker.global_position
	if _camera != null:
		return _camera.position
	return camera_home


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


func return_from_player_pan() -> void:
	player_owns_camera = false
	ease_to(camera_home)


func freeze_in_place() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null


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
