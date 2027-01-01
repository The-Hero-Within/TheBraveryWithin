extends SceneTree

## Headless Settings pause test — run:
## Godot --path . --headless -s res://Scripts/Dev/settings_pause_test.gd
##
## Opens Settings in the middle of each battle moment with a real click, sends
## clicks and keys at it, waits longer than the moment lasts, then closes it.
## Moves are built here so the result does not depend on any character's kit.

const HOLD_SECONDS := 1.6
const SAFE_HP := 100000

var _errors: PackedStringArray = []
var _battle: BattleController
var _settings: SettingsMenu


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await _check_move_selection()
	await _check_target_selection()
	await _check_circle()
	await _check_fan()
	await _check_timing_bar()
	await _check_dodge_prompt()
	await _check_enemy_turn()
	await _check_combo()
	await _check_wave_walk_in()
	await _check_shop()
	await _check_free_roam()
	await _check_home_screen()
	await _check_main_menu_exit()
	_finish()


func _check_move_selection() -> void:
	await _open_battle([_move("timing_bar")])
	await _begin_player_turn()
	_battle._on_attack_pressed()
	await _settle()
	await _pause_and_compare("Move selection")
	_expect(_battle.menu_mode == "moves", "Move selection must still be open after Settings closes")
	_expect(_battle.battle_ui.listed_move_texts().size() == 1, "The move list must survive Settings")
	await _close_battle()


func _check_target_selection() -> void:
	await _open_battle([_move("timing_bar")])
	await _begin_player_turn()
	_battle._on_attack_pressed()
	_battle.battle_ui.click_listed_move(0)
	await create_timer(UILayoutConstants.BATTLE_CAMERA_EASE_SECONDS + 0.1).timeout
	_battle.enemy_actors[0].global_position = _world_at(_close_center())
	await _pause_and_compare("Target selection", _battle.enemy_actors[0].global_position)
	await _settle()
	_expect(_battle.menu_mode == "targeting", "The click that closes Settings must not choose a target")
	_click_at(_close_center())
	await _settle()
	_expect(_battle.menu_mode == "busy", "A click on a target after Settings closes must attack it")
	await _close_battle()


func _check_circle() -> void:
	await _open_battle([_move("shot_ring")])
	await _begin_player_turn()
	var actor: BattleActor = _battle.current_actor
	_attack_now(0)
	var ring: BattleShotRingMinigame = null
	while ring == null or not ring.is_running():
		await process_frame
		ring = _battle._attack_minigame.shot_ring
	ring.global_position = _world_at(_close_center())
	await create_timer(0.3).timeout
	await _pause_and_compare("Circle minigame", ring.global_position)
	_expect(ring.is_running(), "The click that closes Settings must not count as a circle click")
	_click_at(_close_center())
	await _settle()
	_expect(not ring.is_running(), "The circle must accept a click once Settings is closed")
	await _expect_one_turn("Circle minigame", actor)
	await _close_battle()


func _check_fan() -> void:
	var fan: BattleMoveData = _move("shot_ring")
	fan.shot_ring_count = 3
	fan.shot_ring_interval = 0.3
	await _open_battle([fan])
	await _begin_player_turn()
	var actor: BattleActor = _battle.current_actor
	_attack_now(0)
	var rings: BattleFanShotRings = _battle._fan_shot_rings
	while rings.spawned_count() < 2:
		await process_frame
	rings.ring_at(0).global_position = _world_at(_close_center())
	await _pause_and_compare("Several circles", rings.ring_at(0).global_position)
	_expect(rings.resolved_count() == 0, "Closing Settings must not use up a circle")
	_expect(rings.spawned_count() == 2, "No circle may appear while Settings is open")
	for shot in range(3):
		while rings.spawned_count() <= shot:
			await process_frame
		rings.ring_at(shot).complete_perfect()
	for shot in range(3):
		_expect(rings.result_at(shot).get("grade", "") == "perfect", "Circle %d must still be playable after Settings" % (shot + 1))
	await _expect_one_turn("Several circles", actor)
	await _close_battle()


