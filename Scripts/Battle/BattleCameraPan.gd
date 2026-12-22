extends Node
class_name BattleCameraPan

## Hold WASD to ease the battle camera to that key's saved marker.
## Hold a diagonal pair (WA, WD, AS, SD) to ease to the matching corner.
## Release returns to `BattleCameraDefault`, unless another pan key is still held.
## Edit `BattleCameraMarkers` in `game.tscn` to retune.

const MARKER_ROOT_NAME := "BattleCameraMarkers"
const DEFAULT_MARKER_NAME := "BattleCameraDefault"
const MARKER_BY_ACTION := {
	&"move_up": "BattleCameraW",
	&"move_left": "BattleCameraA",
	&"move_down": "BattleCameraS",
	&"move_right": "BattleCameraD",
}
const DIAGONAL_PAIRS := {
	"WA": [&"move_up", &"move_left"],
	"WD": [&"move_up", &"move_right"],
	"AS": [&"move_left", &"move_down"],
	"SD": [&"move_down", &"move_right"],
}

@export var camera_rig_path: NodePath = NodePath("../BattleCameraRig")

var battle_active: bool = false
var dodge_blocking: bool = false

var _camera_rig: BattleCameraRig
var _held_order: Array[StringName] = []
var _pan_active: bool = false
var _applied_target: String = ""
var _suppress_held_until_release: bool = false


func _ready() -> void:
	_camera_rig = get_node_or_null(camera_rig_path) as BattleCameraRig


func set_battle_active(active: bool) -> void:
	battle_active = active
	if not active:
		_held_order.clear()
		_pan_active = false
		_applied_target = ""
		_suppress_held_until_release = false


func set_dodge_blocking(blocking: bool) -> void:
	dodge_blocking = blocking
	if blocking:
		if _camera_rig != null:
			_camera_rig.freeze_in_place()
		_applied_target = ""
		return
	if battle_active:
		_suppress_held_until_release = _any_pan_key_held()
		if _suppress_held_until_release:
			_held_order.clear()
			return
		_apply_held_target()


func _process(_delta: float) -> void:
	if not battle_active or _camera_rig == null:
		return
	_update_held_order()
	if dodge_blocking:
		if _camera_rig != null:
			_camera_rig.freeze_in_place()
		return
	if _suppress_held_until_release:
		if _any_pan_key_held():
			return
		_suppress_held_until_release = false
		_held_order.clear()
	_apply_held_target()


func _any_pan_key_held() -> bool:
	for action in MARKER_BY_ACTION.keys():
		if Input.is_action_pressed(action):
			return true
	return false


func _update_held_order() -> void:
	for action in MARKER_BY_ACTION.keys():
		var pressed: bool = Input.is_action_pressed(action)
		var held_index: int = _held_order.find(action)
		if pressed and held_index < 0:
			_held_order.append(action)
		elif not pressed and held_index >= 0:
			_held_order.remove_at(held_index)


func _apply_held_target() -> void:
	if _camera_rig == null:
		return
	if _held_order.is_empty():
		if _pan_active:
			_camera_rig.return_from_player_pan()
			_pan_active = false
			_applied_target = ""
		return
	var target: Dictionary = _held_target()
	if target.is_empty():
		return
	var target_id: String = String(target["id"])
	if _pan_active and target_id == _applied_target:
		return
	_camera_rig.ease_to_player_pan(target["position"])
	_pan_active = true
	_applied_target = target_id


func _held_target() -> Dictionary:
	var diagonal_id: String = _held_diagonal_id()
	if not diagonal_id.is_empty():
		var corner: Variant = _corner_position(diagonal_id)
		if corner != null:
			return {"id": diagonal_id, "position": corner}
	var action: StringName = _held_order[_held_order.size() - 1]
	var marker: Node2D = _marker(String(MARKER_BY_ACTION[action]))
	if marker == null:
		push_warning("BattleCameraPan: missing marker " + String(MARKER_BY_ACTION[action]))
		return {}
	return {"id": String(action), "position": marker.global_position}


func _held_diagonal_id() -> String:
	if _held_order.size() < 2:
		return ""
	var newest: StringName = _held_order[_held_order.size() - 1]
	var previous: StringName = _held_order[_held_order.size() - 2]
	for diagonal_id in DIAGONAL_PAIRS.keys():
		var pair: Array = DIAGONAL_PAIRS[diagonal_id]
		if pair.has(newest) and pair.has(previous):
			return String(diagonal_id)
	return ""


func _corner_position(diagonal_id: String) -> Variant:
	var pair: Array = DIAGONAL_PAIRS[diagonal_id]
	var vertical_action: StringName = pair[0] if pair[0] == &"move_up" or pair[0] == &"move_down" else pair[1]
	var horizontal_action: StringName = pair[1] if vertical_action == pair[0] else pair[0]
	var vertical: Node2D = _marker(String(MARKER_BY_ACTION[vertical_action]))
	var horizontal: Node2D = _marker(String(MARKER_BY_ACTION[horizontal_action]))
	if vertical == null or horizontal == null:
		push_warning("BattleCameraPan: missing markers for " + diagonal_id)
		return null
	return Vector2(horizontal.global_position.x, vertical.global_position.y)


func _marker(marker_name: String) -> Node2D:
	var root: Node = get_parent()
	if root == null:
		return null
	var marker_root: Node = root.get_node_or_null(MARKER_ROOT_NAME)
	if marker_root == null:
		return null
	return marker_root.get_node_or_null(marker_name) as Node2D
