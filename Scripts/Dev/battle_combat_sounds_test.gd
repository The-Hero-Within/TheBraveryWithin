extends SceneTree

## Headless combat sound effects test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_combat_sounds_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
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
	var click2: Click2Sound = game.get_node_or_null("Click2Sound") as Click2Sound
	var music: BattleBackgroundMusic = game.get_node_or_null("BattleBackgroundMusic") as BattleBackgroundMusic
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var deputy: BattleActor = game.get_node_or_null("Deputy") as BattleActor
	if battle == null or sounds == null or click2 == null or music == null or sheriff == null or deputy == null:
		errors.append("Battle must keep combat sounds, Click2, music, Sheriff, and Deputy")
		_finish(errors)
		return

	var encounter: Resource = load("res://Resources/BattleEncounters/FirstSnakeEncounter.tres")
	battle.start_battle(1, encounter)
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Combat sound test must reach a player turn")
		_finish(errors)
		return

	var snake: BattleActor = _first_snake(battle)
	if snake == null:
		errors.append("Combat sound test must have a living Snake")
		_finish(errors)
		return

	if sounds.current_bus() != GameAudioSettings.SFX_BUS:
		errors.append("Combat sounds must use the Sound Effects bus")
	if click2._player == null or click2._player.bus != GameAudioSettings.SFX_BUS:
		errors.append("Click2 must stay on the Sound Effects bus")
	if music._player == null or music._player.bus != GameAudioSettings.MUSIC_BUS:
		errors.append("Battle music must stay on the Music bus")
	if not music.is_playing():
		errors.append("Battle music must keep playing after combat sounds are wired")

	for path in [
		"res://Assets/Audio/Sheriff-Damage1.wav",
		"res://Assets/Audio/Sheriff-damage2.mp3",
		"res://Assets/Audio/Sheriff-Interact1.wav",
		"res://Assets/Audio/Sheriff-Interact2.wav",
		"res://Assets/Audio/Sheriff-Shooting.wav",
		"res://Assets/Audio/Snake-Damage.wav",
		"res://Assets/Audio/Snake-Interact.wav",
	]:
		if load(path) == null:
			errors.append("Combat sound must load: " + path)

	sounds.clear_played_paths()
	_click_at(Vector2(20, 20))
	await process_frame
	await process_frame
	if sounds.last_played_path() != "":
		errors.append("Clicking empty battle space must not play a combat sound")

	sounds.clear_played_paths()
	_click_actor(game, deputy)
	await process_frame
	await process_frame
	if sounds.last_played_path() != "res://Assets/Audio/Sheriff-Interact1.wav" and sounds.last_played_path() != "res://Assets/Audio/Sheriff-Interact2.wav":
		errors.append("Clicking Deputy must play a Sheriff interact placeholder sound")

	var sheriff_interacts: Dictionary = {}
	for _i in range(16):
		sounds.clear_played_paths()
		_click_actor(game, sheriff)
		await process_frame
		await process_frame
		var played: String = sounds.last_played_path()
		if played != "res://Assets/Audio/Sheriff-Interact1.wav" and played != "res://Assets/Audio/Sheriff-Interact2.wav":
			errors.append("Clicking Sheriff must play Sheriff-Interact1.wav or Sheriff-Interact2.wav")
			break
		sheriff_interacts[played] = true
	if sheriff_interacts.size() < 2:
		errors.append("Sheriff interact must be able to play both Sheriff-Interact1.wav and Sheriff-Interact2.wav")

	sounds.clear_played_paths()
	_click_actor(game, snake)
	await process_frame
	await process_frame
	if sounds.last_played_path() != "res://Assets/Audio/Snake-Interact.wav":
		errors.append("Clicking a Snake must play Snake-Interact.wav")

	if not await _wait_for_player_turn(battle):
		errors.append("Combat sound test must still be on a player turn before the Sheriff attack")
		_finish(errors)
		return

	battle._return_from_inspect()
	sheriff.unit_data.crit_chance = 0.0
	snake.unit_data.dodge_chance = 0.0
	var snake_hp: int = snake.current_hp
	sounds.clear_played_paths()
	var shoot: BattleMoveData = sheriff.unit_data.moves[0]
	battle.use_move(sheriff, snake, shoot, false)
	if not await _complete_attack_minigame(game):
		errors.append("Sheriff attack must complete the attack minigame")
	if not await _wait_until_attack_settled(battle, snake, snake_hp):
		errors.append("Sheriff attack must finish before the combat sound check")
	var sheriff_attack_paths: PackedStringArray = sounds.played_paths()
	if not sheriff_attack_paths.has("res://Assets/Audio/Sheriff-Shooting.wav"):
		errors.append("Sheriff attack must play Sheriff-Shooting.wav")
	if snake.current_hp < snake_hp and not sheriff_attack_paths.has("res://Assets/Audio/Snake-Damage.wav"):
		errors.append("Snake taking damage must play Snake-Damage.wav")
	if snake.current_hp >= snake_hp:
		errors.append("Sheriff attack verification must land a hit on the Snake")

	if snake.is_defeated():
		snake.current_hp = snake.unit_data.max_hp
		snake.visible = true
		if not battle.enemy_actors.has(snake):
			battle.enemy_actors.append(snake)

	if not await _wait_until_not_busy(battle):
		errors.append("Combat sound test must leave the Sheriff attack before the Snake attack")
		_finish(errors)
		return
	sheriff.unit_data.dodge_chance = 0.0
	snake.unit_data.moves[0].accuracy = 0.99
	var sheriff_hp: int = sheriff.current_hp
	sounds.clear_played_paths()
	var bite: BattleMoveData = snake.unit_data.moves[0]
	await battle.use_move(snake, sheriff, bite, false)
	if not await _wait_until_attack_settled(battle, sheriff, sheriff_hp):
		errors.append("Snake attack must finish before the combat sound check")
	var snake_attack_paths: PackedStringArray = sounds.played_paths()
	if not snake_attack_paths.has("res://Assets/Audio/Snake-Damage.wav"):
		errors.append("Snake attack must play Snake-Damage.wav")
	if sheriff.current_hp >= sheriff_hp:
		errors.append("Snake attack verification must land a hit on the Sheriff")
	var sheriff_damage_played: bool = (
		snake_attack_paths.has("res://Assets/Audio/Sheriff-Damage1.wav")
		or snake_attack_paths.has("res://Assets/Audio/Sheriff-damage2.mp3")
	)
	if not sheriff_damage_played:
		errors.append("Sheriff taking damage must play Sheriff-Damage1.wav or Sheriff-damage2.mp3")

	var sheriff_damages: Dictionary = {}
	for _i in range(16):
		sounds.clear_played_paths()
		sounds.on_damage(sheriff, 1)
		var played_damage: String = sounds.last_played_path()
		if played_damage != "res://Assets/Audio/Sheriff-Damage1.wav" and played_damage != "res://Assets/Audio/Sheriff-damage2.mp3":
			errors.append("Sheriff damage must choose Sheriff-Damage1.wav or Sheriff-damage2.mp3")
			break
		sheriff_damages[played_damage] = true
	if sheriff_damages.size() < 2:
		errors.append("Sheriff damage must be able to play both Sheriff-Damage1.wav and Sheriff-damage2.mp3")

	GameAudioSettings.set_sfx_volume(0.4)
	if absf(GameAudioSettings.bus_linear(GameAudioSettings.SFX_BUS) - 0.4) > 0.02:
		errors.append("Sound Effects slider must change the Sound Effects bus used by combat sounds")
	if sounds.current_bus() != GameAudioSettings.SFX_BUS:
		errors.append("Combat sounds must stay on the Sound Effects bus after the slider moves")
	GameAudioSettings.set_muted(true)
	if not GameAudioSettings.is_master_muted():
		errors.append("Mute must silence combat sounds with the rest of the audio")
	GameAudioSettings.set_muted(false)
	GameAudioSettings.set_sfx_volume(1.0)
	if GameAudioSettings.is_master_muted():
		errors.append("Unmute must restore combat sound playback")

	if click2.stream_path() != "res://Assets/Audio/Click2.wav":
		errors.append("Click2 must stay wired after combat sounds are added")
	if not music.is_playing():
		errors.append("Battle music must keep playing after combat sound checks")

	game.queue_free()
	_finish(errors)


