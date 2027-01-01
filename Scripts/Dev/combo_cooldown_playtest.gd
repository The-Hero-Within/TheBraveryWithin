extends SceneTree

## Windowed combo playtest — run:
## Godot --path . -s res://Scripts/Dev/combo_cooldown_playtest.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		push_error("COMBO_COOLDOWN_PLAYTEST: Failed to load game.tscn")
		quit(1)
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var battle: BattleController = game as BattleController
	if battle == null:
		push_error("COMBO_COOLDOWN_PLAYTEST: game.tscn root is not BattleController")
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
	var enemy: BattleActor = battle.enemy_actors[0] if battle.enemy_actors.size() > 0 else null
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	var fan_rings: BattleFanShotRings = game.get_node_or_null("BattleFanShotRings") as BattleFanShotRings
	var quick_draw: BattleMoveData = load("res://Resources/BattleMoves/Quickdraw.tres") as BattleMoveData
	var from_hip: BattleMoveData = load("res://Resources/BattleMoves/FromTheHip.tres") as BattleMoveData
	if sheriff == null or enemy == null or shot_ring == null or quick_draw == null or from_hip == null:
		errors.append("Playtest must find Sheriff, an enemy, and Sheriff's shots")
		_finish(errors)
		return
	sheriff.unit_data.crit_chance = -1.0
	sheriff.unit_data.weak_chance = -1.0
	enemy.unit_data.dodge_chance = 0.0
	enemy.unit_data.max_hp = 400
	enemy.current_hp = 400
	battle.battle_ui.show_move_buttons(sheriff.unit_data.moves, sheriff)
	await process_frame
	battle.use_move(sheriff, enemy, quick_draw, false)
	if not await _complete_single_ring(shot_ring):
		errors.append("Playtest Quick Draw must open the shot ring")
		_finish(errors)
		return
	var combo_seen: bool = false
	var saw_from_hip: bool = false
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 5.0:
		if _has_combo_floater(sheriff):
			combo_seen = true
		if fan_rings != null and fan_rings.spawned_count() > 0:
			errors.append("Fan The Hammer must not combo without a crit")
			break
		if shot_ring.is_running() and enemy.current_hp < 400:
			saw_from_hip = true
			shot_ring.complete_perfect()
			break
		await process_frame
	if not combo_seen:
		errors.append("Playtest combo must show Combo Activated")
	if not saw_from_hip:
		errors.append("Playtest must combo Quick Draw into From The Hip")
		_finish(errors)
		return
	var finished: int = Time.get_ticks_msec()
	while battle.menu_mode == "busy" and float(Time.get_ticks_msec() - finished) / 1000.0 < 6.0:
		await process_frame
	if sheriff.is_move_on_cooldown(from_hip):
		errors.append("Playtest combo From The Hip must not start its cooldown")
	_finish(errors)


func _complete_single_ring(shot_ring: BattleShotRingMinigame) -> bool:
	var started: int = Time.get_ticks_msec()
	while not shot_ring.is_running() and float(Time.get_ticks_msec() - started) / 1000.0 < 2.0:
		await process_frame
	if not shot_ring.is_running():
		return false
	shot_ring.complete_perfect()
	return true


func _has_combo_floater(actor: BattleActor) -> bool:
	if actor == null:
		return false
	for child in actor.get_children():
		var label := child as Label
		if label != null and label.text == "Combo Activated":
			return true
	return false


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode != "busy":
			return true
		await process_frame
	return false


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("COMBO_COOLDOWN_PLAYTEST: OK")
		quit()
	else:
		for e in errors:
			push_error("COMBO_COOLDOWN_PLAYTEST: " + e)
		quit(1)
