extends SceneTree

## Headless white settings and game over text test — run:
## Godot --path . --headless -s res://Scripts/Dev/settings_game_over_white_text_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_home_settings(errors)
	await _check_battle_settings_and_game_over(errors)
	_finish(errors)


func _check_home_settings(errors: PackedStringArray) -> void:
	var menu_scene: PackedScene = load("res://Scenes/MainMenu.tscn")
	if menu_scene == null:
		errors.append("Failed to load MainMenu.tscn")
		return
	var menu: Node = menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame

	var settings_menu: SettingsMenu = menu.get_node_or_null("SettingsMenu") as SettingsMenu
	var settings_btn: BaseButton = menu.get_node_or_null("%SettingsButton") as BaseButton
	if settings_menu == null or settings_btn == null:
		errors.append("Home screen must keep Settings")
		menu.queue_free()
		return
	settings_btn.emit_signal("pressed")
	await process_frame
	if not settings_menu.is_menu_visible():
		errors.append("Home Settings must open the settings menu")
	_check_settings_text(settings_menu, errors, "Home settings", true)
	menu.queue_free()
	await process_frame


func _check_battle_settings_and_game_over(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	var battle: BattleController = game as BattleController
	var settings_menu: SettingsMenu = game.get_node_or_null("SettingsMenu") as SettingsMenu
	var game_over: GameOverUI = game.get_node_or_null("GameOverUI") as GameOverUI
	if battle == null or settings_menu == null or game_over == null:
		errors.append("Battle must keep Settings and Game Over")
		game.queue_free()
		return

	battle.start_battle()
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("White text test must reach a player turn")
		game.queue_free()
		return

	var attack_btn: BaseButton = battle.battle_ui.get_node_or_null("%AttackButton") as BaseButton
	var attack_color: Color = Color(0, 0, 0, 0)
	if attack_btn != null:
		attack_color = attack_btn.get_theme_color(&"font_color")

	var settings_btn: BaseButton = battle.battle_ui.get_node_or_null("%SettingsButton") as BaseButton
	if settings_btn == null:
		errors.append("Battle must keep the Settings button")
		game.queue_free()
		return
	settings_btn.emit_signal("pressed")
	await process_frame
	if not settings_menu.is_menu_visible():
		errors.append("Battle Settings must open the settings menu")
	_check_settings_text(settings_menu, errors, "Battle settings", false)

	if attack_btn != null and attack_btn.get_theme_color(&"font_color").is_equal_approx(Color("#ffffff")) and not attack_color.is_equal_approx(Color("#ffffff")):
		errors.append("Battle Attack text must stay unchanged")
	if attack_btn != null and not attack_btn.get_theme_color(&"font_color").is_equal_approx(attack_color):
		errors.append("Battle Attack text must stay unchanged")

	game_over.show_game_over(2)
	await process_frame
	if not game_over.visible:
		errors.append("Game Over must show")
	_check_white_label(game_over.get_node_or_null("CenterContainer/Panel/Margin/VBox/TitleLabel") as Label, errors, "Game Over title")
	_check_white_label(game_over.get_node_or_null("CenterContainer/Panel/Margin/VBox/WavesLabel") as Label, errors, "Game Over waves")
	_check_white_button(game_over.get_node_or_null("CenterContainer/Panel/Margin/VBox/ButtonRow/RetryButton") as BaseButton, errors, "Game Over Retry")
	_check_white_button(game_over.get_node_or_null("CenterContainer/Panel/Margin/VBox/ButtonRow/MainMenuButton") as BaseButton, errors, "Game Over Main Menu")

	game.queue_free()
	await process_frame


func _check_settings_text(settings_menu: SettingsMenu, errors: PackedStringArray, prefix: String, home_screen: bool) -> void:
	_check_white_label(settings_menu.get_node_or_null("%TitleLabel") as Label, errors, prefix + " title")
	_check_white_label(settings_menu.get_node_or_null("%MusicLabel") as Label, errors, prefix + " Music")
	_check_white_label(settings_menu.get_node_or_null("%SfxLabel") as Label, errors, prefix + " Sound Effects")
	_check_white_label(settings_menu.get_node_or_null("%AmbianceLabel") as Label, errors, prefix + " Ambiance")
	_check_white_button(settings_menu.get_node_or_null("%MuteCheck") as BaseButton, errors, prefix + " Mute")
	_check_white_button(settings_menu.get_node_or_null("%CloseButton") as BaseButton, errors, prefix + " Close")
	var exit_label: String = "Quit" if home_screen else "Main Menu"
	_check_white_button(settings_menu.get_node_or_null("%MainMenuButton") as BaseButton, errors, prefix + " " + exit_label)


func _check_white_label(label: Label, errors: PackedStringArray, name: String) -> void:
	if label == null:
		errors.append(name + " must exist")
		return
	var color: Color = label.get_theme_color(&"font_color")
	if label.label_settings != null:
		color = label.label_settings.font_color
	if not color.is_equal_approx(Color("#ffffff")):
		errors.append(name + " must be white")


func _check_white_button(button: BaseButton, errors: PackedStringArray, name: String) -> void:
	if button == null:
		errors.append(name + " must exist")
		return
	if not button.get_theme_color(&"font_color").is_equal_approx(Color("#ffffff")):
		errors.append(name + " must be white")
	if not button.get_theme_color(&"font_hover_color").is_equal_approx(Color("#ffffff")):
		errors.append(name + " hover text must be white")
	if not button.get_theme_color(&"font_pressed_color").is_equal_approx(Color("#ffffff")):
		errors.append(name + " pressed text must be white")


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor):
			return true
		await process_frame
	return false


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("SETTINGS_GAME_OVER_WHITE_TEXT_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("SETTINGS_GAME_OVER_WHITE_TEXT_TEST: " + e)
		quit(1)
