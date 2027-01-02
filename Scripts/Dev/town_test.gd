extends SceneTree

## Plays the town scene: the preview, the boy leading off, then walking around and leaving.
## Run: Godot --headless -s res://Scripts/Dev/town_test.gd
## Add `-- --shots=/some/folder` without --headless to save pictures.

const WIDTH := 1600.0
## Where the front of every building meets the ground.
const FRONT := 256.0

var _errors: PackedStringArray = []
var _town: Node2D
var _player: CharacterBody2D
## Untyped: its script uses an autoload, which doesn't exist yet when this one compiles.
var _opening
var _shots: String = ""


func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	call_deferred("_run")


func _run() -> void:
	await _check_opening()
	await _check_edges()
	await _check_buildings()
	await _check_exit()
	await _open()
	await create_timer(0.5).timeout
	_opening.skip_cutscene()
	_check_ready_to_walk("After skipping")
	for message in _errors:
		push_error("TOWN_TEST: %s" % message)
	if _errors.is_empty():
		print("TOWN_TEST: OK")
	quit(0 if _errors.is_empty() else 1)


func _check_opening() -> void:
	await _open()
	var camera: Camera2D = _town.get_node("Camera2D")
	var boy: Node2D = _town.get_node("FarmersBoy")
	await create_timer(1.3).timeout
	_expect(camera.get_screen_center_position().x > 1200.0, "The preview must start at the far end of town")
	await _shot("preview_east")
	while camera.get_screen_center_position().x > 800.0:
		await process_frame
	await _shot("preview_middle")
	var start: Vector2 = boy.position
	while boy.position == start:
		await process_frame
	await create_timer(0.35).timeout
	await _shot("boy_in_doorway")
	while _player.position == start:
		await process_frame
	await create_timer(0.7).timeout
	await _shot("sheriff_in_doorway")
	while not _opening._running_steps[0] is CutsceneDialogueStep:
		await process_frame
	await process_frame
	await _shot("line")
	Input.action_press("move_right")
	var held: Vector2 = _player.position
	await create_timer(0.2).timeout
	_expect(_player.position == held, "The player must not move during the opening")
	Input.action_release("move_right")
	_opening.advance_cutscene()
	while boy.position.x < 550.0:
		await process_frame
	await _shot("boy_leaves")
	await _opening.finished
	await process_frame
	_check_ready_to_walk("After the opening")
	await _shot("player_control")


func _check_ready_to_walk(when: String) -> void:
	_expect(not _town._controls_locked, "%s the player must have control" % when)
	_expect(_player.position == Vector2(206, 312), "%s the Sheriff must be outside the jail" % when)
	for actor in ["FarmersBoy", "Deputy"]:
		_expect(_town.get_node(actor).position.x > WIDTH + 32.0, "%s %s must be gone" % [when, actor])


func _check_edges() -> void:
	await _walk(Vector2(206, 312), "move_left", 3.0)
	_expect(_player.position.x > 60.0, "The left side must be blocked")
	await _shot("left_blocked")
	await _walk(Vector2(1100, 330), "move_down", 1.0)
	_expect(_player.position.y < 360.0, "The bottom must be blocked")
	for x in [95, 312, 596, 874, 1142, 1250, 1500, 1590]:
		await _walk(Vector2(x, 300), "move_up", 1.2)
		_expect(_player.position.y > 240.0, "The top must be blocked at x %d" % x)


func _check_buildings() -> void:
	for building in _town.get_node("Buildings").get_children():
		await _walk(Vector2(building.position.x, FRONT + 25.0), "move_up", 1.0)
		_expect(_player.position.y >= FRONT, "%s must not let the player in" % building.name)
		await _shot("at_" + building.name)


func _check_exit() -> void:
	await _walk(Vector2(1500, 312), "move_right", 0.5)
	_expect(current_scene == _town and not _town._controls_locked, "Nothing may happen before the edge")
	await _shot("right_side")
	Input.action_press("move_right")
	await scene_changed
	Input.action_release("move_right")
	_expect(current_scene.name == &"FarmPath", "Walking off the right must lead to the farm trail")


func _walk(from: Vector2, action: String, seconds: float) -> void:
	_player.position = from
	Input.action_press(action)
	await create_timer(seconds).timeout
	Input.action_release(action)
	await physics_frame
	await physics_frame


func _open() -> void:
	change_scene_to_file("res://Scenes/Town.tscn")
	await scene_changed
	_town = current_scene
	_player = _town.get_node("Player")
	_opening = _town.get_node("Opening")


func _shot(label: String) -> void:
	if _shots == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shots, label])


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
