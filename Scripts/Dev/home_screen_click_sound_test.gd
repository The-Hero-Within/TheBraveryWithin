extends SceneTree

## Headless home-screen click sound test — run:
## Godot --path . --headless -s res://Scripts/Dev/home_screen_click_sound_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	var menu_scene: PackedScene = load("res://Scenes/MainMenu.tscn")
	if menu_scene == null:
		errors.append("Failed to load MainMenu.tscn")
		_finish(errors)
		return

	var menu: Node = menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame

	var click: HomeScreenClickSound = menu.get_node_or_null("HomeScreenClickSound") as HomeScreenClickSound
	var play_btn: BaseButton = menu.get_node_or_null("%PlayButton") as BaseButton
	var settings_btn: BaseButton = menu.get_node_or_null("%SettingsButton") as BaseButton
	var arcade_btn: BaseButton = menu.get_node_or_null("%ArcadeButton") as BaseButton
	if click == null or play_btn == null or settings_btn == null or arcade_btn == null:
		errors.append("MainMenu must keep the click sound and home-screen buttons")
		_finish(errors)
		return
	if click._player == null or click._player.stream == null:
		errors.append("Home screen click sound must load Click1.wav")
	if absf(click.volume_linear() - 0.65) > 0.01:
		errors.append("Home screen click sound must play at about 65 percent volume")

	_click_at(Vector2(20, 20))
	await process_frame
	await process_frame
	if click.is_playing():
		errors.append("Clicking empty home-screen space must not play the click sound")

	_click_control(play_btn)
	await process_frame
	await process_frame
	if click.is_playing():
		errors.append("Clicking the disabled Play button must not play the click sound")

	_click_control(settings_btn)
	await process_frame
	await process_frame
	if not click.is_playing():
		errors.append("Clicking an interactable home-screen button must play the click sound")
	await _wait_seconds(0.20)
	var mid_position: float = click.playback_position()
	if mid_position < 0.10:
		errors.append("Click sound playback must advance after a button click")

	var settings_menu: SettingsMenu = menu.get_node_or_null("SettingsMenu") as SettingsMenu
	if settings_menu != null:
		settings_menu.hide_menu()
		await process_frame
	_click_control(settings_btn)
	await process_frame
	await process_frame
	if not click.is_playing():
		errors.append("A second button click must play the click sound again")
	if click.playback_position() >= mid_position:
		errors.append("A second button click must stop the current sound and restart it")

	_click_at(Vector2(20, 20))
	await process_frame
	await process_frame
	if not click.is_playing():
		errors.append("An empty click must leave a playing click sound alone")

	menu.queue_free()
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
		print("HOME_SCREEN_CLICK_SOUND_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("HOME_SCREEN_CLICK_SOUND_TEST: " + e)
		quit(1)
