extends SceneTree

## Plays the farm: the Farmer's cutscene, the quest book lesson, walking right into the cows,
## and the start of the cow fight.
## Run: Godot --headless -s res://Scripts/Dev/farm_test.gd
## Add `-- --shots=/some/folder` without --headless to save pictures.

const LINES: PackedStringArray = [
	"Hurry... look at this.",
	"Mooooo",
	"What's wrong with them?",
	"I don't know, all I know is they have been acting aggressive.",
	"One even tried to bite me",
	"What're we even supposed to do?",
	"Well, can't leave em like this.",
	"Best do what we must.",
]

var _errors: PackedStringArray = []
var _shots: String = ""
## Untyped: these scripts use an autoload, which doesn't exist yet when this one compiles.
var _hint


func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	call_deferred("_run")


func _run() -> void:
	change_scene_to_file("res://Scenes/Farm.tscn")
	await scene_changed
	var farm = current_scene
	await _check_opening(farm)
	await _check_book(farm)
	await _check_walk(farm)
	await _check_fight()
	for message in _errors:
		push_error("FARM_TEST: %s" % message)
	if _errors.is_empty():
		print("FARM_TEST: OK")
	quit(0 if _errors.is_empty() else 1)


func _check_opening(farm) -> void:
	var opening = farm.get_node("Opening")
	var journal = farm.get_node("Journal")
	var hud_root: Control = farm.get_node("Hud/BattleUI")._hud_root
	var lines: PackedStringArray = []
	var furthest: float = 0.0
	_expect(not journal.visible and not hud_root.visible, "The book and the HUD must wait for the cutscene to end")
	while not opening.is_playing():
		await process_frame
	while opening.is_playing():
		furthest = maxf(furthest, farm.camera.global_position.x)
		for step in opening._running_steps:
			if step is CutsceneDialogueStep:
				lines.append(step.text)
				await _shot("farm_line_%d" % lines.size())
				opening.advance_cutscene()
				break
		await process_frame
	_expect(lines == LINES, "The cutscene's lines are wrong: %s" % [lines])
	_expect(furthest > 900.0, "The camera must pan right to the pasture")
	_expect(farm.get_node("Cow2/Sprite").animation == &"graze", "The cows must be grazing")
	_expect(farm.get_node("Player").position.distance_to(farm.get_node("Farmer").position) < 120.0, "Everyone must run to the Farmer")


func _check_book(farm) -> void:
	var hud = farm.get_node("Hud")
	var ui = hud.get_node("BattleUI")
	var journal = farm.get_node("Journal")
	var tutorial = farm.get_node("Tutorial")
	_hint = tutorial.get_node("Hint")
	await _read("joined your team", "farm_joined")
	_expect(hud.get_node("Party").get_child_count() == 4 and hud.get_node("Party/Farmer") != null, "The Farmer must be on the team")
	_expect(ui._hud_root.visible and journal.visible, "The HUD and the book must show after the cutscene")
	_expect(not ui._attack_button.visible, "There is no Attack button outside a fight")
	_expect(not ui._item_button.visible, "Items must stay hidden until the corner is hovered")
	await _until_hint("Click the book", "farm_book")
	# Walking does nothing until the quest is read.
	var start: Vector2 = farm.get_node("Player").position
	Input.action_press("move_right")
	await create_timer(0.3).timeout
	Input.action_release("move_right")
	_expect(farm.get_node("Player").position == start, "The Sheriff must wait until the quest is read")
	# Hovering the corner offers Items, and Items opens the leader's inventory.
	await _hover(Vector2(60, 480))
	_expect(hud.is_items_offered() and ui._item_button.visible, "Hovering the corner must show the Items button")
	await _shot("farm_items_offered")
	await _click(_middle(ui._item_button))
	_expect(ui._item_list.visible and ui._status_actor == hud.leader(), "Items must open the Sheriff's inventory")
	await _shot("farm_inventory")
	await _click(_middle(ui._item_list.find_child("CloseButton", true, false)))
	_expect(not ui._item_list.visible and not paused and ui._hud_root.visible, "Closing the inventory must go back to the game")
	await _hover(Vector2(600, 200))
	_expect(not hud.is_items_offered() and not ui._item_button.visible, "Items must hide again away from the corner")
	# Clicking a teammate opens that teammate's inventory.
	var deputy: Node2D = farm.get_node("Deputy")
	await _click(deputy.get_global_transform_with_canvas() * Vector2(0, -24))
	_expect(ui._item_list.visible and ui._status_actor == hud.get_node("Party/Deputy"), "Clicking the Deputy must open his inventory")
	await _shot("farm_deputy_inventory")
	await _click(_middle(journal.book_button()))
	_expect(not journal.is_open(), "The book must wait while an inventory is open")
	await _click(_middle(ui._item_list.find_child("CloseButton", true, false)))
	_expect(ui._status_actor == hud.leader(), "Closing a teammate's inventory must go back to the Sheriff")
	# The book.
	await _click(_middle(journal.book_button()))
	_expect(journal.is_open() and paused, "Clicking the book must open it and pause the game")
	await _until_hint("Select the quest", "farm_quests")
	var line: Control = journal.line_for(tutorial.quest)
	_expect(line != null and line.get_node("Caption").text == "Crazed Cows", "The quest must be called Crazed Cows")
	await _click(_middle(line))
	await _until_hint("Close the book", "farm_quest_read")
	var words: PackedStringArray = []
	for label in journal._detail.get_children():
		words.append(label.text)
	_expect(words == PackedStringArray(["Crazed Cows", "The cows have gone mad. Put a stop to it!"]), "The quest's page is wrong: %s" % [words])
	for tab in [1, 2, 0]:
		await _click(_middle(journal._tabs[tab]))
		if tab == 1:
			_expect(journal._list.get_child_count() == journal.information.size() and journal.information.size() > 0, "Tab 2 must list the tutorial information")
			await _click(_middle(journal._list.get_child(2)))
		await _shot("farm_tab_%d" % (tab + 1))
	await _click(_middle(journal.close_button()))
	_expect(not journal.is_open() and not paused, "Closing the book must go back to the game")
	await _read("Walk right", "farm_walk_hint")


