extends Node
class_name HomeScreenClickSound

## Plays the home-screen click on interactable buttons and objects.
## Empty-screen clicks stay silent. A new click restarts the sound.

const CLICK_PATH := "res://Assets/Audio/Click1.wav"
const VOLUME_LINEAR := 0.65

var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "ClickPlayer"
	_player.stream = load(CLICK_PATH) as AudioStream
	_player.volume_db = linear_to_db(VOLUME_LINEAR)
	GameAudioSettings.assign_sfx(_player)
	add_child(_player)
	_connect_interactables(get_parent())


func play_click() -> void:
	if _player == null or _player.stream == null:
		return
	if _player.playing:
		_player.stop()
	_player.play()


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


func _connect_interactables(node: Node) -> void:
	if node == null:
		return
	if node is SettingsMenu:
		return
	if node is BaseButton:
		var button := node as BaseButton
		if not button.pressed.is_connected(play_click):
			button.pressed.connect(play_click)
	for child in node.get_children():
		_connect_interactables(child)
