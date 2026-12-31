extends SceneTree

## Live defense/camera clash test — run:
## Godot --path . --headless -s res://Scripts/Dev/defense_camera_clash_test.gd
## Drives a real enemy-turn dodge prompt. Direct defense.run() is not enough.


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

	if not await _wait_for_battle(bc):
		errors.append("Live dodge test must reach an active battle")
		_finish(errors)
		return

	var camera: Camera2D = game.get_node_or_null("Camera2D") as Camera2D
	var pan: BattleCameraPan = game.get_node_or_null("BattleCameraPan") as BattleCameraPan
	var defense: BattleDefenseMinigame = game.get_node_or_null("BattleDefenseMinigame") as BattleDefenseMinigame
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	var fan_rings: BattleFanShotRings = game.get_node_or_null("BattleFanShotRings") as BattleFanShotRings
	var speed: BattleAnimationSpeed = game.get_node_or_null("BattleAnimationSpeed") as BattleAnimationSpeed
	if camera == null or pan == null or defense == null or shot_ring == null or speed == null:
		errors.append("Battle scene must keep camera, pan, defense minigame, attack minigame, and animation speed")
		_finish(errors)
		return

	for actor in bc.player_actors:
		if actor != null and actor.unit_data != null:
			actor.unit_data.dodge_chance = 100.0
			actor.unit_data.accuracy = 1.0
	for enemy in bc.enemy_actors:
		if enemy != null and enemy.unit_data != null:
			enemy.unit_data.dodge_chance = 0.0

	var started: int = Time.get_ticks_msec()
	while _elapsed_seconds(started) < 25.0 and not defense.visible:
		if fan_rings != null and fan_rings.is_running():
			fan_rings.complete_oldest_perfect()
		elif shot_ring.is_running():
			shot_ring.complete_perfect()
		elif bc.current_actor != null and bc.player_actors.has(bc.current_actor) and bc.menu_mode == "main" and bc.enemy_actors.size() > 0:
			bc.use_move(bc.current_actor, bc.enemy_actors[0], bc.current_actor.unit_data.moves[0], false)
		await process_frame

	if not defense.visible:
		errors.append("Live enemy turn must open the WASD dodge prompt")
		_release_pan_keys()
		_finish(errors)
		return
	if not pan.dodge_blocking:
		errors.append("Live dodge prompt must block camera panning while it is on screen")
	if not speed.is_slowed():
		errors.append("Live dodge prompt must keep the 0.2 animation slowdown while the camera is frozen")

	var locked: Vector2 = camera.position
	var prompt_started: int = Time.get_ticks_msec()
	while defense.visible and _elapsed_seconds(prompt_started) < 0.2:
		await process_frame
	if camera.position.distance_to(locked) > 1.0:
		errors.append("The live dodge prompt must keep the battle camera frozen")

	if not defense.visible:
		errors.append("Live dodge prompt must stay open until the prompted key is pressed")
		_release_pan_keys()
		_finish(errors)
		return
	var dodge_key: Key = _key_for_action(defense._expected_action)
	var dodge_marker: Vector2 = _marker_for_action(defense._expected_action)
	var before_dodge: Vector2 = camera.position
	_hold_key(dodge_key, true)
	await _wait_seconds(0.2)
	if camera.position.distance_to(before_dodge) > 1.0 or camera.position.distance_to(dodge_marker) <= 2.0:
		errors.append("Pressing the prompted dodge key must not pan the battle camera")
	_hold_key(dodge_key, false)
	for actor in bc.player_actors:
		if actor != null and actor.unit_data != null:
			actor.unit_data.dodge_chance = 0.0
	var restore_started: int = Time.get_ticks_msec()
	while (defense.visible or pan.dodge_blocking) and _elapsed_seconds(restore_started) < 4.0:
		await process_frame
	if defense.visible or pan.dodge_blocking:
		errors.append("Live dodge prompt must restore camera panning when it ends")

	var settle_started: int = Time.get_ticks_msec()
	while _elapsed_seconds(settle_started) < 8.0:
		if bc.current_actor != null and bc.player_actors.has(bc.current_actor) and bc.menu_mode == "main":
			break
		await process_frame
	_hold_key(KEY_D, true)
	var pan_started: int = Time.get_ticks_msec()
	while camera.position.distance_to(Vector2(409, 247)) > 1.0 and _elapsed_seconds(pan_started) < 1.0:
		await process_frame
	if camera.position.distance_to(Vector2(409, 247)) > 1.0:
		errors.append("After the live dodge prompt, holding D must ease the camera to BattleCameraD")
	_hold_key(KEY_D, false)
	var home_started: int = Time.get_ticks_msec()
	var reached_home: bool = false
	while _elapsed_seconds(home_started) < 1.2:
		if camera.position.distance_to(Vector2(292, 228)) <= 2.0:
			reached_home = true
			break
		await process_frame
	if not reached_home:
		errors.append("After the live dodge prompt, releasing D must ease back to BattleCameraDefault")

	game.queue_free()
	_finish(errors)


func _wait_for_battle(bc: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while _elapsed_seconds(started) < 8.0:
		if bc.battle_active:
			return true
		await process_frame
	if not bc.battle_active:
		bc.start_battle()
		await process_frame
	return bc.battle_active


func _key_for_action(action: StringName) -> Key:
	if action == &"move_up":
		return KEY_W
	if action == &"move_left":
		return KEY_A
	if action == &"move_down":
		return KEY_S
	return KEY_D


func _marker_for_action(action: StringName) -> Vector2:
	if action == &"move_up":
		return Vector2(292, 186)
	if action == &"move_left":
		return Vector2(172, 251)
	if action == &"move_down":
		return Vector2(292, 303)
	return Vector2(409, 247)


func _corner_keys_avoiding(expected_action: StringName) -> Array[int]:
	if expected_action == &"move_up" or expected_action == &"move_right":
		return [KEY_A, KEY_S]
	if expected_action == &"move_left" or expected_action == &"move_down":
		return [KEY_W, KEY_D]
	return [KEY_W, KEY_A]


func _camera_at_any_corner(camera_position: Vector2) -> bool:
	return (
		camera_position.distance_to(Vector2(409, 186)) <= 2.0
		or camera_position.distance_to(Vector2(409, 303)) <= 2.0
		or camera_position.distance_to(Vector2(172, 186)) <= 2.0
		or camera_position.distance_to(Vector2(172, 303)) <= 2.0
	)


func _hold_key(keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)


func _release_pan_keys() -> void:
	_hold_key(KEY_W, false)
	_hold_key(KEY_A, false)
	_hold_key(KEY_S, false)
	_hold_key(KEY_D, false)


func _wait_seconds(seconds: float) -> void:
	var started: int = Time.get_ticks_msec()
	while _elapsed_seconds(started) < seconds:
		await process_frame


func _elapsed_seconds(started_msec: int) -> float:
	return float(Time.get_ticks_msec() - started_msec) / 1000.0


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("DEFENSE_CAMERA_CLASH_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("DEFENSE_CAMERA_CLASH_TEST: " + e)
		quit(1)
