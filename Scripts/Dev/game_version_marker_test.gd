extends SceneTree

## Headless version marker test — run:
## Godot --path . --headless -s res://Scripts/Dev/game_version_marker_test.gd

const VERSION := preload("res://Scripts/UI/GameVersion.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	if VERSION.display_text() != "Pre-Alpha V 1.5":
		errors.append("This build must display Pre-Alpha V 1.5")
	if VERSION.format_blocks(1, 5, 0) != "1.5":
		errors.append("A last block of 0 must be left out")
	if VERSION.format_blocks(1, 5, 1) != "1.5.1" or VERSION.format_blocks(1, 5, 12) != "1.5.12":
		errors.append("A bug patch must show as the last block")
	if VERSION.format_blocks(2, 0, 0) != "2.0" or VERSION.format_blocks(2, 0, 3) != "2.0.3":
		errors.append("A middle block of 0 must still be shown")
	if VERSION.format_blocks(1, 1, 100) != "1.2":
		errors.append("A last block past 99 must roll to 0 and carry 1 to the middle block")
	if VERSION.format_blocks(1, 10, 0) != "2.0":
		errors.append("A middle block past 9 must roll to 0 and carry 1 to the first block")
	if VERSION.format_blocks(1, 9, 100) != "2.0":
		errors.append("A carry out of the last block must keep carrying into the first block")

	if root.get_node_or_null("GameVersionMarker") != null:
		errors.append("The version marker must not load as a gameplay autoload")

	var menu_scene: PackedScene = load("res://Scenes/MainMenu.tscn")
	if menu_scene == null:
		errors.append("Failed to load MainMenu.tscn")
		_finish(errors)
		return
	var menu: Node = menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame
	_check_menu_marker(menu, errors)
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
		if _find_version_marker(game) != null or _find_version_marker(root) != null:
			errors.append("The version marker must be absent during battle")
		if _scene_has_version_text(game) or _scene_has_version_text(root):
			errors.append("Battle must not show Pre-Alpha V 1.5")
		game.queue_free()
		await process_frame

	_finish(errors)


func _check_menu_marker(menu: Node, errors: PackedStringArray) -> void:
	var marker: Node = menu.get_node_or_null("GameVersionMarker")
	if marker == null:
		errors.append("The main menu must keep the version marker")
		return
	var label: Label = null
	if marker.has_method("marker_label"):
		label = marker.marker_label()
	if label == null:
		errors.append("The version marker must keep its label on the main menu")
		return
	if label.text != "Pre-Alpha V 1.5":
		errors.append("The main menu version marker must say Pre-Alpha V 1.5")
	if not label.visible:
		errors.append("The version marker must stay visible on the main menu")
	if label.label_settings == null or label.label_settings.font == null:
		errors.append("The version marker must use the Aseprite font")
	elif label.label_settings.font_color != Color("#b4947d"):
		errors.append("The version marker must use placeholder fill #b4947d")
	elif not label.modulate.is_equal_approx(Color.WHITE):
		errors.append("The version marker must keep the lighter 1.13.2 look with no grey modulate")
	elif label.label_settings.outline_size != 0:
		errors.append("The version marker must not cover the fill with an outline")
	elif label.label_settings.shadow_color != Color("#594235"):
		errors.append("The version marker must use placeholder shadow #594235")
	if label.global_position.x > 16.0:
		errors.append("The version marker must sit on the left of the main menu")

	var youtube: Control = menu.get_node_or_null("%YoutubeButton") as Control
	var discord: Control = menu.get_node_or_null("%DiscordButton") as Control
	if youtube == null or discord == null:
		errors.append("The main menu must keep the YouTube and Discord links")
		return
	var label_center_y: float = label.get_global_rect().get_center().y
	var youtube_center_y: float = youtube.get_global_rect().get_center().y
	var discord_center_y: float = discord.get_global_rect().get_center().y
	if absf(label_center_y - youtube_center_y) > 1.5:
		errors.append("The version marker must sit level with the YouTube link")
	if absf(label_center_y - discord_center_y) > 1.5:
		errors.append("The version marker must sit level with the Discord link")
	if absf(youtube_center_y - discord_center_y) > 1.5 and absf(label_center_y - ((youtube_center_y + discord_center_y) * 0.5)) > 1.5:
		errors.append("The version marker must sit even with the YouTube and Discord links")


func _find_version_marker(node: Node) -> Node:
	if node == null:
		return null
	if node.name == "GameVersionMarker" or node.name == "VersionLabel":
		return node
	for child in node.get_children():
		var found: Node = _find_version_marker(child)
		if found != null:
			return found
	return null


func _scene_has_version_text(node: Node) -> bool:
	if node == null:
		return false
	if node is Label and (node as Label).text == "Pre-Alpha V 1.5":
		return true
	for child in node.get_children():
		if _scene_has_version_text(child):
			return true
	return false


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("GAME_VERSION_MARKER_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("GAME_VERSION_MARKER_TEST: " + e)
		quit(1)
