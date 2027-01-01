extends CutsceneStep
class_name CutsceneSoundStep

## Plays a sound at the Sound Effects volume.

@export var sound: AudioStream
@export var volume_db: float = 0.0
## Wait for the sound to end before the next step.
@export var wait_until_done: bool = false

var _player: AudioStreamPlayer
var _left: float = 0.0


func begin(stage: CutsceneStage) -> void:
	if sound == null:
		push_warning("Cutscene: a sound step has no sound")
		return
	_player = stage.play_sound(sound, volume_db)
	_left = sound.get_length() if wait_until_done else 0.0


func tick(delta: float) -> bool:
	_left -= delta
	return _left <= 0.0


func finish() -> void:
	if wait_until_done and _player != null and is_instance_valid(_player):
		_player.stop()
		_player.queue_free()


func skip(_stage: CutsceneStage) -> void:
	pass
