extends SceneTree

## Headless dodge prompt test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_dodge_prompt_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	if not is_equal_approx(BattleDefenseMinigame.WINDOW_SECONDS, 1.0):
		errors.append("Dodge prompt must give about 1 second to press the key")

	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		_finish(errors)
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	var battle: BattleController = game as BattleController
	var defense: BattleDefenseMinigame = game.get_node_or_null("BattleDefenseMinigame") as BattleDefenseMinigame
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	if battle == null or defense == null or sheriff == null:
		errors.append("Dodge prompt test must keep BattleController, defense minigame, and Sheriff")
		_finish(errors)
		return

	battle.start_battle()
	await process_frame
	await process_frame

	defense.run(sheriff)
	await process_frame
	await process_frame
	if not defense.visible:
		errors.append("Dodge prompt must appear above the dodging character")
	if defense.prompt_text() != "W" and defense.prompt_text() != "A" and defense.prompt_text() != "S" and defense.prompt_text() != "D":
		errors.append("Dodge prompt must show only the required WASD key")
	var prompt: Label = defense.prompt_label()
	if prompt == null or prompt.get_parent() != sheriff:
		errors.append("Dodge prompt must sit above the character who is dodging")
	elif prompt.position.y >= 0.0:
		errors.append("Dodge prompt must sit above the dodging character's head")
	if prompt != null and prompt.text.length() != 1:
		errors.append("Dodge prompt must not add extra words around the key")
	if prompt != null:
		var pulse: Color = prompt.modulate
		if pulse.r < 0.9 or pulse.g < 0.4 or pulse.b > 0.35:
			errors.append("Dodge key must pulse yellow or orange")

	var wrong: StringName = &"move_left" if defense._expected_action != &"move_left" else &"move_right"
	_press_action(wrong)
	await process_frame
	_release_action(wrong)
	var wrong_started: int = Time.get_ticks_msec()
	while defense.visible and float(Time.get_ticks_msec() - wrong_started) / 1000.0 < 0.4:
		await process_frame
	if defense.visible:
		errors.append("Pressing the wrong dodge key must close the prompt")
	if not defense.missed_key() or defense.timed_out():
		errors.append("Pressing the wrong dodge key must fail the same way as a timeout")
	await process_frame
	await process_frame
	await process_frame

	defense.run(sheriff)
	await process_frame
	await process_frame
	_press_action(defense._expected_action)
	await process_frame
	_release_action(defense._expected_action)
	var success_started: int = Time.get_ticks_msec()
	while defense.visible and float(Time.get_ticks_msec() - success_started) / 1000.0 < 0.4:
		await process_frame
	await process_frame
	await process_frame
	if defense.visible or defense.missed_key() or defense.timed_out():
		errors.append("Pressing the required dodge key must still succeed")

	game.queue_free()
	_finish(errors)


func _press_action(action: StringName) -> void:
	_hold_key(_key_for_action(action), true)


func _release_action(action: StringName) -> void:
	_hold_key(_key_for_action(action), false)


func _key_for_action(action: StringName) -> Key:
	if action == &"move_up":
		return KEY_W
	if action == &"move_left":
		return KEY_A
	if action == &"move_down":
		return KEY_S
	return KEY_D


func _hold_key(keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_DODGE_PROMPT_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_DODGE_PROMPT_TEST: " + e)
		quit(1)
