extends SceneTree

## Headless combat sound delay and volume test — run:
## Godot --path . --headless -s res://Scripts/Dev/combat_sound_delay_volume_test.gd

const TARGET_PATHS: PackedStringArray = [
	"res://Assets/Audio/Sheriff-Shooting.wav",
]
const MAX_START_DELAY_SECONDS := 0.02
const MIN_PEAK := 0.85
const MIN_RMS := 0.07
const MUSIC_PATH := "res://Assets/Audio/Battle1.wav"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	var music_stats: Dictionary = _wav_stats(MUSIC_PATH)
	if music_stats.is_empty():
		errors.append("Delay and volume test must read Battle1.wav")
	for path in TARGET_PATHS:
		var stats: Dictionary = _wav_stats(path)
		if stats.is_empty():
			errors.append("Delay and volume test must read " + path)
			continue
		if float(stats.get("first_audible", 1.0)) > MAX_START_DELAY_SECONDS:
			errors.append(path + " must become audible within 0.02 seconds")
		if float(stats.get("peak", 0.0)) < MIN_PEAK:
			errors.append(path + " must peak at least 0.85 so it stays audible")
		if float(stats.get("rms", 0.0)) < MIN_RMS:
			errors.append(path + " must keep RMS at least 0.07 so it is not buried")
		if not music_stats.is_empty() and float(stats.get("peak", 0.0)) <= float(music_stats.get("peak", 1.0)):
			errors.append(path + " must peak louder than battle music so it is not buried")

	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		_finish(errors)
		return

	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	var battle: BattleController = game as BattleController
	var sounds: BattleCombatSounds = game.get_node_or_null("BattleCombatSounds") as BattleCombatSounds
	var music: BattleBackgroundMusic = game.get_node_or_null("BattleBackgroundMusic") as BattleBackgroundMusic
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	if battle == null or sounds == null or music == null or sheriff == null:
		errors.append("Delay and volume test must keep combat sounds, music, and Sheriff")
		_finish(errors)
		return

	var encounter: Resource = load("res://Resources/BattleEncounters/FirstSnakeEncounter.tres")
	battle.start_battle(1, encounter)
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Delay and volume test must reach a player turn")
		_finish(errors)
		return

	var snake: BattleActor = _first_snake(battle)
	if snake == null:
		errors.append("Delay and volume test must have a living Snake")
		_finish(errors)
		return

	if absf(GameAudioSettings.sfx_volume - 1.0) > 0.001:
		errors.append("Sound Effects slider default must stay 1.0")
	if absf(sounds.snake_volume_linear() - 0.9) > 0.001:
		errors.append("Snake sounds must play slightly quieter than their original volume")
	if sounds.current_bus() != GameAudioSettings.SFX_BUS:
		errors.append("Combat sounds must stay on the Sound Effects bus")
	if not music.is_playing():
		errors.append("Battle music must keep playing during the delay and volume check")

	sounds.clear_played_paths()
	var click_started: int = Time.get_ticks_msec()
	_click_actor(game, snake)
	await process_frame
	await process_frame
	var click_delay: float = float(Time.get_ticks_msec() - click_started) / 1000.0
	if sounds.last_played_path() != "res://Assets/Audio/Snake-Interact.wav":
		errors.append("Clicking a Snake must play Snake-Interact.wav immediately")
	if not sounds.interact_is_playing():
		errors.append("Snake interact must be playing right after the click")
	if click_delay > 0.08:
		errors.append("Snake interact must start within 0.08 seconds of the click")
	if sounds.interact_playback_position() > 0.08:
		errors.append("Snake interact playback must start at the beginning of the sound")
	if absf(sounds.interact_volume_linear() - 0.9) > 0.02:
		errors.append("Snake interact must play at 90% volume")
	if GameClickSounds.playing_count() != 1:
		errors.append("Snake interact must play only one click sound")

	await _wait_seconds(0.20)
	var snake_mid: float = sounds.interact_playback_position()
	_click_actor(game, snake)
	await process_frame
	await process_frame
	if not sounds.interact_is_playing():
		errors.append("A second Snake click must play the interact sound again")
	if sounds.interact_playback_position() >= snake_mid:
		errors.append("A second Snake click must stop the current interact sound and restart it")
	if GameClickSounds.playing_count() != 1:
		errors.append("A second Snake click must play only one click sound")

	if not await _wait_until_not_busy(battle):
		errors.append("Delay and volume test must leave the player turn before the Snake attack")
		_finish(errors)
		return
	sheriff.unit_data.dodge_chance = 0.0
	snake.unit_data.accuracy = 1.0
	sounds.clear_played_paths()
	var bite: BattleMoveData = snake.unit_data.moves[0]
	var snake_attack_started: int = Time.get_ticks_msec()
	battle.use_move(snake, sheriff, bite, false)
	var snake_attack_delay: float = float(Time.get_ticks_msec() - snake_attack_started) / 1000.0
	if not sounds.played_paths().has("res://Assets/Audio/Snake-Damage.wav"):
		errors.append("Snake attack must play Snake-Damage.wav immediately when the attack starts")
	if sounds.combat_playing_count() < 1:
		errors.append("Snake attack sound must be playing as soon as the attack starts")
	if snake_attack_delay > 0.08:
		errors.append("Snake attack sound must start within 0.08 seconds of the attack")
	if sounds.combat_playback_position() > 0.08:
		errors.append("Snake attack playback must start at the beginning of the sound")
	if absf(sounds.last_combat_volume_linear() - 0.9) > 0.02:
		errors.append("Snake attack must play at 90% volume")
	await process_frame
	await process_frame
	if not await _wait_until_attack_settled(battle, sheriff):
		errors.append("Snake attack must finish before the Sheriff attack check")
		_finish(errors)
		return

	if not await _wait_for_player_turn(battle):
		errors.append("Delay and volume test must return to a player turn before the Sheriff attack")
		_finish(errors)
		return
	battle._return_from_inspect()
	sheriff.unit_data.accuracy = 1.0
	snake.unit_data.dodge_chance = 0.0
	if snake.is_defeated():
		snake.current_hp = snake.unit_data.max_hp
		snake.visible = true
		if not battle.enemy_actors.has(snake):
			battle.enemy_actors.append(snake)
	sounds.clear_played_paths()
	var shoot: BattleMoveData = sheriff.unit_data.moves[0]
	battle.use_move(sheriff, snake, shoot, false)
	if sounds.played_paths().has("res://Assets/Audio/Sheriff-Shooting.wav"):
		errors.append("Sheriff attack sound must wait until the attack minigame finishes")
	var sheriff_shot_started: int = await _complete_attack_minigame(game)
	if sheriff_shot_started <= 0:
		errors.append("Sheriff attack must complete the attack minigame")
		sheriff_shot_started = Time.get_ticks_msec()
	await _wait_seconds(0.20)
	if sounds.played_paths().has("res://Assets/Audio/Sheriff-Shooting.wav"):
		errors.append("Sheriff attack sound must wait 0.6 seconds after the attack goes through")
	var heard_shot: bool = false
	var sheriff_shot_position: float = 999.0
	while float(Time.get_ticks_msec() - sheriff_shot_started) / 1000.0 < 0.90:
		if sounds.last_played_path() == "res://Assets/Audio/Sheriff-Shooting.wav" and sounds.combat_playing_count() >= 1:
			heard_shot = true
			sheriff_shot_position = sounds.combat_playback_position()
			break
		await process_frame
	var sheriff_shot_delay: float = float(Time.get_ticks_msec() - sheriff_shot_started) / 1000.0
	if not heard_shot:
		errors.append("Sheriff attack must play Sheriff-Shooting.wav 0.6 seconds after the attack goes through")
	if sheriff_shot_delay < 0.55 or sheriff_shot_delay > 0.80:
		errors.append("Sheriff attack sound must start about 0.6 seconds after the attack goes through")
	if heard_shot and absf(sounds.last_combat_volume_linear() - 0.9) > 0.02:
		errors.append("Sheriff shoot sound must play at 90 percent volume")
	if sheriff_shot_position > 0.12:
		errors.append("Sheriff attack playback must start at the beginning of the trimmed sound")
	if not await _wait_until_attack_settled(battle, snake):
		errors.append("Sheriff attack must finish after the delay check")

	if not music.is_playing():
		errors.append("Battle music must keep playing after the delay and volume checks")

	game.queue_free()
	_finish(errors)