func _check_timing_bar() -> void:
	await _open_battle([_move("timing_bar")])
	await _begin_player_turn()
	var actor: BattleActor = _battle.current_actor
	_attack_now(0)
	while not _battle._minigame._running:
		await process_frame
	await create_timer(0.4).timeout
	_expect(_settings.layer > _battle._minigame.layer, "Settings must draw above the timing bar")
	await _pause_and_compare("Timing bar", Vector2.ZERO, BattleMinigameTiming.COMPLETE_SECONDS + 0.4)
	_expect(_battle._minigame._running, "The timing bar must still be running after Settings closes")
	_tap(KEY_SPACE)
	await _settle()
	_expect(not _battle._minigame._running, "Space must stop the timing bar once Settings is closed")
	await _expect_one_turn("Timing bar", actor)
	await _close_battle()


func _check_dodge_prompt() -> void:
	await _open_battle([_move("timing_bar")])
	_set_party_dodge(100.0)
	await _begin_enemy_turn()
	var dodge: BattleDefenseMinigame = _battle._defense_minigame
	while not dodge._window_active:
		await process_frame
	await create_timer(0.4).timeout
	await _pause_and_compare("Dodge prompt")
	_expect(dodge._window_active, "The dodge prompt must still be open after Settings closes")
	var hp: int = _party_hp()
	_tap(_dodge_key(dodge._expected_action))
	while dodge._window_active:
		await process_frame
	_expect(dodge._succeeded and not dodge.timed_out(), "The dodge key must still work after Settings closes")
	await _wait_for_turn_change()
	_expect(_party_hp() == hp, "A dodge after Settings must still avoid the damage")

	_set_party_dodge(100.0)
	await _begin_enemy_turn()
	while not dodge._window_active:
		await process_frame
	var open_seconds: float = 0.0
	await create_timer(0.3).timeout
	open_seconds += 0.3
	_open_settings()
	await create_timer(HOLD_SECONDS).timeout
	_close_settings()
	var resumed: int = Time.get_ticks_msec()
	while dodge._window_active:
		await process_frame
	open_seconds += float(Time.get_ticks_msec() - resumed) / 1000.0
	_expect(absf(open_seconds - BattleDefenseMinigame.WINDOW_SECONDS) < 0.12, "The dodge window must keep its length across Settings, got %.2f s" % open_seconds)
	await _close_battle()


func _check_enemy_turn() -> void:
	for delay in [0.05, 0.7, 1.2]:
		await _open_battle([_move("timing_bar")])
		await _begin_enemy_turn()
		var enemy: BattleActor = _battle.current_actor
		await create_timer(delay).timeout
		await _pause_and_compare("Enemy turn at %.2f s" % delay)
		await _expect_one_turn("Enemy turn at %.2f s" % delay, enemy)
		await _close_battle()


func _check_combo() -> void:
	var opener: BattleMoveData = _move("timing_bar")
	var follow_up: BattleMoveData = _move("timing_bar")
	follow_up.combo_condition = BattleComboChain.PREVIOUS_LANDED
	follow_up.cooldown = 1
	await _open_battle([opener, follow_up])
	await _begin_player_turn()
	var actor: BattleActor = _battle.current_actor
	_attack_now(0)
	while not _battle._minigame._running:
		await process_frame
	_battle._minigame.complete_perfect()
	while not _battle._combo_active:
		await process_frame
	while not _battle._minigame._running:
		await process_frame
	await create_timer(0.2).timeout
	await _pause_and_compare("Combo chain")
	_expect(_battle._combo_active, "The combo must still be active after Settings closes")
	_battle._minigame.complete_perfect()
	await _expect_one_turn("Combo chain", actor)
	await _close_battle()


