extends SceneTree

## Headless combat background music test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_background_music_test.gd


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
	current_scene = game
	await process_frame
	await process_frame

	var battle: BattleController = game as BattleController
	var music: BattleBackgroundMusic = game.get_node_or_null("BattleBackgroundMusic") as BattleBackgroundMusic
	if battle == null or music == null:
		errors.append("game.tscn must keep BattleBackgroundMusic on the battle root")
		_finish(errors)
		return
	if music._player == null or music._player.stream == null:
		errors.append("Combat music must load Battle1.wav")
	if not music.is_looping():
		errors.append("Combat music must loop Battle1.wav")
	if music.is_playing():
		errors.append("Combat music must stay silent before the battle starts")

	battle.start_battle()
	await process_frame
	await process_frame
	if not music.is_playing():
		errors.append("Combat music must start when the battle starts")
	await _wait_seconds(0.20)
	var started_position: float = music.playback_position()
	if started_position < 0.10:
		errors.append("Combat music playback must advance after the battle starts")

	var length: float = music.stream_length()
	if length < 1.0:
		errors.append("Battle1.wav must have a usable length for loop verification")
	else:
		music.seek(maxf(length - 0.12, 0.0))
		await _wait_seconds(0.40)
		if not music.is_playing():
			errors.append("Combat music must keep playing after the track loops")
		if music.playback_position() > 1.0:
			errors.append("Combat music must wrap back to the start when the track loops")

	battle.handle_wave_won()
	await process_frame
	await process_frame
	if not music.is_playing():
		errors.append("Combat music must keep looping between arcade waves")
	battle.start_next_wave()
	await process_frame
	await process_frame
	if not music.is_playing():
		errors.append("Combat music must keep playing when the next wave starts")

	battle._end_battle_state()
	battle.battle_lost.emit()
	await process_frame
	await process_frame
	if music.is_playing():
		errors.append("Combat music must stop on game over")
	var game_over: GameOverUI = game.get_node_or_null("GameOverUI") as GameOverUI
	if game_over == null or not game_over.visible:
		errors.append("Game over must still show after combat music stops")

	game.queue_free()
	current_scene = null
	await process_frame
	await process_frame

	var leave_game: Node = game_scene.instantiate()
	root.add_child(leave_game)
	current_scene = leave_game
	await process_frame
	await process_frame
	var leave_battle: BattleController = leave_game as BattleController
	var leave_music: BattleBackgroundMusic = leave_game.get_node_or_null("BattleBackgroundMusic") as BattleBackgroundMusic
	if leave_battle == null or leave_music == null:
		errors.append("Leaving-battle check must reload BattleBackgroundMusic")
		_finish(errors)
		return
	leave_battle.start_battle()
	await process_frame
	await process_frame
	if not leave_music.is_playing():
		errors.append("Combat music must start again in a new battle")
	change_scene_to_file("res://Scenes/MainMenu.tscn")
	await process_frame
	await process_frame
	await process_frame
	if is_instance_valid(leave_music) and leave_music.is_playing():
		errors.append("Combat music must stop when leaving the battle")
	var menu: Node = current_scene
	if menu == null:
		menu = root.get_node_or_null("MainMenu")
	if menu == null:
		errors.append("Leaving the battle must reach the home screen")
	else:
		var click: HomeScreenClickSound = menu.get_node_or_null("HomeScreenClickSound") as HomeScreenClickSound
		var settings_btn: BaseButton = menu.get_node_or_null("%SettingsButton") as BaseButton
		if click == null or settings_btn == null:
			errors.append("Home screen must keep the click sound after leaving battle")
		else:
			_click_control(settings_btn)
			await process_frame
			await process_frame
			if not click.is_playing():
				errors.append("Home screen click sound must still play after leaving battle")
			var settings_menu: SettingsMenu = menu.get_node_or_null("SettingsMenu") as SettingsMenu
			if settings_menu != null:
				settings_menu.hide_menu()
				await process_frame
			_click_at(Vector2(20, 20))
			await process_frame
			await process_frame
			if not click.is_playing():
				errors.append("Empty home-screen clicks must still leave the click sound alone")

	_finish(errors)


func _click_control(control: Control) -> void:
	if control == null:
		return
	_click_at(control.get_global_rect().get_center())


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
		print("BATTLE_BACKGROUND_MUSIC_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_BACKGROUND_MUSIC_TEST: " + e)
		quit(1)
