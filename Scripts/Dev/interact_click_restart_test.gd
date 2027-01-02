extends SceneTree

## Headless interact and click restart test — run:
## Godot --path . --headless -s res://Scripts/Dev/interact_click_restart_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_home_clicks(errors)
	await _check_battle_clicks(errors)
	_finish(errors)


func _check_home_clicks(errors: PackedStringArray) -> void:
	var menu_scene: PackedScene = load("res://Scenes/MainMenu.tscn")
	if menu_scene == null:
		errors.append("Failed to load MainMenu.tscn")
		return
	var menu: Node = menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame

	var home_click: HomeScreenClickSound = menu.get_node_or_null("HomeScreenClickSound") as HomeScreenClickSound
	var click2: Click2Sound = menu.get_node_or_null("Click2Sound") as Click2Sound
	var settings_btn: BaseButton = menu.get_node_or_null("%SettingsButton") as BaseButton
	var settings_menu: SettingsMenu = menu.get_node_or_null("SettingsMenu") as SettingsMenu
	if home_click == null or click2 == null or settings_btn == null or settings_menu == null:
		errors.append("Home screen must keep Click1, Click2, Settings, and the settings menu")
		menu.queue_free()
		return

	_click_control(settings_btn)
	await process_frame
	await process_frame
	if not home_click.is_playing():
		errors.append("Home Settings must play Click1")
	await _wait_seconds(0.20)
	var click1_mid: float = home_click.playback_position()
	settings_menu.hide_menu()
	await process_frame
	_click_control(settings_btn)
	await process_frame
	await process_frame
	if not home_click.is_playing():
		errors.append("A second home Settings click must play Click1 again")
	if home_click.playback_position() >= click1_mid:
		errors.append("A second home Settings click must stop Click1 and restart it")
	if GameClickSounds.playing_count() != 1:
		errors.append("A home click must play only one click sound")

	var close_btn: BaseButton = settings_menu.get_node_or_null("%CloseButton") as BaseButton
	if close_btn == null:
		errors.append("Settings menu must keep a Close button")
		menu.queue_free()
		return
	_click_control(close_btn)
	await process_frame
	await process_frame
	if not click2.is_playing():
		errors.append("A settings-menu click must play Click2")
	if home_click.is_playing():
		errors.append("Click2 must stop a playing Click1 instead of layering")
	if GameClickSounds.playing_count() != 1:
		errors.append("A settings-menu click must play only one click sound")

	menu.queue_free()
	await process_frame


