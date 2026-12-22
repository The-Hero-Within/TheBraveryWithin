extends SceneTree

## Headless defense/camera clash test — run:
## Godot --path . --headless -s res://Scripts/Dev/defense_camera_clash_test.gd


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
	await process_frame
	var bc: BattleController = game as BattleController
	if bc == null:
		errors.append("game.tscn root is not BattleController")
		_finish(errors)
		return

	bc.start_battle()
	await process_frame
	await create_timer(0.5).timeout

	var camera: Camera2D = game.get_node_or_null("Camera2D") as Camera2D
	var pan: BattleCameraPan = game.get_node_or_null("BattleCameraPan") as BattleCameraPan
	var defense: BattleDefenseMinigame = game.get_node_or_null("BattleDefenseMinigame") as BattleDefenseMinigame
	if camera == null or pan == null or defense == null:
		errors.append("Battle scene must keep camera, pan, and defense minigame nodes")
		_finish(errors)
		return

	defense.run()
	await process_frame
	await process_frame
	if not defense.visible or not pan.dodge_blocking:
		errors.append("Defense minigame must block camera panning while it is on screen")
	var locked: Vector2 = camera.position

	Input.action_press("move_right")
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	if camera.position.distance_to(locked) > 1.0 or camera.position.distance_to(Vector2(409, 247)) <= 1.0:
		errors.append("Holding D during the defense minigame must not pan the battle camera")

	Input.action_press("move_up")
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	if camera.position.distance_to(locked) > 1.0 or camera.position.distance_to(Vector2(409, 186)) <= 1.0:
		errors.append("Holding WD during the defense minigame must not pan to the W/D corner")

	Input.action_release("move_up")
	Input.action_release("move_right")
	await create_timer(1.6).timeout
	if defense.visible or pan.dodge_blocking:
		errors.append("Defense minigame must restore camera panning when it ends")

	Input.action_press("move_right")
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	if camera.position.distance_to(Vector2(409, 247)) > 1.0:
		errors.append("After the minigame, holding D must ease the camera to BattleCameraD")
	Input.action_release("move_right")
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	if camera.position.distance_to(Vector2(292, 228)) > 1.0:
		errors.append("After the minigame, releasing D must ease back to BattleCameraDefault")

	Input.action_press("move_right")
	await process_frame
	await create_timer(0.08).timeout
	var mid: Vector2 = camera.position
	defense.run()
	await process_frame
	await create_timer(0.4).timeout
	if camera.position.distance_to(mid) > 1.0:
		errors.append("An in-progress WASD pan must freeze while the defense minigame is on screen")
	if camera.position.distance_to(Vector2(409, 247)) <= 1.0:
		errors.append("A mid-pan camera must not finish easing to BattleCameraD during the defense minigame")
	Input.action_release("move_right")
	await create_timer(1.6).timeout
	if camera.position.distance_to(Vector2(292, 228)) > 1.0:
		errors.append("After a frozen pan, releasing D must ease back to BattleCameraDefault")

	game.queue_free()
	_finish(errors)


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("DEFENSE_CAMERA_CLASH_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("DEFENSE_CAMERA_CLASH_TEST: " + e)
		quit(1)