func _wav_stats(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var bytes: PackedByteArray = file.get_buffer(file.get_length())
	file.close()
	if bytes.size() < 44:
		return {}
	var channels: int = 0
	var sample_rate: int = 0
	var bits: int = 0
	var data_offset: int = -1
	var cursor: int = 12
	while cursor + 8 <= bytes.size():
		var chunk_id: String = bytes.slice(cursor, cursor + 4).get_string_from_ascii()
		var chunk_size: int = bytes.decode_u32(cursor + 4)
		if chunk_id == "fmt " and cursor + 24 <= bytes.size():
			channels = bytes.decode_u16(cursor + 10)
			sample_rate = bytes.decode_u32(cursor + 12)
			bits = bytes.decode_u16(cursor + 22)
		elif chunk_id == "data":
			data_offset = cursor + 8
			break
		cursor += 8 + chunk_size
		if chunk_size % 2 == 1:
			cursor += 1
	if channels <= 0 or sample_rate <= 0 or bits != 16 or data_offset < 0:
		return {}
	var sample_count: int = int((bytes.size() - data_offset) / 2)
	if sample_count <= 0:
		return {}
	var peak: int = 0
	var sum_squares: float = 0.0
	var first_audible: float = -1.0
	for index in range(sample_count):
		var sample: int = bytes.decode_s16(data_offset + index * 2)
		var magnitude: int = absi(sample)
		if magnitude > peak:
			peak = magnitude
		sum_squares += float(sample) * float(sample)
		if first_audible < 0.0 and magnitude >= 500:
			first_audible = float(index / channels) / float(sample_rate)
	if first_audible < 0.0:
		first_audible = 999.0
	return {
		"peak": float(peak) / 32767.0,
		"rms": sqrt(sum_squares / float(sample_count)) / 32767.0,
		"first_audible": first_audible,
	}


func _first_snake(battle: BattleController) -> BattleActor:
	for enemy in battle.enemy_actors:
		if enemy != null and enemy.unit_data != null and enemy.unit_data.id == "snake" and not enemy.is_defeated():
			return enemy
	return null


func _wait_until_attack_settled(battle: BattleController, target: BattleActor) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 6.0:
		if battle.menu_mode != "busy":
			return true
		await process_frame
	return battle.menu_mode != "busy"


func _wait_until_not_busy(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 6.0:
		if battle.menu_mode != "busy":
			return true
		await process_frame
	return battle.menu_mode != "busy"


func _complete_attack_minigame(game: Node) -> int:
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	var minigame: MiniGame = game.get_node_or_null("MiniGame") as MiniGame
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 2.0:
		await process_frame
		if shot_ring != null and shot_ring.is_running():
			var resolved_at: int = Time.get_ticks_msec()
			shot_ring.complete_perfect()
			return resolved_at
		if minigame != null and minigame.visible:
			minigame._cursor_pos = minigame._sweet_start + minigame._sweet_width * 0.5 - MiniGame.CURSOR_WIDTH * 0.5
			var resolved_at: int = Time.get_ticks_msec()
			minigame._resolve(false)
			return resolved_at
	return 0


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor):
			return true
		await process_frame
	return false


func _click_actor(game: Node, actor: BattleActor) -> void:
	var camera: Camera2D = game.get_node_or_null("Camera2D") as Camera2D
	if camera == null or actor == null:
		return
	var viewport_size: Vector2 = root.get_visible_rect().size
	var screen: Vector2 = (actor.global_position - camera.get_screen_center_position()) * camera.zoom + viewport_size * 0.5
	_click_at(screen)


func _click_at(viewport_position: Vector2) -> void:
	var position: Vector2 = _window_position(viewport_position)
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	Input.parse_input_event(motion)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = position
	press.global_position = position
	Input.parse_input_event(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = position
	release.global_position = position
	Input.parse_input_event(release)


func _window_position(viewport_position: Vector2) -> Vector2:
	var viewport_size: Vector2 = root.get_visible_rect().size
	var window_size: Vector2 = Vector2(DisplayServer.window_get_size())
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0 or window_size.x <= 0.0 or window_size.y <= 0.0:
		return viewport_position
	return Vector2(
		viewport_position.x * window_size.x / viewport_size.x,
		viewport_position.y * window_size.y / viewport_size.y
	)


func _wait_seconds(seconds: float) -> void:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < seconds:
		await process_frame


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("COMBAT_SOUND_DELAY_VOLUME_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("COMBAT_SOUND_DELAY_VOLUME_TEST: " + e)
		quit(1)
