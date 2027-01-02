extends SceneTree

## Plays the trail to the farm and the first snake fight: staging, "Fight!", the lessons, winning, losing.
## The first two fights never take Bravery, and this one has no status effects.
## Run: Godot --headless -s res://Scripts/Dev/farm_path_test.gd
## Add `-- --shots=/some/folder` without --headless to save pictures.

const BATTLE := "res://Scenes/FarmPathBattle.tscn"

var _errors: PackedStringArray = []
var _shots: String = ""
## Untyped: these scripts use an autoload, which doesn't exist yet when this one compiles.
var _battle
var _hint


func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	call_deferred("_run")


func _run() -> void:
	await _check_trail()
	await _check_fight(true)
	await _check_fight(false)
	for message in _errors:
		push_error("FARM_PATH_TEST: %s" % message)
	if _errors.is_empty():
		print("FARM_PATH_TEST: OK")
	quit(0 if _errors.is_empty() else 1)


func _check_trail() -> void:
	change_scene_to_file("res://Scenes/FarmPath.tscn")
	await scene_changed
	var trail: Node = current_scene
	var opening = trail.get_node("Opening")
	await create_timer(3.0).timeout
	await _shot("trail_walk")
	await _until_line(opening)
	await _shot("trail_line")
	opening.advance_cutscene()
	await _until_line(opening)
	_expect(trail.get_node("FarmersBoy/Sprite").animation == &"scared", "The boy must look scared")
	await _shot("trail_snake")
	opening.advance_cutscene()
	var boy: Node2D = trail.get_node("FarmersBoy")
	var sheriff: Node2D = trail.get_node("Sheriff")
	var deputy: Node2D = trail.get_node("Deputy")
	while not (opening._running_steps[0] is CutsceneFadeStep):
		await process_frame
	_expect_formation(sheriff.position, deputy.position, boy.position, trail.get_node("Snake").position)
	await _shot("trail_formation")
	await scene_changed
	_expect(current_scene.scene_file_path == BATTLE, "The trail must lead to the fight")


func _check_fight(win: bool) -> void:
	if not win:
		change_scene_to_file(BATTLE)
		await scene_changed
	_battle = current_scene
	_hint = _battle.get_node("BattleTutorial/Hint")
	var ui = _battle.battle_ui
	var boy = _battle.get_node("FarmersBoy")
	var banner: CanvasLayer = _battle.get_node("BattleTutorial/FightBanner")
	while banner.get_child_count() == 0:
		await process_frame
	_expect(not _hint.visible, "Hints must wait for Fight")
	_expect(_battle.player_actors.size() == 3 and _battle.enemy_actors.size() == 1, "It must be the Sheriff, Deputy and boy against one snake")
	_expect_formation(_battle.get_node("Sheriff").position, _battle.get_node("Deputy").position, boy.position, _battle.enemy_actors[0].position)
	await create_timer(0.8).timeout
	await _shot("fight_center")

	await _read("This is the enemy", "enemy")
	await _read("These are our teammates", "team")
	await _until_hint("Attack button", "press_attack")
	_expect(_battle.current_actor.name == &"Sheriff", "The Sheriff must go first")
	await _click(_middle(ui._attack_button))
	await _until_hint("attacks listed", "pick_attack")
	await _click(ui._move_list._lines.get_child(0).get_global_rect().position + Vector2(20, 8))
	await _until_hint("Select the snake", "pick_snake")
	# A hit this hard must still leave the snake for the rest of the lesson.
	_battle.enemy_actors[0].current_hp = 1
	await _click(_battle.enemy_actors[0].get_global_transform_with_canvas().origin)
	await _until_hint("minigame", "minigame")
	await create_timer(0.3).timeout
	_expect(not _battle._attack_minigame.shot_ring.is_running(), "The minigame must wait for its hint")
	await _click(Vector2(480, 200))
	await _until_hint("cross-hair", "crosshair")
	var ring: BattleShotRingMinigame = _battle._attack_minigame.shot_ring
	await create_timer(1.5).timeout
	_expect(ring.is_running(), "The cross-hair must stay frozen while its hint shows")
	await _click(Vector2(480, 400))
	_expect(ring.is_running() and _hint.visible, "Clicking elsewhere must not use up the frozen cross-hair")
	await _click(ring.get_global_transform_with_canvas().origin)
	_expect(not ring.is_running() and not _hint.visible, "Clicking the cross-hair must continue the fight")
	await _finish_attack()
	_expect(not _battle._combo_active, "The tutorial must not start combos")
	_expect(not _battle.wave_manager._encounter.terrors_enabled, "The tutorial snake must never be a Terror")
	_expect(not _battle._defense_minigame.should_trigger(_battle.player_actors[0], _battle.battle_logic, 0.0), "Dodging must wait for the cow fight")
	_expect(_battle.current_actor.name == &"Deputy", "The Deputy must attack next")
	_expect(not _battle.get_node("BattleBackgroundMusic").is_playing(), "The battle music is for Arcade mode only")
	await _attack()

	await _read("This is the character's Bravery", "bravery")
	_expect(_battle.current_actor == boy and boy.current_bp == 0, "The boy must be at 0 Bravery")
	_expect(boy.get_sprite().animation == &"scared", "The boy must look scared at 0 Bravery")
	_expect("Too Afraid" in boy.get_node("BattleStatusDisplay").shown_text(), "The boy must show Too Afraid at 0 Bravery")
	await _read("reaches 0", "zero_bravery")
	await _until_hint("Items button", "press_items")
	await _click(_middle(ui._attack_button))
	_expect(_battle.menu_mode == "main", "The boy must not be able to attack at 0 Bravery")
	await _click(_middle(ui._item_button))
	await _until_hint("Lamb Stuffie", "pick_stuffie")
	await _click(ui._item_list.line_for(0).get_global_rect().position + Vector2(20, 8))
	await _until_hint("Select Yes", "press_yes")
	_expect(paused, "The inventory must pause the game")
	await _click(_middle(ui._item_list.yes_button()))
	await _until_hint("select the Farmer's Boy", "pick_boy")
	_expect(boy.current_bp == 0 and not paused, "The stuffie must wait for its target")
	await _click(boy.get_global_transform_with_canvas().origin)
	await _until_hint("gained and lost", "")
	_expect(boy.current_bp == 15, "The stuffie must give 15 Bravery")
	_expect(not "Too Afraid" in boy.get_node("BattleStatusDisplay").shown_text(), "Bravery must end Too Afraid")
	await _read("gained and lost", "bravery_changes")
	await _read("settings menu", "bravery_settings")
	await process_frame
	_expect(not _hint.visible and _battle.menu_mode == "main", "The boy must be free to act after the lesson")
	await _shot("after_lesson")
	await _check_ending(win, boy)