func _check_wave_walk_in() -> void:
	await _open_battle([_move("timing_bar")])
	await _begin_player_turn()
	_battle.handle_wave_won()
	var transition: BattleWaveTransition = _battle.get_node("BattleWaveTransition") as BattleWaveTransition
	while not transition.is_playing():
		await process_frame
	await create_timer(0.5).timeout
	_expect(not _battle.battle_ui.get_node("%SettingsButton").is_visible_in_tree(), "The gear is expected to stay hidden between waves")
	await _pause_and_compare("Wave walk-in", Vector2.ZERO, HOLD_SECONDS, true)
	_expect(transition.is_playing(), "The walk-in must continue after Settings closes")
	while transition.is_playing():
		await process_frame
	await _settle()
	_expect(_battle.battle_active and _battle.wave_manager.current_wave_number == 2, "Wave 2 must start after the walk-in")
	await _close_battle()


func _check_shop() -> void:
	await _open_battle([_move("timing_bar")])
	var shop: BattleShopEncounter = _battle.get_node("BattleShopEncounter") as BattleShopEncounter
	_battle._end_battle_state()
	_battle.party_gold.add(50)
	shop.open_shop()
	await _settle()
	shop.goblin().global_position = _world_at(_close_center())
	await _pause_and_compare("Shop", shop.goblin().global_position)
	_expect(shop.is_open() and not shop.is_shop_panel_open(), "The click that closes Settings must not open the shop list")
	shop.open_shop_panel()
	await _settle()
	await _pause_and_compare("Shop list")
	_expect(shop.is_shop_panel_open(), "The shop list must still be open after Settings closes")
	_expect(shop.buy_listing(0) or shop.listings()[0]["price"] > 50, "The shop must still sell after Settings closes")
	await _close_battle()


func _check_free_roam() -> void:
	var roam: Node2D = load("res://Scenes/FreeRoam.tscn").instantiate()
	root.add_child(roam)
	_settings = load("res://Scenes/SettingsMenu.tscn").instantiate()
	roam.add_child(_settings)
	await _settle()
	var player: Node2D = roam.get_node("Player") as Node2D
	_settings.show_menu()
	var start: Vector2 = player.global_position
	_key(KEY_D, true)
	await create_timer(0.4).timeout
	_expect(player.global_position == start, "Free roam must not move while Settings is open")
	_settings.hide_menu()
	await create_timer(0.4).timeout
	_key(KEY_D, false)
	_expect(player.global_position.x > start.x, "Free roam must move again after Settings closes")
	roam.queue_free()
	await _settle()


func _check_home_screen() -> void:
	var menu: Node = load("res://Scenes/MainMenu.tscn").instantiate()
	root.add_child(menu)
	await _settle()
	(menu.get_node("SettingsMenu") as SettingsMenu).show_menu()
	_expect(not paused, "Settings on the home screen must not pause anything")
	menu.queue_free()
	await _settle()


func _check_main_menu_exit() -> void:
	await _open_battle([_move("timing_bar")])
	current_scene = _battle
	await _begin_player_turn()
	_open_settings()
	await _settle()
	_click_at((_settings.get_node("%MainMenuButton") as Control).get_global_rect().get_center())
	await _settle()
	await _settle()
	_expect(current_scene != null and current_scene.scene_file_path == SettingsMenu.MAIN_MENU_SCENE, "Main Menu must leave the battle")
	_expect(not paused, "Leaving to the main menu must clear the pause")
	change_scene_to_file("res://Scenes/game.tscn")
	await create_timer(1.0).timeout
	_expect(current_scene is BattleController and (current_scene as BattleController).battle_active, "Arcade must start again after leaving from Settings")


