extends SceneTree

## Headless enemy display-name test — run:
## Godot --path . --headless -s res://Scripts/Dev/enemy_display_name_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_wave_names(errors)
	await _check_duplicate_targeting(errors)
	if errors.is_empty():
		print("ENEMY_DISPLAY_NAME_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("ENEMY_DISPLAY_NAME_TEST: " + e)
		quit(1)


func _check_wave_names(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var battle: BattleController = game as BattleController
	if battle == null or battle.wave_manager == null:
		errors.append("Enemy name test needs BattleController and WaveManager")
		game.queue_free()
		return

	battle.start_battle()
	await process_frame
	await process_frame

	await _spawn_wave(battle, "res://Resources/BattleWaves/DesertTwoSnakes.tres")
	_expect_names(errors, battle, ["Snake", "Snake"], "Two snakes must both show the name Snake")
	_expect_world_names(errors, battle)

	await _spawn_wave(battle, "res://Resources/BattleWaves/DesertBuzzardTwoCoyotes.tres")
	_expect_names(
		errors,
		battle,
		["Buzzard", "Coyote", "Coyote"],
		"A mixed wave must show each enemy's name with no A/B/C suffix"
	)
	_expect_world_names(errors, battle)

	await _spawn_wave(battle, "res://Resources/BattleWaves/DesertSkeletonBuzzard.tres")
	_expect_names(errors, battle, ["Skeleton", "Buzzard"], "Different enemies must show their names with no A/B/C suffix")
	_expect_world_names(errors, battle)

	await _spawn_wave(battle, "res://Resources/BattleWaves/OneSnakeWave.tres")
	_expect_names(errors, battle, ["Snake"], "A lone enemy must show its name")
	_expect_world_names(errors, battle)

	game.queue_free()


func _check_duplicate_targeting(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var battle: BattleController = game as BattleController
	if battle == null:
		errors.append("Duplicate targeting test needs BattleController")
		game.queue_free()
		return
	battle.start_battle()
	await process_frame
	await process_frame
	await _spawn_wave(battle, "res://Resources/BattleWaves/DesertTwoSnakes.tres")
	if not await _wait_for_player_turn(battle):
		errors.append("Duplicate targeting test must reach a player turn")
		game.queue_free()
		return
	var snakes: Array[BattleActor] = []
	for child in battle.get_children():
		var enemy := child as BattleActor
		if enemy != null and enemy.is_in_group("battle_enemies") and not enemy.is_queued_for_deletion():
			snakes.append(enemy)
	if snakes.size() != 2:
		errors.append("Duplicate targeting test must spawn two snakes")
		game.queue_free()
		return
	if snakes[0].get_display_name() != "Snake" or snakes[1].get_display_name() != "Snake":
		errors.append("Duplicate targeting test snakes must share the name Snake")
	var shoot: BattleMoveData = battle.current_actor.unit_data.moves[0] if battle.current_actor != null and battle.current_actor.unit_data != null and battle.current_actor.unit_data.moves.size() > 0 else null
	if shoot == null:
		errors.append("Duplicate targeting test needs a current player move")
		game.queue_free()
		return
	battle._on_move_chosen(shoot)
	await process_frame
	if battle.menu_mode != "targeting":
		errors.append("Choosing a move must enter targeting")
		game.queue_free()
		return
	for snake in snakes:
		var picked: BattleActor = _target_at_world_pos(battle, snake.global_position)
		if picked != snake:
			errors.append("Clicking a repeated-name enemy must target that actor")
			break
		var inspect: BattleActor = BattleUnitInspect.actor_under_mouse(
			battle.enemy_actors,
			snake.global_position,
			battle.target_click_radius
		)
		if inspect != snake:
			errors.append("Inspecting a repeated-name enemy must pick that actor")
			break
		_warp_mouse_to_actor(battle, snake)
		await process_frame
		var mouse_picked: BattleActor = battle._get_target_under_mouse()
		if mouse_picked != null and mouse_picked != snake:
			errors.append("Mouse targeting a repeated-name enemy must keep that actor")
			break
	game.queue_free()


func _target_at_world_pos(battle: BattleController, world_pos: Vector2) -> BattleActor:
	var closest: BattleActor = null
	var closest_dist: float = INF
	for target in battle.target_candidates:
		if target == null or target.is_defeated() or target.unit_data == null:
			continue
		var dist: float = world_pos.distance_to(target.global_position)
		var radius: float = battle.target_click_radius * max(0.75, target.unit_data.unit_size_rating)
		if dist <= radius and dist < closest_dist:
			closest = target
			closest_dist = dist
	return closest


func _warp_mouse_to_actor(battle: BattleController, actor: BattleActor) -> void:
	var screen: Vector2 = battle.get_viewport().get_canvas_transform() * actor.global_position
	battle.get_viewport().warp_mouse(screen)


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode != "busy":
			return true
		await process_frame
	return false


func _spawn_wave(battle: BattleController, wave_path: String) -> void:
	var wave: Resource = load(wave_path)
	var waves: Array[Resource] = [wave]
	var wave_manager: WaveManager = battle.wave_manager as WaveManager
	wave_manager.clear_all_enemies()
	await process_frame
	wave_manager.active_encounter_waves = waves
	wave_manager.spawn_wave_number(battle, 1)
	battle.collect_battle_actors()
	await process_frame


func _expect_names(errors: PackedStringArray, battle: BattleController, expected: Array, message: String) -> void:
	var names: PackedStringArray = []
	for child in battle.get_children():
		var enemy := child as BattleActor
		if enemy != null and enemy.is_in_group("battle_enemies") and not enemy.is_queued_for_deletion():
			names.append(enemy.get_display_name())
	if names.size() != expected.size():
		errors.append(message + " (got " + ", ".join(names) + ")")
		return
	for i in range(expected.size()):
		if names[i] != str(expected[i]):
			errors.append(message + " (got " + ", ".join(names) + ")")
			return


func _expect_world_names(errors: PackedStringArray, battle: BattleController) -> void:
	for enemy in battle.enemy_actors:
		if enemy == null:
			continue
		var shown: String = enemy.get_display_name().to_upper()
		var label := _world_name_label(enemy)
		if label == null or label.text != shown:
			errors.append("World label must show " + shown)
		if enemy.get_display_name() in ["A", "B", "C"] or enemy.get_display_name().ends_with(" A") or enemy.get_display_name().ends_with(" B") or enemy.get_display_name().ends_with(" C"):
			errors.append("Enemy labels must show only the enemy name")


func _world_name_label(actor: BattleActor) -> Label:
	if actor == null:
		return null
	var hp_text: Node = actor.get_node_or_null("HealthBar/HpText")
	if hp_text == null:
		return null
	for child in hp_text.get_children():
		if child is Label:
			return child as Label
	return null
