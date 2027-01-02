extends Node
class_name BattleBackgroundMusic

## Loops Battle1.wav while combat is happening.
## Stops on game over, battle win, or leaving the battle scene.
## Keeps playing while Settings pauses the game, so volume changes can be heard.

const MUSIC_PATH := "res://Assets/Audio/Battle1.wav"

## The battle music is for Arcade mode. Story fights turn this off.
@export var enabled: bool = true

var _player: AudioStreamPlayer
var _battle: BattleController
var _combat_started: bool = false
var _combat_ended: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "BattleMusicPlayer"
	_player.stream = _load_looping_stream()
	_player.finished.connect(_on_music_finished)
	GameAudioSettings.assign_music(_player)
	add_child(_player)

	_battle = get_parent() as BattleController
	if _battle == null:
		push_warning("BattleBackgroundMusic must be a child of BattleController.")
		return
	if not _battle.battle_lost.is_connected(stop_music):
		_battle.battle_lost.connect(stop_music)
	if not _battle.battle_won.is_connected(stop_music):
		_battle.battle_won.connect(stop_music)


func _process(_delta: float) -> void:
	if _combat_ended or _battle == null:
		return
	if _battle.battle_active:
		start_music()


func start_music() -> void:
	if not enabled or _combat_ended or _player == null or _player.stream == null:
		return
	_combat_started = true
	if not _player.playing:
		_player.play()


func stop_music() -> void:
	_combat_ended = true
	if _player != null and _player.playing:
		_player.stop()


func is_playing() -> bool:
	return _player != null and _player.playing


func playback_position() -> float:
	if _player == null:
		return 0.0
	return _player.get_playback_position()


func stream_length() -> float:
	if _player == null or _player.stream == null:
		return 0.0
	return _player.stream.get_length()


func is_looping() -> bool:
	if _player == null or not (_player.stream is AudioStreamWAV):
		return false
	return (_player.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD


func seek(seconds: float) -> void:
	if _player != null and _player.playing:
		_player.seek(seconds)


func _exit_tree() -> void:
	stop_music()


func _on_music_finished() -> void:
	if _combat_ended or not _combat_started:
		return
	if _player != null and _player.stream != null:
		_player.play()


func _load_looping_stream() -> AudioStream:
	var loaded: AudioStream = load(MUSIC_PATH) as AudioStream
	if loaded == null:
		return null
	var stream: AudioStream = loaded.duplicate() as AudioStream
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
	return stream
