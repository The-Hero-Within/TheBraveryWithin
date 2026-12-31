extends SceneTree

## Headless Miss vs Dodge label test — run:
## Godot --path . --headless -s res://Scripts/Dev/miss_vs_dodge_label_test.gd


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
	await process_frame

	var battle: BattleController = game as BattleController
	var battle_ui: BattleUI = game.get_node_or_null("BattleUI") as BattleUI
	var defense: BattleDefenseMinigame = game.get_node_or_null("BattleDefenseMinigame") as BattleDefenseMinigame
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	var fan_rings: BattleFanShotRings = game.get_node_or_null("BattleFanShotRings") as BattleFanShotRings
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	if battle == null or battle_ui == null or defense == null or shot_ring == null or sheriff == null:
		errors.append("Miss vs Dodge test must keep battle UI, defense minigame, attack minigame, and Sheriff")
		_finish(errors)
		return

	var encounter: Resource = load("res://Resources/BattleEncounters/FirstSnakeEncounter.tres")
	battle.start_battle(1, encounter)
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Miss vs Dodge test must reach a player turn")
		_finish(errors)
		return

	var snake: BattleActor = _first_snake(battle)
	if snake == null:
		errors.append("Miss vs Dodge test must have a living Snake")
		_finish(errors)
		return

	var logic: BattleLogic = battle.battle_logic as BattleLogic
	var apply: BattleCombatApply = battle.get_node_or_null("BattleCombatApply") as BattleCombatApply
	if logic == null or apply == null:
		errors.append("Miss vs Dodge test must keep BattleLogic and BattleCombatApply")
		_finish(errors)
		return

	sheriff.unit_data.accuracy = 0.9
	snake.unit_data.dodge_chance = 25.0
	var inside_accuracy: Dictionary = logic.resolve_hit(sheriff, snake, sheriff.unit_data.moves[0], 0.70, 0.0, 0.0, 1.0)
	if inside_accuracy.get("missed", true) or inside_accuracy.get("dodged", true):
		errors.append("A hit roll inside Accuracy must land even when the enemy has Dodge")
	battle_ui.show_damage(snake, inside_accuracy)
	if _latest_floater(snake) == "Dodge" or _latest_floater(snake) == "MISS":
		errors.append("A landed hit with no minigame must not show Dodge or MISS")

	var accuracy_miss: Dictionary = logic.resolve_hit(sheriff, snake, sheriff.unit_data.moves[0], 0.95, 0.0, 0.0, 1.0)
	if not accuracy_miss.get("missed", false) or accuracy_miss.get("dodged", true):
		errors.append("A hit roll above Accuracy must stay a real miss")
	battle_ui.show_damage(snake, accuracy_miss)
	if _latest_floater(snake) != "MISS":
		errors.append("A hit roll above Accuracy must show MISS")

	sheriff.unit_data.accuracy = 0.0
	snake.unit_data.dodge_chance = 0.0
	snake.current_hp = snake.unit_data.max_hp
	await apply.apply_move(sheriff, snake, sheriff.unit_data.moves[0], {"guaranteed_miss": true}, false)
	if _latest_floater(snake) != "MISS":
		errors.append("A live accuracy-check miss must show MISS")
	if snake.current_hp < snake.unit_data.max_hp:
		errors.append("A live accuracy-check miss must deal no damage")

	sheriff.unit_data.accuracy = 1.0
	snake.unit_data.dodge_chance = 100.0
	snake.current_hp = snake.unit_data.max_hp
	await apply.apply_move(sheriff, snake, sheriff.unit_data.moves[0], {}, false)
	if defense.visible:
		errors.append("An enemy attack with no minigame must not open the WASD prompt")
	if _latest_floater(snake) == "Dodge":
		errors.append("A live enemy hit with no minigame must not show Dodge")
	if snake.current_hp >= snake.unit_data.max_hp:
		errors.append("A live enemy hit with no minigame must deal damage")
	snake.current_hp = snake.unit_data.max_hp

	snake.unit_data.accuracy = 1.0
	sheriff.unit_data.dodge_chance = 100.0
	sheriff.unit_data.save = 0.0
	sheriff.current_hp = sheriff.unit_data.max_hp
	await apply.apply_move(snake, sheriff, snake.unit_data.moves[0], {}, false)
	if defense.visible:
		errors.append("A friendly attack with no minigame must not open the WASD prompt")
	if _latest_floater(sheriff) == "Dodge":
		errors.append("A live friendly hit with no minigame must not show Dodge")
	if sheriff.current_hp >= sheriff.unit_data.max_hp:
		errors.append("A live friendly hit with no minigame must deal damage")

	snake.unit_data.accuracy = 1.0
	snake.unit_data.dodge_chance = 0.0
	sheriff.unit_data.dodge_chance = 0.0
	sheriff.unit_data.save = 100.0
	sheriff.current_hp = 1
	await apply.apply_move(snake, sheriff, snake.unit_data.moves[0], {"guaranteed_hit": true}, false)
	if _latest_floater(sheriff) == "Dodge":
		errors.append("A killing hit with Save 100 must not show Dodge")
	if sheriff.current_hp >= 1:
		errors.append("A killing hit with Save 100 must still deal damage")
	sheriff.current_hp = sheriff.unit_data.max_hp
	sheriff.unit_data.save = 20.0

	snake.unit_data.dodge_chance = 25.0
	sheriff.unit_data.accuracy = 1.0
	sheriff.unit_data.dodge_chance = 0.0
	for actor in battle.player_actors:
		if actor != null and actor.unit_data != null:
			actor.unit_data.dodge_chance = 100.0
			actor.unit_data.accuracy = 1.0
			actor.unit_data.save = 0.0
	for enemy in battle.enemy_actors:
		if enemy != null and enemy.unit_data != null:
			enemy.unit_data.accuracy = 1.0
			enemy.unit_data.dodge_chance = 0.0

	sheriff.unit_data.dodge_chance = 25.0
	if not defense.should_trigger(sheriff, logic, 0.0):
		errors.append("A successful dodge roll must trigger the WASD defense minigame")
	if defense.should_trigger(sheriff, logic, 0.99):
		errors.append("A failed dodge roll must not trigger the WASD defense minigame")
	for actor in battle.player_actors:
		if actor != null and actor.unit_data != null:
			actor.unit_data.dodge_chance = 100.0

	var prompt_seen: bool = false
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 20.0 and not defense.visible:
		if snake != null and is_instance_valid(snake) and not snake.is_defeated() and snake.current_hp < snake.unit_data.max_hp:
			snake.current_hp = snake.unit_data.max_hp
			snake.refresh_health_bar()
		if fan_rings != null and fan_rings.is_running():
			fan_rings.complete_oldest_perfect()
		elif shot_ring.is_running():
			shot_ring.complete_perfect()
		elif battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode == "main" and battle.enemy_actors.size() > 0:
			battle.use_move(battle.current_actor, battle.enemy_actors[0], battle.current_actor.unit_data.moves[0], false)
		await process_frame
	prompt_seen = defense.visible
	if not prompt_seen:
		errors.append("A successful dodge trigger must open the WASD dodge prompt")
		game.queue_free()
		_finish(errors)
		return

	_press_action(defense._expected_action)
	await process_frame
	_release_action(defense._expected_action)
	var dodge_started: int = Time.get_ticks_msec()
	while defense.visible and float(Time.get_ticks_msec() - dodge_started) / 1000.0 < 2.0:
		await process_frame
	await _wait_seconds(0.15)
	var dodge_floater: String = ""
	var miss_on_player: bool = false
	for actor in battle.player_actors:
		if actor == null:
			continue
		if _latest_floater(actor) == "Dodge":
			dodge_floater = "Dodge"
		if _latest_floater(actor) == "MISS":
			miss_on_player = true
	if dodge_floater != "Dodge":
		errors.append("A successful WASD dodge must show Dodge")
	if miss_on_player:
		errors.append("A successful WASD dodge must not show MISS")

	var fail_prompt_seen: bool = false
	var fail_started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - fail_started) / 1000.0 < 20.0 and not defense.visible:
		if snake != null and is_instance_valid(snake) and not snake.is_defeated() and snake.current_hp < snake.unit_data.max_hp:
			snake.current_hp = snake.unit_data.max_hp
			snake.refresh_health_bar()
		if fan_rings != null and fan_rings.is_running():
			fan_rings.complete_oldest_perfect()
		elif shot_ring.is_running():
			shot_ring.complete_perfect()
		elif battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode == "main" and battle.enemy_actors.size() > 0:
			battle.use_move(battle.current_actor, battle.enemy_actors[0], battle.current_actor.unit_data.moves[0], false)
		await process_frame
	fail_prompt_seen = defense.visible
	if not fail_prompt_seen:
		errors.append("A later dodge trigger must open the WASD dodge prompt for the fail check")
		game.queue_free()
		_finish(errors)
		return

	var fail_target: BattleActor = defense.prompt_label().get_parent() as BattleActor if defense.prompt_label() != null else null
	var hp_before_fail: int = fail_target.current_hp if fail_target != null else -1
	var wrong: StringName = &"move_left" if defense._expected_action != &"move_left" else &"move_right"
	_press_action(wrong)
	await process_frame
	_release_action(wrong)
	var fail_close_started: int = Time.get_ticks_msec()
	while defense.visible and float(Time.get_ticks_msec() - fail_close_started) / 1000.0 < 2.0:
		await process_frame
	var fail_hit_started: int = Time.get_ticks_msec()
	while fail_target != null and fail_target.current_hp >= hp_before_fail and float(Time.get_ticks_msec() - fail_hit_started) / 1000.0 < 4.0:
		await process_frame
	if fail_target == null:
		errors.append("A failed WASD dodge must keep the defending player")
	else:
		if _latest_floater(fail_target) == "Dodge":
			errors.append("A failed WASD dodge must not show Dodge")
		if fail_target.current_hp >= hp_before_fail:
			errors.append("A failed WASD dodge must deal damage")

	game.queue_free()
	_finish(errors)


func _latest_floater(actor: BattleActor) -> String:
	var latest: String = ""
	if actor == null:
		return latest
	for child in actor.get_children():
		if child is Label:
			latest = (child as Label).text
	return latest


func _first_snake(battle: BattleController) -> BattleActor:
	for enemy in battle.enemy_actors:
		if enemy != null and enemy.unit_data != null and enemy.unit_data.id == "snake" and not enemy.is_defeated():
			return enemy
	return null


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor):
			return true
		await process_frame
	return false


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


func _wait_seconds(seconds: float) -> void:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < seconds:
		await process_frame


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("MISS_VS_DODGE_LABEL_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("MISS_VS_DODGE_LABEL_TEST: " + e)
		quit(1)
