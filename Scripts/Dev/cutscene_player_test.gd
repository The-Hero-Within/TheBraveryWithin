extends SceneTree

## Checks the cutscene player on the free roam map and in the battle scene: every step, tap, hold,
## the handoffs, the control lock and the Settings pause. Cutscenes are built here, in code.
## Run: Godot --headless -s res://Scripts/Dev/cutscene_player_test.gd

const SAVE_PATH := "user://cutscene_player_test.tres"
const SOUND_PATH := "res://Assets/Audio/Click2.wav"

var _errors: PackedStringArray = []
var _scene: Node
## Untyped, and loaded when needed: its script uses an autoload, which doesn't exist yet when this one compiles.
var _player
var _finishes: Array[bool] = []
var _manager: Node


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_manager = root.get_node("CutsceneManager")
	await _check_free_roam_steps()
	await _check_order_and_together()
	await _check_tap()
	await _check_hold()
	await _check_lock()
	await _check_settings_pause()
	await _check_bad_data()
	await _check_scene_handoff(false)
	await _check_scene_handoff(true)
	await _check_battle_handoff_from_map()
	await _check_battle_scene(false)
	await _check_battle_scene(true)
	await _check_battle_camera()
	await _check_leave_while_playing()
	await _check_saved_data()
	_finish()


func _check_free_roam_steps() -> void:
	await _open_map()
	var hero: Node2D = _scene.get_node("Player")
	var sprite: AnimatedSprite2D = hero.get_node("Sprite")
	var start: Vector2 = hero.global_position
	for case in [[Vector2(-40, 5), &"walk_left"], [Vector2(40, 5), &"walk_right"], [Vector2(5, -40), &"walk_back"], [Vector2(5, 40), &"walk_front"]]:
		var goal: Vector2 = start + case[0]
		hero.global_position = start
		_play([_move(goal, 80.0), _wait(0.1)])
		await _seconds(0.2)
		_expect(sprite.animation == case[1] and sprite.is_playing(), "Walking by %s must play %s, got %s" % [case[0], case[1], sprite.animation])
		_expect(hero.global_position != start and hero.global_position != goal, "The actor must walk, not jump")
		while not _player._waiting_steps.is_empty():
			await process_frame
		_expect(hero.global_position == goal, "The actor must reach its point")
		await _until_finished()

	hero.global_position = start
	_play([_move(start + Vector2(80, 0), 80.0)])
	var began: int = Time.get_ticks_msec()
	await _until_finished()
	_expect(absf(_since(began) - 1.0) < 0.1, "80 px at 80 px/s must take 1 s, got %.2f" % _since(began))

	_play([_move(start, 0.0), _wait(0.2)])
	_expect(hero.global_position == start, "Speed 0 must place the actor at once")
	await _until_finished()

	for case in [[CutsceneActor.Facing.LEFT, &"walk_left"], [CutsceneActor.Facing.UP, &"walk_back"], [CutsceneActor.Facing.DOWN, &"walk_front"], [CutsceneActor.Facing.RIGHT, &"idle"]]:
		var face := CutsceneFaceStep.new()
		face.actor = ^"Player"
		face.direction = case[0]
		_play([face, _wait(0.1)])
		_expect(sprite.animation == case[1], "Facing %s must show %s, got %s" % [case[0], case[1], sprite.animation])
		_expect(sprite.is_playing() == (case[1] == &"idle"), "A standing actor must not walk on the spot")
		await _until_finished()

	var animation: CutsceneAnimationStep = _animation(^"Player", &"walk_left", 0.5)
	_play([animation, _wait(0.2)])
	await _seconds(0.3)
	_expect(sprite.animation == &"walk_left" and sprite.is_playing(), "An animation step must play its animation")
	await _seconds(0.3)
	_expect(sprite.animation == &"idle", "An animation step must go back to standing")
	await _until_finished()
	var frozen: CutsceneAnimationStep = _animation(^"Player", &"walk_left", 0.0)
	frozen.hold_last_frame = true
	_play([frozen, _wait(0.2)])
	began = Time.get_ticks_msec()
	while sprite.is_playing():
		await process_frame
	var once: float = sprite.sprite_frames.get_frame_count(&"walk_left") / sprite.sprite_frames.get_animation_speed(&"walk_left")
	_expect(absf(_since(began) - once) < 0.1, "0 seconds must play the animation once, %.2f s, got %.2f" % [once, _since(began)])
	_expect(sprite.frame == sprite.sprite_frames.get_frame_count(&"walk_left") - 1, "The last frame must stay")
	await _until_finished()

	var camera: Camera2D = _scene.get_node("Camera2D")
	var from: Vector2 = camera.global_position
	_play([_camera(from + Vector2(60, 0), 0.5), _wait(0.2)])
	await _seconds(0.25)
	_expect(camera.global_position.x > from.x + 5.0 and camera.global_position.x < from.x + 55.0, "The camera must pan, not jump")
	await _seconds(0.35)
	_expect(camera.global_position == from + Vector2(60, 0), "The camera must reach its point")
	await _until_finished()
	_play([_camera(from, 0.0), _wait(0.1)])
	_expect(camera.global_position == from, "A 0 second pan must cut")
	await _until_finished()

	_play([_fade(CutsceneFadeStep.Direction.TO_BLACK, 0.4), _wait(0.2), _fade(CutsceneFadeStep.Direction.FROM_BLACK, 0.4), _wait(0.1)])
	var cover: CutsceneFade = _player._stage.fade
	await _seconds(0.2)
	_expect(cover.darkness() > 0.2 and cover.darkness() < 0.8, "The fade must be gradual, got %.2f" % cover.darkness())
	await _seconds(0.3)
	_expect(cover.darkness() == 1.0, "The fade must reach black")
	await _seconds(0.54)
	_expect(cover.darkness() == 0.0 and not cover._cover.visible, "The fade must clear again")
	await _until_finished()
	await _seconds(0.1)
	_expect(not is_instance_valid(cover), "The cover must be removed after the cutscene")

	var sound := CutsceneSoundStep.new()
	sound.sound = load(SOUND_PATH)
	sound.wait_until_done = true
	_play([sound])
	var speaker: AudioStreamPlayer = _player._stage._sounds[0]
	_expect(speaker.playing and speaker.bus == GameAudioSettings.SFX_BUS, "A sound must play on the Sound Effects volume")
	began = Time.get_ticks_msec()
	await _until_finished()
	_expect(absf(_since(began) - sound.sound.get_length()) < 0.1, "The cutscene must wait for the sound")
	await _close()


