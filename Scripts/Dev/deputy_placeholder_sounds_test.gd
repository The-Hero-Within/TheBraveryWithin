extends SceneTree

## Headless Deputy placeholder sound test — run:
## Godot --path . --headless -s res://Scripts/Dev/deputy_placeholder_sounds_test.gd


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
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var deputy: BattleActor = game.get_node_or_null("Deputy") as BattleActor
	if battle == null or sounds == null or sheriff == null or deputy == null:
		errors.append("Deputy sound test must keep combat sounds, Sheriff, and Deputy")
		_finish(errors)
		return

	var encounter: Resource = load("res://Resources/BattleEncounters/FirstSnakeEncounter.tres")
	battle.start_battle(1, encounter)
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Deputy sound test must reach a player turn")
		_finish(errors)
		return

	var snake: BattleActor = _first_snake(battle)
	if snake == null:
		errors.append("Deputy sound test must have a living Snake")
		_finish(errors)
		return

	if absf(sounds.shoot_delay_seconds() - 0.6) > 0.001:
		errors.append("Shoot sound delay must be 0.6 seconds")
	if absf(sounds.shoot_volume_linear() - 0.9) > 0.001:
		errors.append("Shoot sound must play at 90 percent of its previous volume")

	sounds.clear_played_paths()
	_click_actor(game, deputy)
	await process_frame
	await process_frame
	var deputy_click: String = sounds.last_played_path()
	if deputy_click != "res://Assets/Audio/Sheriff-Interact1.wav" and deputy_click != "res://Assets/Audio/Sheriff-Interact2.wav":
		errors.append("Clicking Deputy must play a Sheriff interact placeholder sound")
	if not sounds.interact_is_playing():
		errors.append("Deputy click must play the interact sound")
	if GameClickSounds.playing_count() != 1:
		errors.append("Deputy click must play only one click sound")

	await _wait_seconds(0.20)
	var deputy_mid: float = sounds.interact_playback_position()
	_click_actor(game, deputy)
	await process_frame
	await process_frame
	if not sounds.interact_is_playing():
		errors.append("A second Deputy click must play the interact sound again")
	if sounds.interact_playback_position() >= deputy_mid:
		errors.append("A second Deputy click must stop the current interact sound and restart it")
	if GameClickSounds.playing_count() != 1:
		errors.append("A second Deputy click must play only one click sound")

	_click_actor(game, sheriff)
	await process_frame
	await process_frame
	if sounds.last_played_path() != "res://Assets/Audio/Sheriff-Interact1.wav" and sounds.last_played_path() != "res://Assets/Audio/Sheriff-Interact2.wav":
		errors.append("Sheriff click must still play a Sheriff interact sound")
	if GameClickSounds.playing_count() != 1:
		errors.append("Sheriff click after Deputy must play only one click sound")

	sounds.clear_played_paths()
	sounds.on_damage(deputy, 1)
	var deputy_damage: String = sounds.last_played_path()
	if deputy_damage != "res://Assets/Audio/Sheriff-Damage1.wav" and deputy_damage != "res://Assets/Audio/Sheriff-damage2.mp3":
		errors.append("Deputy taking damage must play a Sheriff damage placeholder sound")
	if absf(sounds.last_combat_volume_linear() - 1.0) > 0.02:
		errors.append("Deputy damage sound volume must stay unchanged")

	sounds.clear_played_paths()
	var shoot_started: int = Time.get_ticks_msec()
	sounds.on_attack(deputy)
	await _wait_seconds(0.20)
	if sounds.played_paths().has("res://Assets/Audio/Sheriff-Shooting.wav"):
		errors.append("Deputy shoot sound must wait 0.6 seconds after the attack goes through")
	var heard_shot: bool = false
	while float(Time.get_ticks_msec() - shoot_started) / 1000.0 < 0.90:
		if sounds.last_played_path() == "res://Assets/Audio/Sheriff-Shooting.wav" and sounds.combat_playing_count() >= 1:
			heard_shot = true
			break
		await process_frame
	var shoot_delay: float = float(Time.get_ticks_msec() - shoot_started) / 1000.0
	if not heard_shot:
		errors.append("Deputy attack must play Sheriff-Shooting.wav")
	if shoot_delay < 0.55 or shoot_delay > 0.80:
		errors.append("Deputy shoot sound must start about 0.6 seconds after the attack goes through")
	if heard_shot and absf(sounds.last_combat_volume_linear() - 0.9) > 0.02:
		errors.append("Deputy shoot sound must play at 90 percent volume")

	sounds.clear_played_paths()
	var sheriff_started: int = Time.get_ticks_msec()
	sounds.on_attack(sheriff)
	await _wait_seconds(0.20)
	if sounds.played_paths().has("res://Assets/Audio/Sheriff-Shooting.wav"):
		errors.append("Sheriff shoot sound must wait 0.6 seconds after the attack goes through")
	heard_shot = false
	while float(Time.get_ticks_msec() - sheriff_started) / 1000.0 < 0.90:
		if sounds.last_played_path() == "res://Assets/Audio/Sheriff-Shooting.wav" and sounds.combat_playing_count() >= 1:
			heard_shot = true
			break
		await process_frame
	var sheriff_delay: float = float(Time.get_ticks_msec() - sheriff_started) / 1000.0
	if not heard_shot:
		errors.append("Sheriff attack must still play Sheriff-Shooting.wav")
	if sheriff_delay < 0.55 or sheriff_delay > 0.80:
		errors.append("Sheriff shoot sound must start about 0.6 seconds after the attack goes through")
	if heard_shot and absf(sounds.last_combat_volume_linear() - 0.9) > 0.02:
		errors.append("Sheriff shoot sound must play at 90 percent volume")

	if sounds.current_bus() != GameAudioSettings.SFX_BUS:
		errors.append("Deputy placeholder sounds must stay on the Sound Effects bus")

	if snake.is_defeated():
		snake.current_hp = snake.unit_data.max_hp
		snake.visible = true
		if not battle.enemy_actors.has(snake):
			battle.enemy_actors.append(snake)
	if not await _wait_until_not_busy(battle):
		errors.append("Deputy sound test must leave the current action before a live Deputy attack")
		_finish(errors)
		return
	if not await _wait_for_player_turn(battle):
		errors.append("Deputy sound test must still be on a player turn before a live Deputy attack")
		_finish(errors)
		return
	battle._return_from_inspect()
	deputy.unit_data.accuracy = 1.0
	snake.unit_data.dodge_chance = 0.0
	sounds.clear_played_paths()
	var quickdraw: BattleMoveData = deputy.unit_data.moves[0]
	battle.use_move(deputy, snake, quickdraw, false)
	if sounds.played_paths().has("res://Assets/Audio/Sheriff-Shooting.wav"):
		errors.append("Deputy attack sound must wait until the attack minigame finishes")
	var live_started: int = await _complete_attack_minigame(game)
	if live_started <= 0:
		errors.append("Deputy attack must complete the attack minigame")
		live_started = Time.get_ticks_msec()
	await _wait_seconds(0.20)
	if sounds.played_paths().has("res://Assets/Audio/Sheriff-Shooting.wav"):
		errors.append("Live Deputy attack sound must wait 0.6 seconds after the attack goes through")
	heard_shot = false
	while float(Time.get_ticks_msec() - live_started) / 1000.0 < 0.90:
		if sounds.last_played_path() == "res://Assets/Audio/Sheriff-Shooting.wav" and sounds.combat_playing_count() >= 1:
			heard_shot = true
			break
		await process_frame
	var live_delay: float = float(Time.get_ticks_msec() - live_started) / 1000.0
	if not heard_shot:
		errors.append("Live Deputy attack must play Sheriff-Shooting.wav")
	if live_delay < 0.55 or live_delay > 0.80:
		errors.append("Live Deputy shoot sound must start about 0.6 seconds after the attack goes through")
	if heard_shot and absf(sounds.last_combat_volume_linear() - 0.9) > 0.02:
		errors.append("Live Deputy shoot sound must play at 90 percent volume")

	game.queue_free()
	_finish(errors)


func _first_snake(battle: BattleController) -> BattleActor:
	for enemy in battle.enemy_actors:
		if enemy != null and enemy.unit_data != null and enemy.unit_data.id == "snake" and not enemy.is_defeated():
			return enemy
	return null


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor):
			return true
		await process_frame
	return false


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
		print("DEPUTY_PLACEHOLDER_SOUNDS_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("DEPUTY_PLACEHOLDER_SOUNDS_TEST: " + e)
		quit(1)
