extends SceneTree

## Headless "More to Come..." test — run:
## Godot --path . --headless -s res://Scripts/Dev/more_to_come_test.gd
## Pass -- --shot=/some/file.png (without --headless) to save a picture of the screen.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	var cow_fight: String = FileAccess.get_file_as_string("res://Scenes/FarmCowBattle.tscn")
	if not cow_fight.contains("next_scene_path = \"res://Scenes/MoreToCome.tscn\""):
		errors.append("Winning the last fight of the story so far must lead to More to Come")

	change_scene_to_file("res://Scenes/MoreToCome.tscn")
	await process_frame
	await process_frame
	var screen: MoreToCome = current_scene as MoreToCome
	if screen == null:
		errors.append("MoreToCome.tscn must open the More to Come screen")
		_finish(errors)
		return
	if screen.message_text() != "More to Come...":
		errors.append("The screen must say More to Come...")
	var black: ColorRect = screen.get_child(0) as ColorRect
	if black == null or black.color != Color.BLACK or black.size != screen.get_viewport_rect().size:
		errors.append("The message must sit on a fully black screen")
	var label: Label = screen.get_node("Message")
	var middle: Vector2 = label.position + label.get_minimum_size() * label.scale / 2.0
	if middle.distance_to(screen.get_viewport_rect().size / 2.0) > 2.0:
		errors.append("The message must be centered")

	# It must stay long enough to read, then go to the main menu by itself.
	var started: int = Time.get_ticks_msec()
	while current_scene == screen and Time.get_ticks_msec() - started < 2000:
		await process_frame
	if current_scene != screen:
		errors.append("The message must stay up for at least two seconds")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shot="):
			root.get_texture().get_image().save_png(argument.trim_prefix("--shot="))
	while (current_scene == null or current_scene.scene_file_path != "res://Scenes/MainMenu.tscn") and Time.get_ticks_msec() - started < 8000:
		await process_frame
	if current_scene == null or current_scene.scene_file_path != "res://Scenes/MainMenu.tscn":
		errors.append("The message must lead back to the main menu")

	# A key press skips ahead once the message is fully shown.
	change_scene_to_file("res://Scenes/MoreToCome.tscn")
	await process_frame
	await process_frame
	screen = current_scene as MoreToCome
	started = Time.get_ticks_msec()
	while screen != null and screen.get_node("Message").modulate.a < 1.0 and Time.get_ticks_msec() - started < 3000:
		await process_frame
	var press := InputEventKey.new()
	press.keycode = KEY_SPACE
	press.pressed = true
	root.push_input(press)
	for _i in range(5):
		await process_frame
	if current_scene == null or current_scene.scene_file_path != "res://Scenes/MainMenu.tscn":
		errors.append("Pressing a key must skip to the main menu")
	_finish(errors)


func _finish(errors: PackedStringArray) -> void:
	for message in errors:
		push_error("MORE_TO_COME_TEST: %s" % message)
	if errors.is_empty():
		print("MORE_TO_COME_TEST: PASS")
	quit(1 if not errors.is_empty() else 0)