func _check_order_and_together() -> void:
	await _open_map()
	var hero: Node2D = _scene.get_node("Player")
	var start: Vector2 = hero.global_position
	_play([_wait(0.3), _move(start + Vector2(40, 0), 80.0)])
	await _seconds(0.2)
	_expect(hero.global_position == start, "A step must wait for the one before it")
	await _until_finished()
	var together: CutsceneWaitStep = _wait(0.5)
	together.with_next = true
	hero.global_position = start
	_play([together, _move(start + Vector2(40, 0), 80.0)])
	var began: int = Time.get_ticks_msec()
	await _seconds(0.2)
	_expect(hero.global_position != start, "A step marked with_next must run together with the next one")
	await _until_finished()
	_expect(absf(_since(began) - 0.5) < 0.08, "Steps that run together must take as long as the longest")
	await _close()


func _check_tap() -> void:
	await _open_map()
	var hero: Node2D = _scene.get_node("Player")
	var goal: Vector2 = hero.global_position + Vector2(200, 0)
	_play([_move(goal, 40.0), _wait(5.0), _wait(5.0)])
	await _seconds(0.2)
	_click()
	await _frames()
	_expect(hero.global_position == goal and _player.is_playing(), "A click must finish the walk at its end point")
	_expect(_player._waiting_steps.size() == 1, "A click must advance one step")
	_key(true)
	_key(false)
	await _frames()
	_expect(_player.is_playing() and _player._waiting_steps.is_empty(), "Enter must advance one step")
	_click()
	await _frames()
	_expect(_finishes == [false], "Advancing past the last step must end the cutscene, got %s" % [_finishes])
	await _close()


