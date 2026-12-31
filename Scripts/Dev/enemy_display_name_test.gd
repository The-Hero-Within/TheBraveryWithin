extends SceneTree

## Headless enemy display-name test — run:
## Godot --path . --headless -s res://Scripts/Dev/enemy_display_name_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_wave_names(errors)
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
	_expect_names(errors, battle, ["Snake A", "Snake B"], "Two snakes must keep A/B so the duplicates stay distinct")
	_expect_world_names(errors, battle)

	await _spawn_wave(battle, "res://Resources/BattleWaves/DesertBuzzardTwoCoyotes.tres")
	_expect_names(
		errors,
		battle,
		["Buzzard", "Coyote A", "Coyote B"],
		"A unique Buzzard must keep its name, and duplicate Coyotes must stay distinct"
	)
	_expect_world_names(errors, battle)

	await _spawn_wave(battle, "res://Resources/BattleWaves/DesertSkeletonBuzzard.tres")
	_expect_names(errors, battle, ["Skeleton", "Buzzard"], "Different enemies must show their names with no A/B/C suffix")
	_expect_world_names(errors, battle)

	await _spawn_wave(battle, "res://Resources/BattleWaves/OneSnakeWave.tres")
	_expect_names(errors, battle, ["Snake"], "A lone enemy must show its name")
	_expect_world_names(errors, battle)

	game.queue_free()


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
		if enemy.get_display_name() in ["A", "B", "C"]:
			errors.append("Enemy labels must use the enemy name, not A/B/C alone")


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