func _check_battle_clicks(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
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
	if battle == null or sounds == null or click2 == null or music == null or sheriff == null:
		errors.append("Battle must keep combat sounds, Click2, music, and Sheriff")
		game.queue_free()
		return

	var encounter: Resource = load("res://Resources/BattleEncounters/FirstSnakeEncounter.tres")
	battle.start_battle(1, encounter)
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Interact restart test must reach a player turn")
		game.queue_free()
		return
	var snake: BattleActor = _first_snake(battle)
	if snake == null:
		errors.append("Interact restart test must have a living Snake")
		game.queue_free()
		return

	_click_actor(game, sheriff)
	await process_frame
	await process_frame
	if not sounds.interact_is_playing():
		errors.append("Clicking Sheriff must play an interact sound")
	if click2.is_playing():
		errors.append("Clicking Sheriff must not play Click2")
	if GameClickSounds.playing_count() != 1:
		errors.append("Clicking Sheriff must play only one click sound")
	await _wait_seconds(0.20)
	var sheriff_mid: float = sounds.interact_playback_position()
	if sheriff_mid < 0.10:
		errors.append("Sheriff interact playback must advance after the first click")
	_click_actor(game, sheriff)
	await process_frame
	await process_frame
	if not sounds.interact_is_playing():
		errors.append("A second Sheriff click must play the interact sound again")
	if sounds.interact_playback_position() >= sheriff_mid:
		errors.append("A second Sheriff click must stop the current interact sound and restart it")
	if GameClickSounds.playing_count() != 1:
		errors.append("A second Sheriff click must play only one click sound")

	_click_actor(game, snake)
	await process_frame
	await process_frame
	if sounds.last_played_path() != "res://Assets/Audio/Snake-Interact.wav":
		errors.append("Clicking a Snake must play Snake-Interact.wav")
	if GameClickSounds.playing_count() != 1:
		errors.append("Clicking a Snake after Sheriff must play only the Snake interact sound")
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

	battle._return_from_inspect()
	await process_frame
	var attack_btn: BaseButton = battle.battle_ui.get_node_or_null("%AttackButton") as BaseButton
	if attack_btn == null:
		errors.append("Battle must keep the Attack button")
		game.queue_free()
		return
	_click_control(attack_btn)
	await process_frame
	await process_frame
	if not click2.is_playing():
		errors.append("Clicking Attack must play Click2")
	if sounds.interact_is_playing():
		errors.append("Click2 must stop a playing interact sound instead of layering")
	if GameClickSounds.playing_count() != 1:
		errors.append("Clicking Attack must play only Click2")
	if not music.is_playing():
		errors.append("Battle music must keep playing under click sounds")

	await _wait_seconds(0.20)
	var click2_mid: float = click2.playback_position()
	# Attack folded the ring away; the attack list's close button is the next battle button.
	_click_control(battle.battle_ui._move_list.find_child("CloseButton", true, false) as Control)
	await process_frame
	await process_frame
	if not click2.is_playing():
		errors.append("A second Attack click must play Click2 again")
	if click2.playback_position() >= click2_mid:
		errors.append("A second Attack click must stop Click2 and restart it")
	if GameClickSounds.playing_count() != 1:
		errors.append("A second Attack click must play only one click sound")

	_click_actor(game, sheriff)
	await process_frame
	await process_frame
	if not sounds.interact_is_playing():
		errors.append("Clicking Sheriff after Attack must play the interact sound")
	if click2.is_playing():
		errors.append("Sheriff interact must stop a playing Click2 instead of layering")
	if GameClickSounds.playing_count() != 1:
		errors.append("Clicking Sheriff after Attack must play only the interact sound")

	sounds.on_attack(sheriff)
	sounds.on_damage(snake, 1)
	await _wait_seconds(0.60)
	if sounds.combat_playing_count() < 2:
		errors.append("Damage and attack sounds must still be able to overlap")
	if not music.is_playing():
		errors.append("Battle music must keep playing under damage and attack sounds")
	if sounds.current_bus() != GameAudioSettings.SFX_BUS:
		errors.append("Interact sounds must stay on the Sound Effects bus")

	GameAudioSettings.set_sfx_volume(0.45)
	if absf(GameAudioSettings.bus_linear(GameAudioSettings.SFX_BUS) - 0.45) > 0.02:
		errors.append("Sound Effects slider must still change the Sound Effects bus")
	GameAudioSettings.set_muted(true)
	if not GameAudioSettings.is_master_muted():
		errors.append("Mute must still silence click and combat sounds")
	GameAudioSettings.set_muted(false)
	GameAudioSettings.set_sfx_volume(1.0)

	game.queue_free()
	await process_frame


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


func _click_actor(game: Node, actor: BattleActor) -> void:
	var camera: Camera2D = game.get_node_or_null("Camera2D") as Camera2D
	if camera == null or actor == null:
		return
	var viewport_size: Vector2 = root.get_visible_rect().size
	var screen: Vector2 = (actor.global_position - camera.get_screen_center_position()) * camera.zoom + viewport_size * 0.5
	_click_at(screen)


func _click_control(control: Control) -> void:
	if control == null:
		return
	var local := Rect2(Vector2.ZERO, control.size)
	if control is TextureButton:
		local = Rect2((control as TextureButton).texture_normal.get_image().get_used_rect())
	_click_at(control.get_global_transform_with_canvas() * local.get_center())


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
		print("INTERACT_CLICK_RESTART_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("INTERACT_CLICK_RESTART_TEST: " + e)
		quit(1)
