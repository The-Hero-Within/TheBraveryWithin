extends SceneTree

## Headless fixed battle test — run:
## Godot --path . --headless -s res://Scripts/Dev/fixed_battle_enemies_test.gd

const ACTOR_PATH := "res://Scenes/BattleActors/%sBattleActor.tscn"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_fixed(errors, [["Coyote"]])
	await _check_fixed(errors, [["Coyote", "Buzzard"]])
	await _check_fixed(errors, [["Snake"]])
	await _check_fixed(errors, [["Buzzard", "Skeleton", "Coyote", "Snake", "Buzzard"]])
	await _check_fixed(errors, [["Skeleton"], ["Coyote", "Snake"]])
	await _check_arcade(errors)
	_finish(errors)


func _check_fixed(errors: PackedStringArray, waves: Array) -> void:
	var battle: BattleController = await _open_battle()
	battle.start_battle(-1, _encounter(waves))
	await process_frame
	await process_frame
	_expect_enemies(errors, battle, waves[0], "Wave 1")
	_expect_on_points(errors, battle)
	if waves.size() > 1:
		battle.handle_wave_won()
		await process_frame
		await process_frame
		_expect_enemies(errors, battle, waves[1], "Wave 2")
	await _close_battle(battle)


func _check_arcade(errors: PackedStringArray) -> void:
	var battle: BattleController = await _open_battle()
	battle.start_battle()
	await process_frame
	await process_frame
	var allowed: Array = []
	for template in battle.encounter_data.templates:
		allowed.append(_ids_from_scenes(template.get_enemy_scenes()))
	if not allowed.has(_enemy_ids(battle)):
		errors.append("Arcade must start with one of its own waves, got %s" % [_enemy_ids(battle)])
	if battle.get_node_or_null("Snake") != null:
		errors.append("Arcade must still clear the Snake placed in game.tscn")
	await _close_battle(battle)


func _expect_enemies(errors: PackedStringArray, battle: BattleController, names: Array, label: String) -> void:
	var expected: Array = []
	for enemy_name in names:
		expected.append(String(enemy_name).to_lower())
	if _enemy_ids(battle) != expected:
		errors.append("%s must be exactly %s, got %s" % [label, expected, _enemy_ids(battle)])
	var living: int = 0
	for node in get_nodes_in_group("battle_enemies"):
		if not node.is_queued_for_deletion():
			living += 1
	if living != expected.size():
		errors.append("%s must leave %d enemies in the scene, got %d" % [label, expected.size(), living])
	for enemy in battle.enemy_actors:
		if enemy.current_hp != enemy.unit_data.max_hp:
			errors.append("%s enemy %s must start at full HP" % [label, enemy.unit_data.id])


func _expect_on_points(errors: PackedStringArray, battle: BattleController) -> void:
	var points: Array[Node2D] = (battle.get_node("BattleSpawnPoints") as BattleSpawnPoints).enemy_points()
	for i in range(battle.enemy_actors.size()):
		if battle.enemy_actors[i].global_position.distance_to(points[i].global_position) > 0.5:
			errors.append("Enemy %d must stand on EnemyPoint%d" % [i + 1, i + 1])


func _enemy_ids(battle: BattleController) -> Array:
	var ids: Array = []
	for enemy in battle.enemy_actors:
		ids.append(String(enemy.unit_data.id).to_lower())
	return ids


func _ids_from_scenes(scenes: Array[PackedScene]) -> Array:
	var ids: Array = []
	for scene in scenes:
		var actor: BattleActor = scene.instantiate() as BattleActor
		ids.append(String(actor.unit_data.id).to_lower())
		actor.free()
	return ids


func _encounter(waves: Array) -> BattleEncounterData:
	var encounter := BattleEncounterData.new()
	for i in range(waves.size()):
		var wave := BattleWaveData.new()
		for slot in range(waves[i].size()):
			wave.set("enemy_slot_%d" % (slot + 1), load(ACTOR_PATH % waves[i][slot]))
		encounter.set("wave_%d" % (i + 1), wave)
	return encounter


func _open_battle() -> BattleController:
	var battle: BattleController = load("res://Scenes/game.tscn").instantiate() as BattleController
	root.add_child(battle)
	await process_frame
	return battle


func _close_battle(battle: BattleController) -> void:
	battle.queue_free()
	await process_frame
	await process_frame


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("FIXED_BATTLE_ENEMIES_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("FIXED_BATTLE_ENEMIES_TEST: " + e)
		quit(1)
