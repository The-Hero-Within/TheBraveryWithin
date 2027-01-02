extends SceneTree

## Headless combo cooldown test — run:
## Godot --path . --headless -s res://Scripts/Dev/combo_cooldown_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_live_combo_cooldown(errors)
	if errors.is_empty():
		print("COMBO_COOLDOWN_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("COMBO_COOLDOWN_TEST: " + e)
		quit(1)


func _check_live_combo_cooldown(errors: PackedStringArray) -> void:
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
		errors.append("Combo cooldown test needs BattleController")
		game.queue_free()
		return
	battle.start_battle()
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Combo cooldown test must reach a player turn")
		game.queue_free()
		return
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var enemy: BattleActor = battle.enemy_actors[0] if battle.enemy_actors.size() > 0 else null
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	var fan_rings: BattleFanShotRings = game.get_node_or_null("BattleFanShotRings") as BattleFanShotRings
	var quick_draw: BattleMoveData = load("res://Resources/BattleMoves/Quickdraw.tres") as BattleMoveData
	var from_hip: BattleMoveData = load("res://Resources/BattleMoves/SpinShot.tres") as BattleMoveData
	if sheriff == null or enemy == null or shot_ring == null or fan_rings == null or quick_draw == null or from_hip == null:
		errors.append("Combo cooldown test must find Sheriff, an enemy, and Sheriff's shots")
		game.queue_free()
		return

	sheriff.unit_data.crit_chance = -1.0
	sheriff.unit_data.weak_chance = -1.0
	enemy.unit_data.dodge_chance = 0.0
	enemy.unit_data.defense = 0
	enemy.unit_data.max_hp = 400
	enemy.current_hp = 400
	battle.use_move(sheriff, enemy, quick_draw, false)
	if not await _complete_single_ring(shot_ring):
		errors.append("Quick Draw must open its own shot ring")
		game.queue_free()
		return
	if not await _finish_combo_from_hip(battle, shot_ring, fan_rings, enemy):
		errors.append("A landed Quick Draw must combo into Spin Shot")
		game.queue_free()
		return
	if sheriff.is_move_on_cooldown(from_hip):
		errors.append("Spin Shot used through a combo activation must not start its cooldown")
	if sheriff.is_move_on_cooldown(quick_draw):
		errors.append("Quick Draw must stay off cooldown")

	if not await _wait_until_idle(battle):
		errors.append("Combo cooldown test must leave the combo turn")
		game.queue_free()
		return
	battle.use_move(sheriff, enemy, from_hip, false)
	if not await _complete_single_ring(shot_ring):
		errors.append("A manual Spin Shot must open its own shot ring")
		game.queue_free()
		return
	if not await _wait_until_idle(battle):
		errors.append("A manual Spin Shot must finish")
		game.queue_free()
		return
	if not sheriff.is_move_on_cooldown(from_hip):
		errors.append("Spin Shot used on its own must start its cooldown")
	game.queue_free()


func _finish_combo_from_hip(
	battle: BattleController,
	shot_ring: BattleShotRingMinigame,
	fan_rings: BattleFanShotRings,
	enemy: BattleActor
) -> bool:
	var started: int = Time.get_ticks_msec()
	var saw_from_hip: bool = false
	while float(Time.get_ticks_msec() - started) / 1000.0 < 5.0:
		if fan_rings != null and fan_rings.spawned_count() > 0:
			return false
		if shot_ring.is_running() and enemy.current_hp < 400:
			saw_from_hip = true
			shot_ring.complete_perfect()
			break
		await process_frame
	if not saw_from_hip:
		return false
	return await _wait_until_idle(battle)


func _complete_single_ring(shot_ring: BattleShotRingMinigame) -> bool:
	var started: int = Time.get_ticks_msec()
	while not shot_ring.is_running() and float(Time.get_ticks_msec() - started) / 1000.0 < 1.5:
		await process_frame
	if not shot_ring.is_running():
		return false
	shot_ring.complete_perfect()
	return true


func _wait_until_idle(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	# Three snakes can all act before the next party member.
	while battle.menu_mode == "busy" and float(Time.get_ticks_msec() - started) / 1000.0 < 20.0:
		await process_frame
	return battle.menu_mode != "busy"


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode != "busy":
			return true
		await process_frame
	return false
