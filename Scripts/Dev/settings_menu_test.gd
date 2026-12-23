extends SceneTree

## Headless settings menu test — run:
## Godot --path . --headless -s res://Scripts/Dev/settings_menu_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	_reset_audio_settings()
	await _check_home_settings(errors)
	_reset_audio_settings()
	await _check_battle_settings(errors)
	_reset_audio_settings()
	_finish(errors)


func _check_home_settings(errors: PackedStringArray) -> void:
	var menu_scene: PackedScene = load("res://Scenes/MainMenu.tscn")
	if menu_scene == null:
		errors.append("Failed to load MainMenu.tscn")
		return
	var menu: Node = menu_scene.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame

	var settings_btn: BaseButton = menu.get_node_or_null("%SettingsButton") as BaseButton
	var settings_menu: SettingsMenu = menu.get_node_or_null("SettingsMenu") as SettingsMenu
	if settings_btn == null or settings_menu == null:
		errors.append("Home screen must keep Settings and the settings menu")
		menu.queue_free()
		return

	_click_control(settings_btn)
	await process_frame
	await process_frame
	if not settings_menu.is_menu_visible():
		errors.append("Home Settings gear must open the settings menu")
		menu.queue_free()
		return

	_check_menu_controls(settings_menu, errors, true)
	await _check_mute_and_sliders(settings_menu, errors)

	var close_btn: BaseButton = settings_menu.get_node_or_null("%CloseButton") as BaseButton
	if close_btn == null:
		errors.append("Settings menu must keep Close")
	else:
		_click_control(close_btn)
		await process_frame
		await process_frame
		if settings_menu.is_menu_visible():
			errors.append("Close must hide the settings menu")

	settings_menu.show_menu()
	await process_frame
	var quit_btn: BaseButton = settings_menu.get_node_or_null("%MainMenuButton") as BaseButton
	if quit_btn == null:
		errors.append("Home settings menu must keep the exit button")
	elif quit_btn.text != "Quit":
		errors.append("Home settings must replace Main Menu with Quit")
	elif not settings_menu.uses_quit_button():
		errors.append("Home settings Quit must close the game")
	if quit_btn != null and quit_btn.text == "Main Menu":
		errors.append("Home settings must not keep the Main Menu button")

	if is_instance_valid(menu):
		menu.queue_free()
	current_scene = null
	await process_frame


