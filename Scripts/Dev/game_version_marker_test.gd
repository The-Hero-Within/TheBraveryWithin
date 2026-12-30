extends SceneTree

## Headless version marker test — run:
## Godot --path . --headless -s res://Scripts/Dev/game_version_marker_test.gd

const VERSION := preload("res://Scripts/UI/GameVersion.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	if VERSION.display_text() != "Pre-Alpha V 1.13.0":
		errors.append("This build must display Pre-Alpha V 1.13.0")
	if VERSION.format_blocks(1, 13, 1) != "1.13.1":
		errors.append("A last-block bump must display 1.13.1")
	if VERSION.format_blocks(1, 23, 0) != "1.23.0":
		errors.append("A middle-block bump must display 1.23.0")
	if VERSION.format_block(0) != "0" or VERSION.format_block(1) != "1" or VERSION.format_block(13) != "13":
		errors.append("A version block must drop a leading zero unless the block is 00")
	if VERSION.format_blocks(1, 13, 100) != "1.14.0":
		errors.append("A last block past 99 must roll to 0 and carry 1 to the middle block")
	if VERSION.format_blocks(1, 100, 0) != "2.0.0":
		errors.append("A middle block past 99 must roll to 0 and carry 1 to the first block")

	var marker: Node = root.get_node_or_null("GameVersionMarker")
	if marker == null:
		errors.append("GameVersionMarker must load as an autoload")
		_finish(errors)
		return
	await process_frame
	await process_frame
	_check_marker(marker, "the boot screen", errors)

	var menu_scene: PackedScene = load("res://Scenes/MainMenu.tscn")
	if menu_scene == null:
		errors.append("Failed to load MainMenu.tscn")
	else:
		var menu: Node = menu_scene.instantiate()
		root.add_child(menu)
		await process_frame
		await process_frame
		_check_marker(marker, "the main menu", errors)
		menu.queue_free()
		await process_frame

	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
	else:
		var game: Node = game_scene.instantiate()
		root.add_child(game)
		await process_frame
		await process_frame
		_check_marker(marker, "battle", errors)
		var battle: BattleController = game as BattleController
		if battle != null and battle.battle_ui != null:
			battle.battle_ui.set_battle_hud_visible(true)
			battle.battle_ui.set_combat_chrome_visible(false)
			await process_frame
			_check_marker(marker, "battle with the HUD hidden", errors)
		game.queue_free()
		await process_frame

	_finish(errors)


func _check_marker(marker: Node, screen_name: String, errors: PackedStringArray) -> void:
	if marker == null or not is_instance_valid(marker):
		errors.append("The version marker must stay on " + screen_name)
		return
	var label: Label = null
	if marker.has_method("marker_label"):
		label = marker.marker_label()
	if label == null:
		errors.append("The version marker must keep its label on " + screen_name)
		return
	if label.text != "Pre-Alpha V 1.13.0":
		errors.append("The version marker on " + screen_name + " must say Pre-Alpha V 1.13.0")
	if not label.visible:
		errors.append("The version marker must stay visible on " + screen_name)
	if label.label_settings == null or label.label_settings.font == null:
		errors.append("The version marker must use the Aseprite font")
	elif label.label_settings.font_color != Color("#b4947d"):
		errors.append("The version marker must use placeholder fill #b4947d")
	elif label.label_settings.outline_color != Color("#4a2e22"):
		errors.append("The version marker must use placeholder outline #4a2e22")
	elif label.label_settings.shadow_color != Color("#594235"):
		errors.append("The version marker must use placeholder shadow #594235")
	var view_size: Vector2 = root.get_visible_rect().size
	if label.position.x > 12.0:
		errors.append("The version marker must sit on the left of " + screen_name)
	if label.position.y < view_size.y - 28.0:
		errors.append("The version marker must sit on the bottom of " + screen_name)
	if label.position.y + label.size.y > view_size.y + 1.0:
		errors.append("The version marker must stay on screen on " + screen_name)


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("GAME_VERSION_MARKER_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("GAME_VERSION_MARKER_TEST: " + e)
		quit(1)
