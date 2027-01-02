extends Node
class_name BattleCombatSounds

## Combat sound effects for Sheriff, Deputy, and Snake.
## Deputy uses the Sheriff files as placeholders.
## Follows the Sound Effects slider and Mute. Click sounds and battle music stay separate.

const SHERIFF_DAMAGE_PATHS: PackedStringArray = [
	"res://Assets/Audio/Sheriff-Damage1.wav",
	"res://Assets/Audio/Sheriff-damage2.mp3",
]
const SHERIFF_INTERACT_PATHS: PackedStringArray = [
	"res://Assets/Audio/Sheriff-Interact1.wav",
	"res://Assets/Audio/Sheriff-Interact2.wav",
]
const SHERIFF_SHOOT_PATH := "res://Assets/Audio/Sheriff-Shooting.wav"
const SNAKE_DAMAGE_PATH := "res://Assets/Audio/Snake-Damage.wav"
const SNAKE_INTERACT_PATH := "res://Assets/Audio/Snake-Interact.wav"
const PLAYER_COUNT := 4
const COMBAT_VOLUME_LINEAR := 1.0
const SNAKE_VOLUME_LINEAR := 0.9
## 30% under the other Sheriff sounds: the gunshot is a loud recording.
const SHOOT_VOLUME_LINEAR := 0.63
const SHOOT_DELAY_SECONDS := 0.6

var _battle: BattleController
var _players: Array[AudioStreamPlayer] = []
var _interact_player: AudioStreamPlayer
var _streams: Dictionary = {}
var _next_player: int = 0
var _last_played_path: String = ""
var _played_paths: PackedStringArray = []


func _ready() -> void:
	_battle = get_parent() as BattleController
	_load_streams()
	_interact_player = AudioStreamPlayer.new()
	_interact_player.name = "InteractSoundPlayer"
	_interact_player.volume_db = linear_to_db(COMBAT_VOLUME_LINEAR)
	GameAudioSettings.assign_sfx(_interact_player)
	add_child(_interact_player)
	GameClickSounds.register(_interact_player)
	for index in range(PLAYER_COUNT):
		var player := AudioStreamPlayer.new()
		player.name = "CombatSoundPlayer%d" % index
		player.volume_db = linear_to_db(COMBAT_VOLUME_LINEAR)
		GameAudioSettings.assign_sfx(player)
		add_child(player)
		_players.append(player)


func _input(event: InputEvent) -> void:
	if _battle == null or not _battle.battle_active:
		return
	if not (event is InputEventMouseButton):
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return
	var clicked: BattleActor = _actor_under_mouse()
	if clicked != null:
		play_interact(clicked)


func play_interact(actor: BattleActor) -> void:
	if _uses_sheriff_sounds(actor):
		_play_interact_random(SHERIFF_INTERACT_PATHS)
	elif _is_snake(actor):
		_play_interact_path(SNAKE_INTERACT_PATH)


func on_attack(attacker: BattleActor, move: BattleMoveData = null) -> void:
	if _uses_sheriff_sounds(attacker):
		_play_shoot_after_delay(move.fire_seconds if move != null else SHOOT_DELAY_SECONDS)
	elif _is_snake(attacker):
		_play_path(SNAKE_DAMAGE_PATH)


## One gunshot right now, for moves that time their own shots.
func on_shot(attacker: BattleActor) -> void:
	if _uses_sheriff_sounds(attacker):
		_play_path(SHERIFF_SHOOT_PATH)


func on_damage(target: BattleActor, damage: int) -> void:
	if damage <= 0:
		return
	if _uses_sheriff_sounds(target):
		_play_random(SHERIFF_DAMAGE_PATHS)
	elif _is_snake(target):
		_play_path(SNAKE_DAMAGE_PATH)


func shoot_delay_seconds() -> float:
	return SHOOT_DELAY_SECONDS


func last_played_path() -> String:
	return _last_played_path


func played_paths() -> PackedStringArray:
	return _played_paths.duplicate()


func clear_played_paths() -> void:
	_played_paths = PackedStringArray()
	_last_played_path = ""


func is_playing() -> bool:
	if interact_is_playing():
		return true
	for player in _players:
		if player != null and player.playing:
			return true
	return false


func interact_is_playing() -> bool:
	return _interact_player != null and _interact_player.playing


func interact_playback_position() -> float:
	if _interact_player == null:
		return 0.0
	return _interact_player.get_playback_position()


func combat_playing_count() -> int:
	var count: int = 0
	for player in _players:
		if player != null and player.playing:
			count += 1
	return count


