extends SceneTree

## Windowed Sheriff playtest — run:
## Godot --path . -s res://Scripts/Dev/sheriff_playtest.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		push_error("SHERIFF_PLAYTEST: Failed to load game.tscn")
		quit(1)
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var battle: BattleController = game as BattleController
	if battle == null:
		push_error("SHERIFF_PLAYTEST: game.tscn root is not BattleController")
		quit(1)
		return
	battle.start_battle()
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Playtest must reach a player turn")
		_finish(errors)
		return
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var deputy: BattleActor = game.get_node_or_null("Deputy") as BattleActor
	var enemy: BattleActor = battle.enemy_actors[0] if battle.enemy_actors.size() > 0 else null
	if sheriff == null or deputy == null or enemy == null:
		errors.append("Playtest must find Sheriff, Deputy, and an enemy")
		_finish(errors)
		return
	if sheriff.unit_data.max_hp != 80:
		errors.append("Playtest Sheriff must have 80 HP")
	if sheriff.unit_data.moves.size() != 3:
		errors.append("Playtest Sheriff must have three moves")
	battle.battle_ui.show_move_buttons(sheriff.unit_data.moves, sheriff)
	await process_frame
	var listed: PackedStringArray = battle.battle_ui.listed_move_texts()
	if listed.size() != 3 or listed[0] != "1. Steady Shot" or listed[1] != "2. Aim for the Head" or listed[2] != "3. Encourage":
		errors.append("Attack list must show Steady Shot, Aim for the Head, and Encourage")
	BattleStatusApply.apply(enemy, "bleeding", 2)
	enemy.refresh_status_display()
	var display: BattleStatusDisplay = enemy.get_node_or_null("BattleStatusDisplay") as BattleStatusDisplay
	if display == null or not display.shown_text().contains("Bleeding"):
		errors.append("Playtest must show Bleeding on the battlefield")
	deputy.current_bp = 40
	var sheriff_bp_before: int = sheriff.current_bp
	var encourage: BattleMoveData = sheriff.unit_data.moves[2]
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	battle.use_move(sheriff, deputy, encourage, false)
	var started: int = Time.get_ticks_msec()
	while shot_ring != null and not shot_ring.is_running() and float(Time.get_ticks_msec() - started) / 1000.0 < 2.0:
		await process_frame
	if shot_ring != null and shot_ring.is_running():
		shot_ring.complete_perfect()
	var finished: int = Time.get_ticks_msec()
	while battle.menu_mode == "busy" and float(Time.get_ticks_msec() - finished) / 1000.0 < 6.0:
		await process_frame
	if not deputy.has_status("feels_safe"):
		errors.append("Playtest Encourage must grant Feels Safe")
	if deputy.current_bp != 58 and not (battle.current_actor == deputy and deputy.current_bp >= 50 and deputy.current_bp <= 56):
		errors.append("Playtest Encourage must grant 18 Bravery")
	if sheriff.current_bp != sheriff_bp_before and battle.current_actor != sheriff:
		errors.append("Playtest Encourage must not change Sheriff Bravery")
	_finish(errors)


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 8.0:
		if battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode == "main":
			return true
		await process_frame
	return false


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("SHERIFF_PLAYTEST: OK")
		quit()
	else:
		for e in errors:
			push_error("SHERIFF_PLAYTEST: " + e)
		quit(1)
