extends Node
class_name BattleCameraPan

## WASD pans the battle camera to four named markers, clamped to the arena.
## Battle starts on `BattleCameraDefault`. Edit `BattleCameraMarkers` in `game.tscn` to retune.

const MARKER_ROOT_NAME := "BattleCameraMarkers"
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


func _ready() -> void:
	_camera_rig = get_node_or_null(camera_rig_path) as BattleCameraRig


func set_battle_active(active: bool) -> void:
	battle_active = active


func set_dodge_blocking(blocking: bool) -> void:
	dodge_blocking = blocking


func _unhandled_input(event: InputEvent) -> void:
	if not battle_active or dodge_blocking:
		return
	if _camera_rig == null:
		return
	for action in MARKER_BY_ACTION.keys():
		if event.is_action_pressed(action):
			_pan_to_marker(String(MARKER_BY_ACTION[action]))
			get_viewport().set_input_as_handled()
			return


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