func combat_volume_linear() -> float:
	if _players.is_empty() or _players[0] == null:
		return 0.0
	return db_to_linear(_players[0].volume_db)


func interact_volume_linear() -> float:
	if _interact_player == null:
		return 0.0
	return db_to_linear(_interact_player.volume_db)


func snake_volume_linear() -> float:
	return SNAKE_VOLUME_LINEAR


func shoot_volume_linear() -> float:
	return SHOOT_VOLUME_LINEAR


func last_combat_volume_linear() -> float:
	var stream: AudioStream = _streams.get(_last_played_path) as AudioStream
	for player in _players:
		if player != null and player.playing and (stream == null or player.stream == stream):
			return db_to_linear(player.volume_db)
	if _interact_player != null and _interact_player.playing:
		return db_to_linear(_interact_player.volume_db)
	return 0.0


func _volume_for_path(path: String) -> float:
	if path == SNAKE_DAMAGE_PATH or path == SNAKE_INTERACT_PATH:
		return SNAKE_VOLUME_LINEAR
	if path == SHERIFF_SHOOT_PATH:
		return SHOOT_VOLUME_LINEAR
	return COMBAT_VOLUME_LINEAR


func combat_playback_position() -> float:
	var stream: AudioStream = _streams.get(_last_played_path) as AudioStream
	for player in _players:
		if player != null and player.playing and (stream == null or player.stream == stream):
			return player.get_playback_position()
	return 0.0


func current_bus() -> String:
	if _interact_player != null:
		return _interact_player.bus
	if _players.is_empty() or _players[0] == null:
		return ""
	return _players[0].bus


func loaded_paths() -> PackedStringArray:
	var paths: PackedStringArray = []
	for path in _streams.keys():
		paths.append(String(path))
	return paths


func _actor_under_mouse() -> BattleActor:
	if _battle == null:
		return null
	var living: Array[BattleActor] = []
	for actor in _battle.player_actors + _battle.enemy_actors:
		if actor != null and not actor.is_queued_for_deletion() and not actor.is_defeated():
			living.append(actor)
	return BattleUnitInspect.actor_under_mouse(
		living,
		_battle.get_global_mouse_position(),
		_battle.target_click_radius
	)


func _play_random(paths: PackedStringArray) -> void:
	if paths.is_empty():
		return
	_play_path(paths[randi() % paths.size()])


func _play_interact_random(paths: PackedStringArray) -> void:
	if paths.is_empty():
		return
	_play_interact_path(paths[randi() % paths.size()])


func _play_interact_path(path: String) -> void:
	var stream: AudioStream = _streams.get(path) as AudioStream
	if stream == null or _interact_player == null:
		return
	_interact_player.stream = stream
	_interact_player.volume_db = linear_to_db(_volume_for_path(path))
	GameAudioSettings.assign_sfx(_interact_player)
	GameClickSounds.play_exclusive(_interact_player)
	_last_played_path = path
	_played_paths.append(path)


func _play_shoot_after_delay(delay: float) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		_play_path(SHERIFF_SHOOT_PATH)
		return
	await GamePause.wait(tree, delay)
	if is_inside_tree():
		_play_path(SHERIFF_SHOOT_PATH)


func _play_path(path: String) -> void:
	var stream: AudioStream = _streams.get(path) as AudioStream
	if stream == null or _players.is_empty():
		return
	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	if player.playing:
		player.stop()
	player.stream = stream
	player.volume_db = linear_to_db(_volume_for_path(path))
	GameAudioSettings.assign_sfx(player)
	player.play()
	_last_played_path = path
	_played_paths.append(path)


func _load_streams() -> void:
	var paths: PackedStringArray = []
	paths.append_array(SHERIFF_DAMAGE_PATHS)
	paths.append_array(SHERIFF_INTERACT_PATHS)
	paths.append(SHERIFF_SHOOT_PATH)
	paths.append(SNAKE_DAMAGE_PATH)
	paths.append(SNAKE_INTERACT_PATH)
	for path in paths:
		var stream: AudioStream = load(path) as AudioStream
		if stream != null:
			_streams[path] = stream


func _uses_sheriff_sounds(actor: BattleActor) -> bool:
	if actor == null or actor.unit_data == null:
		return false
	return actor.unit_data.id == "sheriff" or actor.unit_data.id == "deputy" or actor.unit_data.id == "missy"


func _is_snake(actor: BattleActor) -> bool:
	return actor != null and actor.unit_data != null and actor.unit_data.id == "snake"
