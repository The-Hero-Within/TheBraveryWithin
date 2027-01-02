extends SceneTree

## Headless Click2 battle and settings test — run:
## Godot --path . --headless -s res://Scripts/Dev/click2_sound_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_home_and_settings(errors)
	await _check_battle_and_settings(errors)
	_finish(errors)


func _check_home_and_settings(errors: PackedStringArray) -> void:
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
	if home_click._player == null or home_click._player.stream == null:
		errors.append("Home screen must keep Click1.wav")
	if click2._player == null or click2._player.stream == null:
		errors.append("Settings menu must load Click2.wav")
	if absf(click2.volume_linear() - 0.65) > 0.01:
		errors.append("Click2 must play at about 65 percent volume")

	_click_control(settings_btn)
	await process_frame
	await process_frame
	if not home_click.is_playing():
		errors.append("Home Settings must keep playing Click1")
	if click2.is_playing():
		errors.append("Home Settings must not play Click2")
	if not settings_menu.is_menu_visible():
		errors.append("Home Settings must open the settings menu")

	var close_btn: BaseButton = settings_menu.get_node_or_null("%CloseButton") as BaseButton
	if close_btn == null:
		errors.append("Settings menu must keep a Close button")
		menu.queue_free()
		return

	_click_at(Vector2(20, 20))
	await process_frame
	await process_frame
	if click2.is_playing():
		errors.append("Clicking empty settings-menu space must not play Click2")

	_click_control(close_btn)
	await process_frame
	await process_frame
	if not click2.is_playing():
		errors.append("Clicking a settings-menu button must play Click2")
	if home_click.is_playing() and click2.is_playing() == false:
		errors.append("Settings-menu Close must play Click2")
	await _wait_seconds(0.20)
	var mid_position: float = click2.playback_position()
	if mid_position < 0.10:
		errors.append("Click2 playback must advance after a settings-menu click")

	settings_menu.show_menu()
	await process_frame
	_click_control(close_btn)
	await process_frame
	await process_frame
	if not click2.is_playing():
		errors.append("A second settings-menu click must play Click2 again")
	if click2.playback_position() >= mid_position:
		errors.append("A second settings-menu click must stop the current Click2 and restart it")

	menu.queue_free()
	await process_frame


func _check_battle_and_settings(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	var battle: BattleController = game as BattleController
	var click2: Click2Sound = game.get_node_or_null("Click2Sound") as Click2Sound
	var music: BattleBackgroundMusic = game.get_node_or_null("BattleBackgroundMusic") as BattleBackgroundMusic
	var settings_menu: SettingsMenu = game.get_node_or_null("SettingsMenu") as SettingsMenu
	if battle == null or click2 == null or music == null or settings_menu == null:
		errors.append("Battle must keep Click2, battle music, and the settings menu")
		game.queue_free()
		return
	if click2._player == null or click2._player.stream == null:
		errors.append("Battle must load Click2.wav")
	if absf(click2.volume_linear() - 0.65) > 0.01:
		errors.append("Battle Click2 must play at about 65 percent volume")

	battle.start_battle()
	await process_frame
	await process_frame
	if not music.is_playing():
		errors.append("Battle music must start with combat")
	if not await _wait_for_player_turn(battle):
		errors.append("Click2 battle test must reach a player turn")
		game.queue_free()
		return

	_click_at(Vector2(20, 20))
	await process_frame
	await process_frame
	if click2.is_playing():
		errors.append("Clicking empty battle space must not play Click2")

	var item_btn: BaseButton = battle.battle_ui.get_node_or_null("%ItemButton") as BaseButton
	if item_btn != null:
		_click_control(item_btn)
		await process_frame
		await process_frame
		if not click2.is_playing():
			errors.append("Clicking Items must play Click2")
		# The inventory pauses the game; close it and let the ring fold back out.
		battle._close_menu()
		await _wait_seconds(0.4)

	var attack_btn: BaseButton = battle.battle_ui.get_node_or_null("%AttackButton") as BaseButton
	if attack_btn == null:
		errors.append("Battle must keep the Attack button")
		game.queue_free()
		return
	_click_control(attack_btn)
	await process_frame
	await process_frame
	if not click2.is_playing():
		errors.append("Clicking a battle button must play Click2")
	if not music.is_playing():
		errors.append("Battle music must keep playing under Click2")
	await _wait_seconds(0.20)
	var mid_position: float = click2.playback_position()
	if mid_position < 0.10:
		errors.append("Click2 playback must advance after a battle click")

	# Attack folded the ring away; the attack list's close button is the next battle button.
	_click_control(battle.battle_ui._move_list.find_child("CloseButton", true, false) as Control)
	await process_frame
	await process_frame
	if not click2.is_playing():
		errors.append("A second battle click must play Click2 again")
	if click2.playback_position() >= mid_position:
		errors.append("A second battle click must stop the current Click2 and restart it")
	if not music.is_playing():
		errors.append("Battle music must keep playing after a second Click2")

	_click_at(Vector2(20, 20))
	await process_frame
	await process_frame
	if not click2.is_playing():
		errors.append("An empty battle click must leave a playing Click2 alone")

	var settings_btn: BaseButton = battle.battle_ui.get_node_or_null("%SettingsButton") as BaseButton
	if settings_btn == null:
		errors.append("Battle must keep the Settings button")
		game.queue_free()
		return
	_click_control(settings_btn)
	await process_frame
	await process_frame
	if not click2.is_playing():
		errors.append("Clicking battle Settings must play Click2")
	if not settings_menu.is_menu_visible():
		errors.append("Battle Settings must open the settings menu")
	if not music.is_playing():
		errors.append("Battle music must keep playing when Settings opens")

	var close_btn: BaseButton = settings_menu.get_node_or_null("%CloseButton") as BaseButton
	if close_btn == null:
		errors.append("Battle settings menu must keep a Close button")
		game.queue_free()
		return
	await _wait_seconds(0.20)
	var settings_mid: float = click2.playback_position()
	_click_control(close_btn)
	await process_frame
	await process_frame
	if not click2.is_playing():
		errors.append("Clicking a battle settings-menu button must play Click2")
	if click2.playback_position() >= settings_mid:
		errors.append("A settings-menu click must stop the current Click2 and restart it")
	if not music.is_playing():
		errors.append("Battle music must keep playing under a settings-menu Click2")

	game.queue_free()
	await process_frame


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor):
			return true
		await process_frame
	return false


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
		print("CLICK2_SOUND_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("CLICK2_SOUND_TEST: " + e)
		quit(1)