func _check_walk(farm) -> void:
	var player: Node2D = farm.get_node("Player")
	var start: Vector2 = player.position
	for action in ["move_left", "move_up", "move_down"]:
		Input.action_press(action)
		await create_timer(0.25).timeout
		Input.action_release(action)
	_expect(player.position == start, "Only walking right may move the Sheriff")
	Input.action_press("move_right")
	await create_timer(0.4).timeout
	await _shot("farm_walking")
	var cows = farm.get_node("Cows")
	var deadline: int = Time.get_ticks_msec() + 8000
	while not cows.is_playing() and Time.get_ticks_msec() < deadline:
		await process_frame
	Input.action_release("move_right")
	_expect(cows.is_playing(), "Walking right must start the cows' cutscene")
	_expect(player.position.x > start.x and player.position.y == start.y, "The Sheriff must have walked straight right")
	await process_frame
	_expect(not farm.get_node("Journal").visible and not farm.get_node("Hud/BattleUI")._hud_root.visible, "The book and the HUD must go away for the cows")
	var lines: int = 0
	while current_scene == null or current_scene == farm:
		for step in cows._running_steps if is_instance_valid(cows) else []:
			if step is CutsceneDialogueStep:
				lines += 1
				_expect(farm.get_node("Cow1/Sprite").animation == &"huff", "The cows must huff and puff")
				await _shot("farm_cows_angry")
				cows.advance_cutscene()
				break
			if step is CutsceneFadeStep and _shots != "" and not has_meta("charged"):
				set_meta("charged", true)
				_expect(farm.get_node("Cow1/Sprite").animation == &"run", "The cows must run over")
				await _shot("farm_cows_charge")
		await process_frame
	_expect(lines == 1, "The cows must moo angrily once")
	_expect(current_scene.scene_file_path == "res://Scenes/FarmCowBattle.tscn", "The cows must start a fight")