func _check_battle_settings(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame

	var battle: BattleController = game as BattleController
	var music: BattleBackgroundMusic = game.get_node_or_null("BattleBackgroundMusic") as BattleBackgroundMusic
	var click2: Click2Sound = game.get_node_or_null("Click2Sound") as Click2Sound
	var settings_menu: SettingsMenu = game.get_node_or_null("SettingsMenu") as SettingsMenu
	if battle == null or music == null or click2 == null or settings_menu == null:
		errors.append("Battle must keep music, Click2, and the settings menu")
		game.queue_free()
		return

	battle.start_battle()
	await process_frame
	await process_frame
	if not music.is_playing():
		errors.append("Battle music must be playing before settings checks")
	if music._player == null or music._player.bus != GameAudioSettings.MUSIC_BUS:
		errors.append("Battle music must use the Music bus")
	if click2._player == null or click2._player.bus != GameAudioSettings.SFX_BUS:
		errors.append("Battle click sounds must use the Sound Effects bus")

	var settings_btn: BaseButton = battle.battle_ui.get_node_or_null("%SettingsButton") as BaseButton
	if settings_btn == null:
		errors.append("Battle must keep the Settings gear")
		game.queue_free()
		return
	_click_control(settings_btn)
	await process_frame
	await process_frame
	if not settings_menu.is_menu_visible():
		errors.append("Battle Settings gear must open the settings menu")
		game.queue_free()
		return

	_check_menu_controls(settings_menu, errors, false)
	await _check_mute_and_sliders(settings_menu, errors)
	if not music.is_playing():
		errors.append("Mute and sliders must leave battle music playing")

	var close_btn: BaseButton = settings_menu.get_node_or_null("%CloseButton") as BaseButton
	if close_btn != null:
		_click_control(close_btn)
		await process_frame
		await process_frame
		if settings_menu.is_menu_visible():
			errors.append("Battle settings Close must hide the menu")

	settings_menu.show_menu()
	await process_frame
	var main_menu_btn: BaseButton = settings_menu.get_node_or_null("%MainMenuButton") as BaseButton
	if main_menu_btn == null:
		errors.append("Battle settings menu must keep Main Menu")
		game.queue_free()
		return
	if main_menu_btn.text != "Main Menu":
		errors.append("Battle settings must keep the Main Menu button")
	if settings_menu.uses_quit_button():
		errors.append("Battle settings must not replace Main Menu with Quit")
	_click_control(main_menu_btn)
	await process_frame
	await process_frame
	await process_frame
	if current_scene == null or current_scene.scene_file_path != "res://Scenes/MainMenu.tscn":
		errors.append("Main Menu must return from battle to the home screen")
	if is_instance_valid(music) and music.is_playing():
		errors.append("Leaving battle through Main Menu must stop battle music")


func _check_menu_controls(settings_menu: SettingsMenu, errors: PackedStringArray, home_screen: bool) -> void:
	if settings_menu.get_node_or_null("%MuteCheck") == null:
		errors.append("Settings menu must keep Mute")
	if settings_menu.get_node_or_null("%MusicSlider") == null:
		errors.append("Settings menu must keep the Music slider")
	if settings_menu.get_node_or_null("%SfxSlider") == null:
		errors.append("Settings menu must keep the Sound Effects slider")
	if settings_menu.get_node_or_null("%AmbianceSlider") == null:
		errors.append("Settings menu must keep the Ambiance slider")
	if settings_menu.get_node_or_null("%CloseButton") == null:
		errors.append("Settings menu must keep Close")
	var exit_btn: BaseButton = settings_menu.get_node_or_null("%MainMenuButton") as BaseButton
	if exit_btn == null:
		errors.append("Settings menu must keep the exit button")
	elif home_screen and exit_btn.text != "Quit":
		errors.append("Home settings must show Quit")
	elif not home_screen and exit_btn.text != "Main Menu":
		errors.append("Battle settings must show Main Menu")
	var title: Label = settings_menu.get_node_or_null("%TitleLabel") as Label
	if title == null or title.label_settings == null or title.label_settings.font == null:
		errors.append("Settings labels must keep a readable font")
	elif not title.label_settings.font_color.is_equal_approx(Color("#ffffff")):
		errors.append("Settings labels must be white")


func _check_mute_and_sliders(settings_menu: SettingsMenu, errors: PackedStringArray) -> void:
	var mute_box: CheckBox = settings_menu.get_node_or_null("%MuteCheck") as CheckBox
	var music_slider: HSlider = settings_menu.get_node_or_null("%MusicSlider") as HSlider
	var sfx_slider: HSlider = settings_menu.get_node_or_null("%SfxSlider") as HSlider
	var ambiance_slider: HSlider = settings_menu.get_node_or_null("%AmbianceSlider") as HSlider
	if mute_box == null or music_slider == null or sfx_slider == null or ambiance_slider == null:
		return

	music_slider.value = 0.35
	sfx_slider.value = 0.50
	ambiance_slider.value = 0.25
	await process_frame
	if absf(GameAudioSettings.music_volume - 0.35) > 0.01:
		errors.append("Music slider must set Music volume")
	if absf(GameAudioSettings.bus_linear(GameAudioSettings.MUSIC_BUS) - 0.35) > 0.02:
		errors.append("Music slider must change the Music bus")
	if absf(GameAudioSettings.sfx_volume - 0.50) > 0.01:
		errors.append("Sound Effects slider must set Sound Effects volume")
	if absf(GameAudioSettings.bus_linear(GameAudioSettings.SFX_BUS) - 0.50) > 0.02:
		errors.append("Sound Effects slider must change the Sound Effects bus")
	if absf(GameAudioSettings.ambiance_volume - 0.25) > 0.01:
		errors.append("Ambiance slider must set Ambiance volume")
	if absf(GameAudioSettings.bus_linear(GameAudioSettings.AMBIANCE_BUS) - 0.25) > 0.02:
		errors.append("Ambiance slider must change the Ambiance bus")

	mute_box.button_pressed = true
	await process_frame
	if not GameAudioSettings.muted or not GameAudioSettings.is_master_muted():
		errors.append("Mute must silence all audio")
	if absf(GameAudioSettings.music_volume - 0.35) > 0.01 or absf(GameAudioSettings.sfx_volume - 0.50) > 0.01:
		errors.append("Mute must keep the slider values until it is unchecked")

	mute_box.button_pressed = false
	await process_frame
	if GameAudioSettings.muted or GameAudioSettings.is_master_muted():
		errors.append("Unchecking Mute must restore audio")
	if absf(GameAudioSettings.bus_linear(GameAudioSettings.MUSIC_BUS) - 0.35) > 0.02:
		errors.append("Unchecking Mute must restore the Music slider volume")
	if absf(GameAudioSettings.bus_linear(GameAudioSettings.SFX_BUS) - 0.50) > 0.02:
		errors.append("Unchecking Mute must restore the Sound Effects slider volume")
	if absf(GameAudioSettings.bus_linear(GameAudioSettings.AMBIANCE_BUS) - 0.25) > 0.02:
		errors.append("Unchecking Mute must restore the Ambiance slider volume")


func _reset_audio_settings() -> void:
	GameAudioSettings.set_muted(false)
	GameAudioSettings.set_music_volume(1.0)
	GameAudioSettings.set_sfx_volume(1.0)
	GameAudioSettings.set_ambiance_volume(1.0)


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


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("SETTINGS_MENU_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("SETTINGS_MENU_TEST: " + e)
		quit(1)
