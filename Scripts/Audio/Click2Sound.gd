extends Node
class_name Click2Sound

## Plays Click2 on battle and settings-menu buttons.
## Settings pauses the game, so this keeps running during a pause.
## Empty-screen clicks stay silent. A new click restarts the sound.

const CLICK_PATH := "res://Assets/Audio/Click2.wav"
const VOLUME_LINEAR := 0.65

@export var button_root_path: NodePath

var _player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "ClickPlayer"
	_player.stream = load(CLICK_PATH) as AudioStream
	_player.volume_db = linear_to_db(VOLUME_LINEAR)
	GameAudioSettings.assign_sfx(_player)
	add_child(_player)
	GameClickSounds.register(_player)
	_connect_interactables(_button_root())
	# Menus build their buttons when they open, at any depth under the root.
	get_tree().node_added.connect(_on_node_added)


func play_click() -> void:
	GameClickSounds.play_exclusive(_player)


func is_playing() -> bool:
	return _player != null and _player.playing


func playback_position() -> float:
	if _player == null:
		return 0.0
	return _player.get_playback_position()


func volume_linear() -> float:
	if _player == null:
		return 0.0
	return db_to_linear(_player.volume_db)


func stream_path() -> String:
	if _player == null or _player.stream == null:
		return ""
	return CLICK_PATH


func _button_root() -> Node:
	if button_root_path != NodePath():
		return get_node_or_null(button_root_path)
	return get_parent()


func _on_node_added(node: Node) -> void:
	var root_node: Node = _button_root()
	if node is BaseButton and root_node != null and root_node.is_ancestor_of(node):
		_connect_interactables(node)


func _connect_interactables(node: Node) -> void:
	if node == null:
		return
	if node is BaseButton:
		var button := node as BaseButton
		if not button.pressed.is_connected(play_click):
			button.pressed.connect(play_click)
	for child in node.get_children():
		_connect_interactables(child)