func _check_hold() -> void:
	await _open_map()
	var hero: Node2D = _scene.get_node("Player")
	var camera: Camera2D = _scene.get_node("Camera2D")
	var goal: Vector2 = hero.global_position + Vector2(-120, 30)
	var sound := CutsceneSoundStep.new()
	sound.sound = load(SOUND_PATH)
	_play([_wait(9.0), _wait(9.0), sound, _move(goal, 20.0), _camera(goal, 9.0), _fade(CutsceneFadeStep.Direction.TO_BLACK, 9.0), _wait(9.0)])
	var ended_at: Array[Vector2] = []
	_player.finished.connect(func(_skipped: bool) -> void: ended_at.append(hero.global_position), CONNECT_ONE_SHOT)
	_key(true)
	var began: int = Time.get_ticks_msec()
	while _player.is_playing() and _since(began) < 2.0:
		await process_frame
	_key(false)
	_expect(_since(began) > 0.6 and _since(began) < 1.0, "A hold must skip after about 0.75 s, got %.2f" % _since(began))
	_expect(_finishes == [true], "A skip must finish once, got %s" % [_finishes])
	_expect(ended_at == [goal], "A skip must leave actors where the cutscene would have")
	_expect(_player.get_children().filter(func(child: Node) -> bool: return child is AudioStreamPlayer and not child.is_queued_for_deletion()).is_empty(), "A skip must not play the sounds")
	await _seconds(0.7)
	_expect(_player.get_child_count() == 0, "A cutscene that ends on black must not leave the screen black")
	await _close()


func _check_lock() -> void:
	await _open_map()
	var hero: Node2D = _scene.get_node("Player")
	var start: Vector2 = hero.global_position
	_key(true, KEY_D)
	_play([_wait(0.5)])
	await _seconds(0.3)
	_expect(hero.global_position == start, "The player must not move during a cutscene")
	await _until_finished()
	await _seconds(0.3)
	_expect(hero.global_position.x > start.x, "The player must be able to move after a cutscene")
	_key(false, KEY_D)
	await _close()


func _check_settings_pause() -> void:
	await _open_map()
	var settings: SettingsMenu = load("res://Scenes/SettingsMenu.tscn").instantiate()
	_scene.add_child(settings)
	var hero: Node2D = _scene.get_node("Player")
	_play([_move(hero.global_position + Vector2(200, 0), 80.0), _wait(0.5)])
	await _seconds(0.3)
	settings.show_menu()
	await _frames()
	var at: Vector2 = hero.global_position
	_click()
	_key(true)
	await create_timer(1.2).timeout
	_expect(hero.global_position == at and _player._waiting_steps.size() == 1, "A cutscene must freeze while Settings is open")
	_key(false)
	settings.hide_menu()
	await _frames()
	_expect(_player.is_playing() and hero.global_position.distance_to(at) < 10.0, "A cutscene must go on from where it stopped")
	await _until_finished()
	await _close()


func _check_bad_data() -> void:
	await _open_map()
	var nobody: CutsceneMoveStep = _move(Vector2.ZERO, 50.0)
	nobody.actor = ^"Nobody"
	_play([null, nobody, _animation(^"Player", &"no_such_animation", 1.0), _animation(^"Player", &"idle", 0.1)])
	await _until_finished()
	_expect(_finishes == [false], "Missing actors and animations must not stop a cutscene")
	_play([])
	_expect(not _player.is_playing() and _finishes == [false], "An empty cutscene must end at once")
	var handoff := CutsceneHandoff.new()
	handoff.kind = CutsceneHandoff.Kind.SCENE
	handoff.scene_path = "res://Scenes/NoSuchScene.tscn"
	_play([_fade(CutsceneFadeStep.Direction.TO_BLACK, 0.0)], handoff)
	await _seconds(0.7)
	_expect(not _scene._controls_locked and not _has_cover(), "A missing scene must not leave the player stuck on black")
	await _close()


func _check_scene_handoff(skip: bool) -> void:
	await _open_map()
	var handoff := CutsceneHandoff.new()
	handoff.kind = CutsceneHandoff.Kind.SCENE
	handoff.scene_path = "res://Scenes/MainMenu.tscn"
	_play([_wait(0.2), _fade(CutsceneFadeStep.Direction.TO_BLACK, 0.2)], handoff)
	if skip:
		_manager.skip_current_cutscene()
	else:
		await _until_finished()
	_expect(_has_cover(), "The black must carry over to the next scene")
	await _frames()
	_expect(_finishes == [skip] and current_scene != null and current_scene.scene_file_path == handoff.scene_path, "The cutscene must hand off to its scene, skipped %s" % skip)
	_expect(_manager.current_cutscene == null, "A finished cutscene must be unregistered")
	await _seconds(0.7)
	_expect(not _has_cover(), "The next scene must fade in from black")
	_scene = current_scene
	await _close()


