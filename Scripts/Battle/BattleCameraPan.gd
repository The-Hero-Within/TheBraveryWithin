extends Node
class_name BattleCameraPan

## Hold WASD to ease the battle camera to that key's saved marker.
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

@export var camera_rig_path: NodePath = NodePath("../BattleCameraRig")

var battle_active: bool = false
var dodge_blocking: bool = false

var _camera_rig: BattleCameraRig
var _held_order: Array[StringName] = []
var _pan_active: bool = false
var _applied_action: StringName = &""


func _ready() -> void:
	_camera_rig = get_node_or_null(camera_rig_path) as BattleCameraRig


func set_battle_active(active: bool) -> void:
	battle_active = active
	if not active:
		_held_order.clear()
		_pan_active = false
		_applied_action = &""


func set_dodge_blocking(blocking: bool) -> void:
	dodge_blocking = blocking
	if not blocking and battle_active:
		_apply_held_target()


func _process(_delta: float) -> void:
	if not battle_active or _camera_rig == null:
		return
	_update_held_order()
	if dodge_blocking:
		return
	_apply_held_target()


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
			_applied_action = &""
		return
	var action: StringName = _held_order[_held_order.size() - 1]
	if _pan_active and action == _applied_action:
		return
	_pan_to_marker(String(MARKER_BY_ACTION[action]))
	_pan_active = true
	_applied_action = action


func _pan_to_marker(marker_name: String) -> void:
	var marker: Node2D = _marker(marker_name)
	if marker == null:
		push_warning("BattleCameraPan: missing marker " + marker_name)
		return
	_camera_rig.ease_to_player_pan(marker.global_position)


func _marker(marker_name: String) -> Node2D:
	var root: Node = get_parent()
	if root == null:
		return null
	var marker_root: Node = root.get_node_or_null(MARKER_ROOT_NAME)
	if marker_root == null:
		return null
	return marker_root.get_node_or_null(marker_name) as Node2D
