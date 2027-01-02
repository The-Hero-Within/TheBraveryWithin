extends SceneTree

## Plays the opening jail scene: the staging, every line, the way out, and skipping it.
## Run: Godot --headless -s res://Scripts/Dev/jail_opening_test.gd
## Add `-- --shots=/some/folder` without --headless to save pictures.

const LINES := [
	"My dad sent me. Says it's an emergency.",
	"What happened?",
	"Pops said you'd better just come see for yourself.",
	"Alright, we're comin'.",
]

var _errors: PackedStringArray = []
var _scene: Node
## Untyped: its script uses an autoload, which doesn't exist yet when this one compiles.
var _player
var _shots: String = ""


func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	call_deferred("_run")


func _run() -> void:
	await _check_played()
	await _check_skipped()
	for message in _errors:
		push_error("JAIL_OPENING_TEST: %s" % message)
	if _errors.is_empty():
		print("JAIL_OPENING_TEST: OK")
	quit(0 if _errors.is_empty() else 1)


func _check_played() -> void:
	await _open()
	var boy: Node2D = _scene.get_node("Actors/FarmersBoy")
	var boy_sprite: AnimatedSprite2D = boy.get_node("Sprite")
	var sheriff: Node2D = _scene.get_node("Actors/Sheriff")
	var deputy: Node2D = _scene.get_node("Actors/Deputy")
	_expect(boy.position.x > 320.0, "The boy must start off screen on the right")
	for actor in [sheriff, deputy]:
		_expect(actor.get_node("Sprite").animation == &"sit", "%s must start seated" % actor.name)
	await create_timer(1.4).timeout
	await _shot("seated")
	while boy.position.x > 250.0:
		await process_frame
	_expect(boy_sprite.animation == &"walk" and boy_sprite.flip_h, "The boy must run in facing left")
	await _shot("boy_runs_in")
	for index in LINES.size():
		while not _showing_line():
			await process_frame
		await process_frame
		_expect(_player._running_steps[0].text == LINES[index], "Line %d must be '%s'" % [index + 1, LINES[index]])
		await _shot("line_%d" % (index + 1))
		_player.advance_cutscene()
	_expect(sheriff.get_node("Sprite").animation == &"idle" and deputy.get_node("Sprite").animation == &"idle", "Both must stand up after the last line")
	await _shot("standing")
	while boy.position.x < 285.0:
		await process_frame
	_expect(boy.position.x > sheriff.position.x and sheriff.position.x > deputy.position.x, "The boy must lead, then the Sheriff, then the Deputy")
	await _shot("boy_leaves")
	while sheriff.position.x < 270.0:
		await process_frame
	await _shot("sheriff_leaves")
	while deputy.position.x < 349.0:
		await process_frame
	await _until_town()


func _check_skipped() -> void:
	await _open()
	await create_timer(1.0).timeout
	_player.skip_cutscene()
	await _until_town()


func _showing_line() -> bool:
	return not _player._running_steps.is_empty() and _player._running_steps[0] is CutsceneDialogueStep


func _open() -> void:
	change_scene_to_file("res://Scenes/Jail.tscn")
	await scene_changed
	_scene = current_scene
	_player = _scene.get_node("CutscenePlayer")
	await process_frame


func _until_town() -> void:
	await scene_changed
	_expect(current_scene.name == &"Town", "The scene must hand off to the town")


func _shot(label: String) -> void:
	if _shots == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shots, label])


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