func _pause_and_compare(label: String, under_close: Vector2 = Vector2.ZERO, seconds: float = HOLD_SECONDS, open_directly: bool = false) -> void:
	var music: BattleBackgroundMusic = _battle.get_node("BattleBackgroundMusic") as BattleBackgroundMusic
	if open_directly:
		_settings.show_menu()
	else:
		_open_settings()
	await process_frame
	_expect(_settings.is_menu_visible() and paused, "%s: the gear must open Settings and pause" % label)
	var before: Dictionary = _snapshot()
	(_settings.get_node("%MusicSlider") as Control).grab_focus()
	for spot in [Vector2(40, 300), Vector2(480, 30), Vector2(700, 200)]:
		_click_at(spot)
	if under_close != Vector2.ZERO:
		_click_at(_viewport_at(under_close) + Vector2(0, 90))
	for key in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_SPACE, KEY_ENTER]:
		_tap(key)
		await process_frame
	await create_timer(seconds).timeout
	_expect_same(label, before, _snapshot())
	_expect(music.is_playing() and not music._player.stream_paused and music._player.can_process(), "%s: music must keep playing" % label)
	var volume: HSlider = _settings.get_node("%MusicSlider") as HSlider
	volume.value = 0.5
	_expect(absf(GameAudioSettings.bus_linear(GameAudioSettings.MUSIC_BUS) - 0.5) < 0.02, "%s: volume must work while paused" % label)
	volume.value = 1.0
	_close_settings()
	await process_frame
	_expect(not _settings.is_menu_visible() and not paused, "%s: Close must resume the game" % label)


func _snapshot() -> Dictionary:
	var state: Dictionary = {
		"turn": _battle.turn_index,
		"actor": _battle.current_actor,
		"menu": _battle.menu_mode,
		"wave": _battle.wave_manager.current_wave_number,
		"active": _battle.battle_active,
		"camera": _battle.camera.position,
		"q": _battle.ui_combat_toggle.q_state,
		"text": _battle.battle_ui._description_label.text,
		"gold": _battle.party_gold.amount,
		"bar": [_battle._minigame._running, _battle._minigame._elapsed, _battle._minigame._cursor_pos],
		"dodge": [_battle._defense_minigame._window_active, _battle._defense_minigame._pulse_elapsed],
		"fan": [_battle._fan_shot_rings.spawned_count(), _battle._fan_shot_rings.resolved_count()],
		"banner": (_battle.get_node("BattleWaveTransition") as BattleWaveTransition).banner().banner_x(),
		"shop": (_battle.get_node("BattleShopEncounter") as BattleShopEncounter).is_shop_panel_open(),
	}
	var rings: Array = _battle._fan_shot_rings._rings.duplicate()
	rings.append(_battle._attack_minigame.shot_ring)
	for i in range(rings.size()):
		state["ring%d" % i] = [rings[i].is_running(), rings[i]._elapsed]
	for actor in _battle.player_actors + _battle.enemy_actors:
		var sprite: AnimatedSprite2D = actor.get_sprite()
		state[actor.name] = [actor.current_hp, actor.current_bp, actor.global_position, actor.modulate, sprite.animation, sprite.frame, sprite.frame_progress]
	var popups: Node = _battle.get_node_or_null("BattleStatusPopupLayer")
	if popups != null:
		for popup in popups.get_children():
			state[popup.get_instance_id()] = [popup.position, popup.modulate]
	return state


func _expect_same(label: String, before: Dictionary, after: Dictionary) -> void:
	for key in before:
		if before[key] != after.get(key):
			_errors.append("%s: %s changed while Settings was open, %s to %s" % [label, key, before[key], after.get(key)])
	if before.size() != after.size():
		_errors.append("%s: something appeared or vanished while Settings was open" % label)


func _expect_one_turn(label: String, actor: BattleActor) -> void:
	var order: Array[BattleActor] = _battle.turn_order.duplicate()
	var expected: BattleActor = order[(order.find(actor) + 1) % order.size()]
	await _wait_for_turn_change()
	_expect(_battle.current_actor == expected, "%s: the next turn must go to the next character in order" % label)


func _wait_for_turn_change() -> void:
	var actor: BattleActor = _battle.current_actor
	var started: int = Time.get_ticks_msec()
	while _battle.current_actor == actor and Time.get_ticks_msec() - started < 8000:
		await process_frame
	_expect(_battle.current_actor != actor, "The turn must still end after Settings closes")