func _check_fight() -> void:
	var battle = current_scene
	_hint = battle.get_node("BattleComboTutorial/Hint")
	var ui = battle.battle_ui
	var banner: CanvasLayer = battle.get_node("BattleComboTutorial/FightBanner")
	while banner.get_child_count() == 0:
		await process_frame
	var names: PackedStringArray = []
	for actor in battle.player_actors:
		names.append(actor.unit_data.display_name)
	_expect(names.size() == 3 and names.has("Farmer") and not names.has("Farmer's Boy"), "The Farmer joins and his boy stays behind: %s" % [names])
	_expect(battle.enemy_actors.size() == 2 and battle.enemy_actors[0].unit_data.display_name == "Crazed Cow", "It must be two crazed cows")
	_expect(battle.get_node_or_null("Journal") == null, "The quest book must be gone during a fight")
	_expect(battle.combos_enabled, "Combos must be on for this fight")
	_expect(not BattleStatusCatalog.effects_enabled and not BattleBravery.loss_enabled, "Status effects and Bravery loss must start off")
	var seen: Dictionary = {}
	for actor in battle.player_actors + battle.enemy_actors:
		_expect(not seen.has(actor.position), "Two fighters share a spot")
		seen[actor.position] = true
	await create_timer(0.8).timeout
	await _shot("cows_fight")
	await _read("That's a combo", "cows_combo")
	await _read("the combo ends", "")
	while battle.menu_mode != "main":
		await process_frame
	await process_frame
	_expect(ui._attack_button.visible, "The Attack button must be back")
	_expect(battle.current_actor.current_bp == battle.current_actor.unit_data.max_bp, "No Bravery may be lost in this fight")
	await _shot("cows_menu")
	# The cows outlast the test, so both lessons get their turn.
	for cow in battle.enemy_actors:
		cow.current_hp = 999
	var bravery: Array = battle.player_actors.map(func(actor) -> int: return actor.current_bp)
	_expect(not BattleStatusApply.apply(battle.enemy_actors[0], "bleeding", 3), "Status effects must wait for the Dazed lesson")
	var dodge = battle._defense_minigame
	_expect(battle._fan_shot_attack.first_shot_always_hits, "The chosen Fan The Hammer shot must not miss in this fight")
	# [cow hits that landed, who the latest one hit, how the taught dodge went]
	var seen_hits: Array = [0, null, null]
	battle.move_finished.connect(func(attacker, target, _move, result) -> void:
		if battle.enemy_actors.has(attacker) and result["landed_hit"]:
			seen_hits[0] += 1
			seen_hits[1] = target)
	battle.dodge_finished.connect(func(_target, dodged) -> void:
		if seen_hits[2] == null:
			seen_hits[2] = dodged)
	var lessons: Dictionary = {}
	var key_waited: float = 0.0
	var turns: int = 0
	while battle.battle_active and turns < 24 and not (lessons.has("Hover over") and turns >= 7):
		var serial: int = battle._turn_serial
		if battle.menu_mode == "main":
			var attacker = battle.current_actor
			if turns == 2:
				await _shot("cows_later")
			battle.use_move(attacker, battle.enemy_actors[0], attacker.unit_data.moves[0], false)
		while battle.battle_active and battle._turn_serial == serial:
			if battle._attack_minigame.shot_ring.is_running():
				battle._attack_minigame.shot_ring.complete_perfect()
			if battle._fan_shot_rings.is_running():
				battle._fan_shot_rings.complete_oldest_perfect()
			if battle._minigame._running:
				battle._minigame.complete_perfect()
			if dodge.teach_next and dodge._window_active:
				# The taught key waits well past the usual second.
				key_waited += process_frame_delta()
				if key_waited > 2.0:
					_expect(_hint.visible and "Press the key shown" in _hint._text, "The waiting key must be pointed out")
					await _shot("cows_dodge_key")
					await _press(dodge._expected_action)
			if _hint.visible and _hint.is_reading():
				for part in ["W, A, S or D", "Press that key", "Dazed", "red symbol", "Hover over"]:
					if part in _hint._text and not lessons.has(part):
						lessons[part] = true
						if part == "W, A, S or D":
							_expect(battle.enemy_actors.has(battle.current_actor), "Dodging is taught on a cow's turn")
							await _shot("cows_dodge")
						if part == "Dazed":
							_expect(seen_hits[1] != null and seen_hits[1].unit_data.id == "sheriff", "The cow hit that teaches Dazed must land on the Sheriff")
							_expect(BattleStatusCatalog.effects_enabled and seen_hits[1].has_status("dazed"), "The Sheriff must be Dazed, and status effects switched on")
							_expect(battle.enemy_target_override == null, "The cows must stop singling out the Sheriff once he is Dazed")
							await _shot("cows_dazed")
				await _click(Vector2(480, 200))
			await process_frame
		turns += 1
	for part in ["W, A, S or D", "Press that key", "Dazed", "red symbol", "Hover over"]:
		_expect(lessons.has(part), "Missing the lesson line about: %s" % part)
	_expect(seen_hits[2] == true, "Pressing the taught key must dodge the first cow attack")
	for index in range(battle.player_actors.size()):
		if index < bravery.size():
			_expect(battle.player_actors[index].current_bp >= bravery[index] or battle.player_actors[index].current_hp < battle.player_actors[index].unit_data.max_hp, "Bravery must not drain over time here")


func process_frame_delta() -> float:
	return root.get_process_delta_time()


func _press(action: StringName) -> void:
	for pressed in [true, false]:
		var event: InputEventKey = InputMap.action_get_events(action)[0].duplicate()
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame


## The ring buttons are only clickable on what they draw.
func _middle(control: Control) -> Vector2:
	var local := Rect2(Vector2.ZERO, control.size)
	if control is TextureButton:
		local = Rect2(control.texture_normal.get_image().get_used_rect())
	return control.get_global_transform_with_canvas() * local.get_center()


func _hover(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * at
	event.global_position = event.position
	Input.warp_mouse(event.position)
	Input.parse_input_event(event)
	await process_frame
	await process_frame
	await process_frame


## A real click, so anything covering the button would fail the test.
func _click(at: Vector2) -> void:
	await _hover(at)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = root.get_final_transform() * at
		event.global_position = event.position
		Input.parse_input_event(event)
		await process_frame
		await process_frame


func _until_hint(part: String, label: String) -> void:
	var deadline: int = Time.get_ticks_msec() + 15000
	while not (_hint.visible and part in _hint._text):
		if Time.get_ticks_msec() > deadline:
			push_error("FARM_TEST: never saw the hint about %s" % part)
			quit(1)
			return
		await process_frame
	await process_frame
	if label != "":
		await _shot(label)


func _read(part: String, label: String) -> void:
	await _until_hint(part, label)
	await _click(Vector2(480, 200))
	await process_frame


func _shot(label: String) -> void:
	if _shots == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shots, label])


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)