func _check_battle_handoff_from_map() -> void:
	await _open_map()
	_play([_wait(9.0), _fade(CutsceneFadeStep.Direction.TO_BLACK, 1.0)], _battle_handoff())
	_manager.skip_current_cutscene()
	await _seconds(1.2)
	_expect(current_scene is BattleController, "A battle handoff from the map must open the battle scene")
	_scene = current_scene
	_expect_battle("From the map")
	_expect(not _has_cover(), "The battle must fade in from black")
	await _close()


func _check_battle_scene(skip: bool) -> void:
	await _open_battle_scene()
	var battle := _scene as BattleController
	var sheriff: BattleActor = battle.get_node("Sheriff")
	var snake: BattleActor = battle.get_node("Snake")
	var sprite: AnimatedSprite2D = sheriff.get_sprite()
	var spot: Vector2 = sheriff.global_position
	await _seconds(0.8)
	_expect(not battle.battle_active, "The battle must wait for the cutscene when auto_start is off")
	var left: CutsceneMoveStep = _move(spot - Vector2(40, 0), 80.0, ^"Sheriff")
	var right: CutsceneMoveStep = _move(spot, 80.0, ^"Sheriff")
	var snake_turns := CutsceneFaceStep.new()
	snake_turns.actor = ^"Snake"
	_play([left, right, _animation(^"Sheriff", &"SheriffDefeat", 0.3), _animation(^"Sheriff", &"SheriffShoot", 0.0), snake_turns, _move(spot - Vector2(20, 0), 80.0, ^"Sheriff")], _battle_handoff())
	await _seconds(0.25)
	_expect(sprite.animation == sheriff.get_walk_animation_name() and sprite.flip_h, "A party member walking left must be mirrored")
	_expect(sheriff.global_position.x < spot.x, "A battle actor must walk")
	if skip:
		_manager.skip_current_cutscene()
	else:
		await _seconds(0.5)
		_expect(not sprite.flip_h, "A party member walking right must not be mirrored")
		while not snake.get_sprite().flip_h and _player.is_playing():
			await process_frame
		_expect(snake.get_sprite().flip_h, "An enemy turned right must be mirrored")
		await _until_finished()
	_expect(not sprite.flip_h, "The battle must start with the party facing the enemies")
	_expect(_finishes == [skip], "The cutscene must finish once, skipped %s, got %s" % [skip, _finishes])
	await _frames()
	_expect_battle("In the battle scene, skipped %s" % skip)
	await _close()


func _check_battle_camera() -> void:
	await _open_battle_scene()
	var battle := _scene as BattleController
	battle.camera_rig.ease_to(battle.camera.position + Vector2(40, 0))
	_play([_camera(Vector2(99999, 99999), 0.3), _wait(0.5)])
	await _seconds(0.6)
	var corner: Vector2 = BattleArenaBounds.rect_from_scene(battle).end
	_expect(battle.camera.global_position.distance_to(corner) < 1.0, "The battle camera must stop at the arena's edge, got %s" % battle.camera.global_position)
	await _until_finished()
	_expect(not battle.battle_active, "A cutscene without a handoff must not start the battle")
	await _close()


func _check_leave_while_playing() -> void:
	await _open_map()
	_play([_fade(CutsceneFadeStep.Direction.TO_BLACK, 0.0), _wait(9.0)])
	await _close()
	_expect(_manager.current_cutscene == null and not _has_cover(), "Leaving the scene must end its cutscene")


