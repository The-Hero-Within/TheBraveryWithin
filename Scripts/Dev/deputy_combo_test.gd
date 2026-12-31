extends SceneTree

## Headless Deputy combo test — run:
## Godot --path . --headless -s res://Scripts/Dev/deputy_combo_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	_check_chain_rules(errors)
	_check_perfect_bonus(errors)
	await _check_live_combo(errors)
	if errors.is_empty():
		print("DEPUTY_COMBO_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("DEPUTY_COMBO_TEST: " + e)
		quit(1)


func _check_chain_rules(errors: PackedStringArray) -> void:
	var deputy_data: BattleUnitData = (load("res://Resources/BattleUnits/Deputy.tres") as BattleUnitData).duplicate() as BattleUnitData
	var quick_draw: BattleMoveData = deputy_data.moves[0]
	var from_hip: BattleMoveData = deputy_data.moves[1]
	var fan: BattleMoveData = deputy_data.moves[2]
	var attacker := BattleActor.new()
	attacker.unit_data = deputy_data
	var chain := BattleComboChain.new()

	chain.record_attack(true, true, false, false)
	if chain.next_combo_move(attacker, quick_draw) != from_hip:
		errors.append("A landed Quick Draw must combo into From The Hip")
	chain.record_attack(true, false, false, false)
	if chain.next_combo_move(attacker, from_hip) != null:
		errors.append("Fan The Hammer must not combo without a critical hit this turn")
	chain.record_attack(true, true, true, false)
	if chain.next_combo_move(attacker, quick_draw) != from_hip:
		errors.append("A critical Quick Draw must still combo into From The Hip first")
	chain.record_attack(false, false, true, false)
	if chain.next_combo_move(attacker, from_hip) != null:
		errors.append("A failed minigame must stop the combo chain")
	chain.record_attack(true, false, true, false)
	if chain.next_combo_move(attacker, from_hip) != fan:
		errors.append("Fan The Hammer must combo after a critical hit even if From The Hip missed")
	attacker.start_move_cooldown(from_hip, true)
	attacker.tick_cooldowns()
	chain.record_attack(true, true, true, false)
	if chain.next_combo_move(attacker, quick_draw) != fan:
		errors.append("A cooled-down From The Hip must be skipped for Fan The Hammer")
	chain.reset_turn()
	chain.record_attack(true, true, false, false)
	if chain.next_combo_move(attacker, from_hip) != null:
		errors.append("Quick Draw must never chain from a later move")
	if chain.next_combo_move(attacker, fan) != null:
		errors.append("Fan The Hammer must end the combo list")
	chain.reset_turn()
	if chain.any_crit_this_turn:
		errors.append("Combo crit tracking must reset at the end of the turn")
	attacker.free()
	chain.free()


func _check_perfect_bonus(errors: PackedStringArray) -> void:
	var chain := BattleComboChain.new()
	chain.record_attack(true, true, false, true)
	var bonus: float = chain.consume_base_bonus()
	if bonus < 1.0 or bonus > 2.0:
		errors.append("A perfect minigame must add +1 to +2 base damage to the next attack")
	if chain.consume_base_bonus() != 0.0:
		errors.append("The perfect combo bonus must apply to the next attack only")
	chain.record_attack(true, true, false, false)
	if chain.consume_base_bonus() != 0.0:
		errors.append("A successful but imperfect minigame must not add the perfect combo bonus")
	chain.free()


func _check_live_combo(errors: PackedStringArray) -> void:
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
		errors.append("game.tscn root is not BattleController")
		game.queue_free()
		return
	battle.start_battle()
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Combo test must reach a player turn")
		game.queue_free()
		return
	var deputy: BattleActor = game.get_node_or_null("Deputy") as BattleActor
	var enemy: BattleActor = battle.enemy_actors[0] if battle.enemy_actors.size() > 0 else null
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	var fan_rings: BattleFanShotRings = game.get_node_or_null("BattleFanShotRings") as BattleFanShotRings
	var quick_draw: BattleMoveData = load("res://Resources/BattleMoves/Quickdraw.tres") as BattleMoveData
	if deputy == null or enemy == null or shot_ring == null or fan_rings == null or quick_draw == null:
		errors.append("Combo test must find Deputy, an enemy, and the shot rings")
		game.queue_free()
		return

	deputy.unit_data.accuracy = 1.0
	deputy.unit_data.crit_chance = -1.0
	deputy.unit_data.weak_chance = -1.0
	enemy.unit_data.dodge_chance = 0.0
	enemy.unit_data.defense = 0
	enemy.unit_data.max_hp = 200
	enemy.current_hp = 200
	battle.use_move(deputy, enemy, quick_draw, false)
	if not await _complete_single_ring(shot_ring):
		errors.append("Quick Draw must open its own shot ring")
		game.queue_free()
		return
	var combo_seen: bool = false
	var from_hip_started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - from_hip_started) / 1000.0 < 4.0:
		if _has_combo_floater(deputy):
			combo_seen = true
		if shot_ring.is_running() and enemy.current_hp < 200:
			break
		await process_frame
	if not combo_seen:
		errors.append("A combo must show Combo Activated on the comboing character")
	if not shot_ring.is_running():
		errors.append("From The Hip must open its own minigame as the Quick Draw attack finishes")
		game.queue_free()
		return
	shot_ring.click_at(shot_ring.spawn_position() + Vector2(80, 0))
	var miss_started: int = Time.get_ticks_msec()
	while battle.menu_mode == "busy" and float(Time.get_ticks_msec() - miss_started) / 1000.0 < 4.0:
		if fan_rings.spawned_count() > 0:
			errors.append("A failed combo minigame must stop the chain")
			break
		await process_frame
	game.queue_free()


func _complete_single_ring(shot_ring: BattleShotRingMinigame) -> bool:
	var started: int = Time.get_ticks_msec()
	while not shot_ring.is_running() and float(Time.get_ticks_msec() - started) / 1000.0 < 1.5:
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