func _first_snake(battle: BattleController) -> BattleActor:
	for enemy in battle.enemy_actors:
		if enemy != null and enemy.unit_data != null and enemy.unit_data.id == "snake" and not enemy.is_defeated():
			return enemy
	return null


func _wait_until_attack_settled(battle: BattleController, target: BattleActor, start_hp: int) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 6.0:
		if target != null and target.current_hp < start_hp and battle.menu_mode != "busy":
			return true
		if target != null and target.current_hp < start_hp:
			return true
		await process_frame
	return target != null and target.current_hp < start_hp


func _wait_until_not_busy(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 6.0:
		if battle.menu_mode != "busy":
			return true
		await process_frame
	return battle.menu_mode != "busy"


func _complete_attack_minigame(game: Node) -> bool:
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	var minigame: MiniGame = game.get_node_or_null("MiniGame") as MiniGame
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 2.0:
		await process_frame
		if shot_ring != null and shot_ring.is_running():
			shot_ring.complete_perfect()
			return true
		if minigame != null and minigame.visible:
			minigame._cursor_pos = minigame._sweet_start + minigame._sweet_width * 0.5 - MiniGame.CURSOR_WIDTH * 0.5
			minigame._resolve(false)
			return true
	return false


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
		print("BATTLE_COMBAT_SOUNDS_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_COMBAT_SOUNDS_TEST: " + e)
		quit(1)