func _check_saved_data() -> void:
	var data := CutsceneData.new()
	data.steps = [_move(Vector2(7, 8), 90.0), _camera(Vector2(1, 2), 0.5), _fade(CutsceneFadeStep.Direction.TO_BLACK, 0.1), _wait(0.1)]
	data.handoff = _battle_handoff()
	_expect(ResourceSaver.save(data, SAVE_PATH) == OK, "A cutscene must save as a resource")
	var loaded: CutsceneData = ResourceLoader.load(SAVE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as CutsceneData
	_expect(loaded != null and loaded.steps.size() == 4 and loaded.steps[0] is CutsceneMoveStep, "A saved cutscene must load with its steps")
	_expect(loaded.steps[0].point == Vector2(7, 8) and loaded.handoff.encounter.wave_1 != null, "A saved cutscene must keep its values")
	DirAccess.remove_absolute(SAVE_PATH)
	await _open_map()
	loaded.handoff = null
	for _time in 2:
		_finishes.clear()
		_player.play(loaded)
		await _until_finished()
		_expect(_finishes == [false] and _scene.get_node("Player").global_position.distance_to(Vector2(7, 8)) < 1.0, "The same cutscene must play again from the start")
		_scene.get_node("Player").global_position = Vector2(100, 100)
	await _close()


func _expect_battle(label: String) -> void:
	var battle := _scene as BattleController
	var ids: Array = battle.enemy_actors.map(func(enemy: BattleActor) -> String: return String(enemy.unit_data.id).to_lower())
	_expect(battle.battle_active and ids == ["coyote", "buzzard"], "%s: the battle must start once with its own enemies, got %s" % [label, ids])
	_expect(battle.wave_manager.current_wave_number == 1 and battle.player_actors.size() == 3, "%s: the battle must start cleanly" % label)


func _battle_handoff() -> CutsceneHandoff:
	var wave := BattleWaveData.new()
	wave.enemy_slot_1 = load("res://Scenes/BattleActors/CoyoteBattleActor.tscn")
	wave.enemy_slot_2 = load("res://Scenes/BattleActors/BuzzardBattleActor.tscn")
	var handoff := CutsceneHandoff.new()
	handoff.kind = CutsceneHandoff.Kind.BATTLE
	handoff.encounter = BattleEncounterData.new()
	handoff.encounter.wave_1 = wave
	return handoff


func _open_map() -> void:
	await _open(load("res://Scenes/FreeRoam.tscn").instantiate())


func _open_battle_scene() -> void:
	var battle: Node = load("res://Scenes/game.tscn").instantiate()
	battle.get_node("IntroSnakeCutscene").auto_start = false
	await _open(battle)


func _open(scene: Node) -> void:
	_scene = scene
	root.add_child(scene)
	current_scene = scene
	_player = load("res://Scripts/Cutscenes/CutscenePlayer.gd").new()
	scene.add_child(_player)
	_player.finished.connect(func(skipped: bool) -> void: _finishes.append(skipped))
	await _frames()


func _close() -> void:
	_scene.queue_free()
	await _frames()


func _play(steps: Array, handoff: CutsceneHandoff = null) -> void:
	var data := CutsceneData.new()
	data.steps.assign(steps)
	data.handoff = handoff
	_finishes.clear()
	_player.play(data)


func _move(to: Vector2, speed: float, actor: NodePath = ^"Player") -> CutsceneMoveStep:
	var step := CutsceneMoveStep.new()
	step.actor = actor
	step.point = to
	step.speed = speed
	return step


func _animation(actor: NodePath, animation: StringName, seconds: float) -> CutsceneAnimationStep:
	var step := CutsceneAnimationStep.new()
	step.actor = actor
	step.animation = animation
	step.seconds = seconds
	return step


func _wait(seconds: float) -> CutsceneWaitStep:
	var step := CutsceneWaitStep.new()
	step.seconds = seconds
	return step


func _camera(to: Vector2, seconds: float) -> CutsceneCameraStep:
	var step := CutsceneCameraStep.new()
	step.point = to
	step.seconds = seconds
	return step


func _fade(direction: CutsceneFadeStep.Direction, seconds: float) -> CutsceneFadeStep:
	var step := CutsceneFadeStep.new()
	step.direction = direction
	step.seconds = seconds
	return step


func _has_cover() -> bool:
	return root.find_children("*", "CanvasLayer", true, false).any(func(node: Node) -> bool: return node is CutsceneFade and not node.is_queued_for_deletion())


func _since(started: int) -> float:
	return float(Time.get_ticks_msec() - started) / 1000.0


func _seconds(seconds: float) -> void:
	await create_timer(seconds).timeout


func _frames() -> void:
	for _frame in 4:
		await process_frame


func _until_finished() -> void:
	while _finishes.is_empty():
		await process_frame


func _click() -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = Vector2(5, 5)
		event.global_position = event.position
		Input.parse_input_event(event)


func _key(pressed: bool, keycode: Key = KEY_ENTER) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)


func _finish() -> void:
	if _errors.is_empty():
		print("CUTSCENE_PLAYER_TEST: OK")
		quit(0)
		return
	for message in _errors:
		push_error("CUTSCENE_PLAYER_TEST: %s" % message)
	quit(1)