func _open_battle(moves: Array[BattleMoveData]) -> void:
	_battle = load("res://Scenes/game.tscn").instantiate() as BattleController
	root.add_child(_battle)
	_settings = _battle.get_node("SettingsMenu") as SettingsMenu
	await process_frame
	# Settings has no layout until it has been shown once, and the tests need to know where Close is.
	_settings.show_menu()
	await _settle()
	_settings.hide_menu()
	_battle.start_battle()
	await _settle()
	for actor in _battle.player_actors + _battle.enemy_actors:
		var data: BattleUnitData = actor.unit_data.duplicate() as BattleUnitData
		data.max_hp = SAFE_HP
		data.dodge_chance = 0.0
		data.is_terror = false
		if _battle.player_actors.has(actor):
			data.moves = moves
		actor.unit_data = data
		actor.current_hp = SAFE_HP
	while _battle.get_node("IntroSnakeCutscene").cutscene_finished == false:
		await process_frame


func _close_battle() -> void:
	_battle.queue_free()
	await _settle()


func _begin_player_turn() -> void:
	await _give_turn_to(_battle.player_actors[0], _battle.player_actors[1])


func _begin_enemy_turn() -> void:
	await _give_turn_to(_battle.enemy_actors[0], _battle.player_actors[0])


## Waits for an idle player turn first, so no enemy turn is left running.
func _give_turn_to(actor: BattleActor, next: BattleActor) -> void:
	while not (_battle.player_actors.has(_battle.current_actor) and _battle.menu_mode == "main"):
		await process_frame
	var order: Array[BattleActor] = [actor, next]
	for other in _battle.player_actors + _battle.enemy_actors:
		if not order.has(other):
			order.append(other)
	_battle.turn_order = order
	_battle.turn_index = 0
	_battle.begin_turn()
	await _settle()


func _attack_now(move_index: int) -> void:
	var actor: BattleActor = _battle.current_actor
	_battle.use_move(actor, _battle.enemy_actors[0], actor.unit_data.moves[move_index], false)


func _move(minigame: String) -> BattleMoveData:
	var move := BattleMoveData.new()
	move.display_name = "Test"
	move.minigame_type = minigame
	return move


func _set_party_dodge(chance: float) -> void:
	for actor in _battle.player_actors:
		actor.unit_data.dodge_chance = chance


func _party_hp() -> int:
	var total: int = 0
	for actor in _battle.player_actors:
		total += actor.current_hp
	return total


func _open_settings() -> void:
	_click_at((_battle.battle_ui.get_node("%SettingsButton") as Control).get_global_rect().get_center())


func _close_settings() -> void:
	_click_at(_close_center())


func _close_center() -> Vector2:
	return (_settings.get_node("%CloseButton") as Control).get_global_rect().get_center()


func _world_at(viewport_position: Vector2) -> Vector2:
	return root.canvas_transform.affine_inverse() * viewport_position


func _viewport_at(world_position: Vector2) -> Vector2:
	return root.canvas_transform * world_position


func _dodge_key(action: StringName) -> Key:
	return {&"move_up": KEY_W, &"move_left": KEY_A, &"move_down": KEY_S, &"move_right": KEY_D}[action]


func _tap(keycode: Key) -> void:
	_key(keycode, true)
	_key(keycode, false)


func _key(keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = pressed
	Input.parse_input_event(event)


func _click_at(viewport_position: Vector2) -> void:
	var position: Vector2 = root.get_final_transform() * viewport_position
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	Input.parse_input_event(motion)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = position
		event.global_position = position
		Input.parse_input_event(event)


func _settle() -> void:
	await process_frame
	await process_frame
	await process_frame


func _expect(passed: bool, message: String) -> void:
	if not passed:
		_errors.append(message)


func _finish() -> void:
	if _errors.is_empty():
		print("SETTINGS_PAUSE_TEST: OK")
		quit()
	else:
		for e in _errors:
			push_error("SETTINGS_PAUSE_TEST: " + e)
		quit(1)
