extends SceneTree

## Headless Sheriff/Deputy shot ring test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_shot_ring_minigame_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	var shoot: BattleMoveData = load("res://Resources/BattleMoves/Shoot.tres") as BattleMoveData
	var quickdraw: BattleMoveData = load("res://Resources/BattleMoves/Quickdraw.tres") as BattleMoveData
	if shoot == null or shoot.minigame_type != "shot_ring" or shoot.display_name != "Steady Shot":
		errors.append("Deputy Steady Shot must use the shot ring minigame")
	if quickdraw == null or quickdraw.minigame_type != "shot_ring" or quickdraw.display_name != "Quick Draw":
		errors.append("Sheriff Quick Draw must use the shot ring minigame")

	var ring := BattleShotRingMinigame.new()
	if not is_equal_approx(ring.quality_for_gap(0.0), 1.0):
		errors.append("A click when the rings meet must score a perfect shot")
	var far_quality: float = ring.quality_for_gap(BattleShotRingMinigame.START_RADIUS - BattleShotRingMinigame.INNER_RADIUS)
	var mid_quality: float = ring.quality_for_gap(12.0)
	if far_quality >= mid_quality or mid_quality >= 1.0:
		errors.append("A larger gap between the rings must score worse")
	ring.free()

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
	if battle == null:
		errors.append("game.tscn root is not BattleController")
		_finish(errors)
		return
	battle.start_battle()
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Shot ring test must reach a player turn")
		_finish(errors)
		return

	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var enemy: BattleActor = battle.enemy_actors[0] if battle.enemy_actors.size() > 0 else null
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	var timing_bar: MiniGame = game.get_node_or_null("MiniGame") as MiniGame
	if sheriff == null or enemy == null or shot_ring == null or timing_bar == null:
		errors.append("Shot ring test must find Sheriff, an enemy, the ring minigame, and the timing bar")
		_finish(errors)
		return

	enemy.unit_data.dodge_chance = 0.0
	var start_hp: int = enemy.current_hp
	battle.use_move(sheriff, enemy, quickdraw, false)
	var started: int = Time.get_ticks_msec()
	while not shot_ring.is_running() and float(Time.get_ticks_msec() - started) / 1000.0 < 1.5:
		await process_frame
	if not shot_ring.is_running():
		errors.append("A Sheriff shot must open the ring minigame")
		game.queue_free()
		_finish(errors)
		return
	if timing_bar.visible:
		errors.append("A Sheriff shot must not open the timing bar")
	var spawn: Vector2 = shot_ring.spawn_position()
	if spawn.distance_to(enemy.get_sprite().global_position) > BattleShotRingMinigame.SPAWN_REACH * 1.5:
		errors.append("A shot ring must appear on its target")

	shot_ring.click_at(spawn + Vector2(80, 0))
	var miss_started: int = Time.get_ticks_msec()
	while battle.menu_mode == "busy" and float(Time.get_ticks_msec() - miss_started) / 1000.0 < 4.0:
		await process_frame
	if enemy.current_hp < start_hp:
		errors.append("A click that misses the circle must not count as a successful hit")

	if not await _wait_for_player_turn(battle) or enemy.is_defeated():
		errors.append("Shot ring test must reach another player turn after a missed click")
		game.queue_free()
		_finish(errors)
		return

	start_hp = enemy.current_hp
	battle.use_move(battle.current_actor, enemy, battle.current_actor.unit_data.moves[0], false)
	started = Time.get_ticks_msec()
	while not shot_ring.is_running() and float(Time.get_ticks_msec() - started) / 1000.0 < 1.5:
		await process_frame
	if shot_ring.is_running():
		shot_ring.complete_perfect()
	await _wait_seconds(1.2)
	if enemy.current_hp >= start_hp:
		errors.append("A perfect ring click must proceed with the existing hit path")

	# The fan crosshairs must finish on every use, not only the first one in a battle.
	var fan_rings := battle.get_node("BattleFanShotRings") as BattleFanShotRings
	var fan_targets: Array[BattleActor] = [battle.player_actors[0], battle.player_actors[0]]
	for use in range(2):
		fan_rings.run(battle, fan_targets, 0.0)
		await process_frame
		fan_rings.complete_oldest_perfect()
		fan_rings.complete_oldest_perfect()
		await process_frame
		if fan_rings.is_running() or fan_rings.resolved_count() != 2:
			errors.append("Fan crosshairs must finish on use %d" % (use + 1))
		fan_rings.stop()

	game.queue_free()
	_finish(errors)


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode != "busy":
			return true
		await process_frame
	return false


func _wait_seconds(seconds: float) -> void:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < seconds:
		await process_frame


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_SHOT_RING_MINIGAME_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_SHOT_RING_MINIGAME_TEST: " + e)
		quit(1)