func _check_ending(win: bool, boy) -> void:
	if win:
		while is_instance_valid(_battle) and current_scene == _battle and _battle.battle_active:
			if _battle.menu_mode == "main":
				await _attack()
			await process_frame
		var after = _battle.get_node("AfterSnake")
		var lines: PackedStringArray = []
		while current_scene == null or current_scene == _battle:
			for step in after._running_steps if is_instance_valid(after) else []:
				if step is CutsceneDialogueStep:
					lines.append(step.text)
					await _shot("after_snake_%d" % lines.size())
					after.advance_cutscene()
					break
			await process_frame
		_expect(lines == PackedStringArray(["Thank you... I really don't like snakes. They're just strange", "We'd better hurry."]), "The boy must thank them, then hurry them on: %s" % [lines])
		_expect(current_scene.name == &"Farm", "Winning must lead to the farm")
		return
	_battle.enemy_actors[0].current_hp = 60
	await _attack()
	# At 0 Bravery with nothing to use, the boy's turn must pass instead of getting stuck.
	while _battle.current_actor == boy:
		await process_frame
	while _battle.current_actor != boy and _battle.player_actors.has(boy):
		# Every frame, because a dodge gives him Bravery.
		boy.current_bp = 0
		if _battle.menu_mode == "main":
			_battle.enemy_actors[0].current_hp = 60
			await _attack()
		await process_frame
	while _battle.current_actor == boy:
		_expect(_battle.menu_mode == "busy", "A frozen turn must not open the menu")
		await process_frame
	var game_over = _battle.get_node("GameOverUI")
	while not game_over.visible:
		for actor in _battle.player_actors:
			actor.current_hp = mini(actor.current_hp, 1)
		if _battle.menu_mode == "main":
			_battle.enemy_actors[0].current_hp = 60
			await _attack()
		await process_frame
	game_over.retry_pressed.emit()
	await scene_changed
	_expect(current_scene.scene_file_path == BATTLE, "Retry must restart this fight, not arcade mode")


func _attack() -> void:
	while _battle.menu_mode != "main":
		await process_frame
	var attacker = _battle.current_actor
	_battle.use_move(attacker, _battle.enemy_actors[0], attacker.unit_data.moves[0], false)
	await _finish_attack()


func _finish_attack() -> void:
	var serial: int = _battle._turn_serial
	while is_instance_valid(_battle) and _battle.battle_active and _battle._turn_serial == serial:
		if _battle._attack_minigame.shot_ring.is_running():
			_battle._attack_minigame.shot_ring.complete_perfect()
		if _battle._minigame._running:
			_battle._minigame._resolve(false)
		await process_frame


## The ring buttons are only clickable on what they draw.
func _middle(control: Control) -> Vector2:
	var local := Rect2(Vector2.ZERO, control.size)
	if control is TextureButton:
		local = Rect2(control.texture_normal.get_image().get_used_rect())
	return control.get_global_transform_with_canvas() * local.get_center()


## A real click, so anything covering the button would fail the test.
func _click(at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = root.get_final_transform() * at
		event.global_position = event.position
		Input.warp_mouse(event.position)
		Input.parse_input_event(event)
		await process_frame
		await process_frame


func _until_hint(part: String, label: String) -> void:
	var deadline: int = Time.get_ticks_msec() + 15000
	while not (_hint.visible and part in _hint._text):
		if Time.get_ticks_msec() > deadline:
			push_error("FARM_PATH_TEST: never saw the hint about %s" % part)
			quit(1)
		await process_frame
	await process_frame
	if label != "":
		await _shot(label)


func _read(part: String, label: String) -> void:
	await _until_hint(part, label)
	await _click(Vector2(480, 200))


func _expect_formation(sheriff: Vector2, deputy: Vector2, boy: Vector2, snake: Vector2) -> void:
	_expect(sheriff.x > deputy.x + 40.0 and sheriff.x > boy.x + 40.0 and deputy.y < sheriff.y - 20.0 and boy.y > sheriff.y + 20.0, "They must form a > with the Sheriff at the point")
	_expect(snake.x > sheriff.x + 60.0, "The point must face the snake")


func _until_line(player) -> void:
	while not player._running_steps.any(func(step) -> bool: return step is CutsceneDialogueStep):
		await process_frame
	await process_frame


func _shot(label: String) -> void:
	if _shots == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shots, label])


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
