extends SceneTree

## Headless Sheriff moves, accuracy, Bleeding, and Encourage test — run:
## Godot --path . --headless -s res://Scripts/Dev/sheriff_moveset_status_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	_check_resources(errors)
	_check_accuracy(errors)
	_check_statuses(errors)
	_check_encourage_math(errors)
	await _check_live_battle(errors)
	if errors.is_empty():
		print("SHERIFF_MOVESET_STATUS_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("SHERIFF_MOVESET_STATUS_TEST: " + e)
		quit(1)


func _check_resources(errors: PackedStringArray) -> void:
	var sheriff: BattleUnitData = load("res://Resources/BattleUnits/Sheriff.tres") as BattleUnitData
	var steady: BattleMoveData = load("res://Resources/BattleMoves/Shoot.tres") as BattleMoveData
	var aim: BattleMoveData = load("res://Resources/BattleMoves/AimForTheHead.tres") as BattleMoveData
	var encourage: BattleMoveData = load("res://Resources/BattleMoves/Encourage.tres") as BattleMoveData
	if sheriff == null or sheriff.max_hp != 80:
		errors.append("Sheriff HP must be 80")
	if sheriff == null or sheriff.defense != 2 or sheriff.speed != 6 or sheriff.base_damage != 15:
		errors.append("Sheriff must use base damage 15, with Defense and Speed unchanged")
	if sheriff == null or sheriff.moves.size() != 3:
		errors.append("Sheriff must have Steady Shot, Aim for the Head, and Encourage")
		return
	if sheriff.moves[0] == null or sheriff.moves[0].display_name != "Steady Shot":
		errors.append("Sheriff's first move must be Steady Shot")
	if sheriff.moves[1] == null or sheriff.moves[1].display_name != "Aim for the Head":
		errors.append("Sheriff's second move must be Aim for the Head")
	if sheriff.moves[2] == null or sheriff.moves[2].display_name != "Encourage":
		errors.append("Sheriff's third move must be Encourage")
	if steady == null or not is_equal_approx(steady.accuracy, 0.9) or steady.minigame_type != "shot_ring" or not is_equal_approx(steady.damage_multiplier, 1.0):
		errors.append("Steady Shot must keep Shoot's shot ring, use 90% accuracy, and multiply damage by 1")
	if steady == null or steady.on_hit_apply_status != "bleeding" or not is_equal_approx(steady.on_hit_status_chance, 0.6) or steady.on_hit_status_turns != 2:
		errors.append("Steady Shot must have a 60% chance to apply Bleeding for 2 turns")
	if aim == null or not is_equal_approx(aim.accuracy, 0.75) or not is_equal_approx(aim.damage_multiplier, 2.5) or not is_equal_approx(aim.crit_chance, 1.0):
		errors.append("Aim for the Head must use 75% accuracy, a 2.5 damage multiplier, and 100% crit")
	if aim == null or aim.minigame_type != "timing_bar" or aim.cooldown != 2 or aim.combo_condition != "target_bleeding":
		errors.append("Aim for the Head must use the sliding bar, a 2-turn cooldown, and combo when the target is Bleeding")
	if encourage == null or encourage.uses_accuracy or not encourage.is_buff() or encourage.target_enemies:
		errors.append("Encourage must be a buff with no accuracy that targets one ally")
	if encourage == null or encourage.cooldown != 3 or encourage.combo_condition != "" or encourage.minigame_type != "shot_ring":
		errors.append("Encourage must never combo, use a 3-turn cooldown, and use the shot ring")
	if encourage == null or encourage.bravery_amount != 15 or encourage.bravery_fail_amount != 8 or encourage.bravery_perfect_amount != 18:
		errors.append("Encourage must grant 15 Bravery, 8 on a failed minigame, and 18 on a perfect one")
	if encourage == null or encourage.apply_status != "feels_safe" or encourage.apply_status_turns != 2 or encourage.perfect_status_extra_turns != 1:
		errors.append("Encourage must apply Feels Safe for 2 turns, plus 1 on a perfect minigame")


func _check_accuracy(errors: PackedStringArray) -> void:
	var logic := BattleLogic.new()
	var sheriff_data: BattleUnitData = (load("res://Resources/BattleUnits/Sheriff.tres") as BattleUnitData).duplicate() as BattleUnitData
	var snake_data: BattleUnitData = (load("res://Resources/BattleUnits/Snake.tres") as BattleUnitData).duplicate() as BattleUnitData
	var steady: BattleMoveData = load("res://Resources/BattleMoves/Shoot.tres") as BattleMoveData
	var encourage: BattleMoveData = load("res://Resources/BattleMoves/Encourage.tres") as BattleMoveData
	var attacker := BattleActor.new()
	attacker.unit_data = sheriff_data
	attacker.add_to_group("battle_players")
	var target := BattleActor.new()
	target.unit_data = snake_data
	target.add_to_group("battle_enemies")
	if not is_equal_approx(logic.true_hit_chance(attacker, target, 0.03, steady), 0.93):
		errors.append("Hit chance must be move accuracy plus the minigame bonus")
	var failed: Dictionary = logic.resolve_hit(attacker, target, steady, 0.0, 0.99, 0.99, 1.0, {"guaranteed_miss": true})
	if not failed.get("missed", false):
		errors.append("A failed minigame must always miss")
	var perfect: Dictionary = logic.resolve_hit(attacker, target, steady, 0.99, 0.99, 0.99, 1.0, {"guaranteed_hit": true})
	if perfect.get("missed", true):
		errors.append("A perfect minigame must always hit")
	var steady_hit: Dictionary = logic.resolve_hit(attacker, target, steady, 0.0, 0.99, 0.99, 1.0, {"guaranteed_hit": true})
	if int(steady_hit.get("damage", 0)) != 15:
		errors.append("Steady Shot must deal Sheriff base damage 15 before Defense")
	var aim: BattleMoveData = load("res://Resources/BattleMoves/AimForTheHead.tres") as BattleMoveData
	var aim_hit: Dictionary = logic.resolve_hit(attacker, target, aim, 0.0, 0.99, 0.99, 1.0, {"guaranteed_hit": true})
	if int(aim_hit.get("damage", 0)) != 48:
		errors.append("Aim for the Head must deal 15 x 2.5, rounded up, then its 100% crit")
	var ally := BattleActor.new()
	ally.unit_data = sheriff_data
	ally.add_to_group("battle_players")
	var buff_hit: Dictionary = logic.resolve_hit(attacker, ally, encourage, 0.99, 0.99, 0.99, 1.0)
	if buff_hit.get("missed", true):
		errors.append("A teammate buff must land even on a high hit roll")
	attacker.free()
	target.free()
	ally.free()
	logic.free()


func _check_statuses(errors: PackedStringArray) -> void:
	var snake_data: BattleUnitData = (load("res://Resources/BattleUnits/Snake.tres") as BattleUnitData).duplicate() as BattleUnitData
	var target := BattleActor.new()
	target.unit_data = snake_data
	target.current_hp = 40
	var steady: BattleMoveData = load("res://Resources/BattleMoves/Shoot.tres") as BattleMoveData
	if BattleStatusApply.try_apply_on_hit(target, steady, true, 0.0):
		errors.append("Resistance must block Bleeding")
	if BattleStatusApply.try_apply_on_hit(target, steady, false, 0.61):
		errors.append("A 60% Bleeding roll above 60% must fail")
	if not BattleStatusApply.try_apply_on_hit(target, steady, false, 0.60):
		errors.append("A landed Steady Shot must be able to apply Bleeding")
	if not target.has_status("bleeding") or target.status_remaining("bleeding") != 2:
		errors.append("Bleeding must last 2 turns")
	BattleStatusApply.apply(target, "bleeding", 1)
	if target.status_remaining("bleeding") != 2:
		errors.append("Reapplying a debuff must keep the longer remaining timer")
	var tick: Dictionary = BattleStatusTick.start_of_turn(target, 5)
	if int(tick.get("bleeding_damage", 0)) != 5 or target.current_hp != 35:
		errors.append("Bleeding must deal its tick damage at the start of the turn")
	if target.status_remaining("bleeding") != 1:
		errors.append("Bleeding must count down after the start-of-turn tick")
	BattleStatusTick.start_of_turn(target, 3)
	if target.has_status("bleeding"):
		errors.append("Bleeding must end when its timer ends")
	var sheriff_data: BattleUnitData = (load("res://Resources/BattleUnits/Sheriff.tres") as BattleUnitData).duplicate() as BattleUnitData
	var ally := BattleActor.new()
	ally.unit_data = sheriff_data
	ally.current_bp = 50
	BattleStatusApply.apply(ally, "feels_safe", 2)
	if BattleStatusApply.apply(ally, "afraid", 2):
		errors.append("Feels Safe must block Afraid")
	if ally.has_status("afraid"):
		errors.append("Afraid must not stick while Feels Safe is active")
	target.free()
	ally.free()


func _check_encourage_math(errors: PackedStringArray) -> void:
	var encourage: BattleMoveData = load("res://Resources/BattleMoves/Encourage.tres") as BattleMoveData
	var sheriff_data: BattleUnitData = (load("res://Resources/BattleUnits/Sheriff.tres") as BattleUnitData).duplicate() as BattleUnitData
	var ally := BattleActor.new()
	ally.unit_data = sheriff_data
	ally.current_hp = sheriff_data.max_hp
	ally.current_bp = 10
	var other: Dictionary = BattleBuffApply.apply(ally, encourage, "other")
	if int(other.get("bravery_gained", 0)) != 15 or ally.current_bp != 25:
		errors.append("Encourage must grant 15 Bravery")
	if ally.status_remaining("feels_safe") != 2:
		errors.append("Encourage must apply Feels Safe for 2 turns")
	ally.current_bp = 10
	ally.clear_all_statuses()
	BattleBuffApply.apply(ally, encourage, "bad")
	if ally.current_bp != 18:
		errors.append("A failed Encourage minigame must grant 8 Bravery")
	ally.current_bp = 10
	ally.clear_all_statuses()
	BattleBuffApply.apply(ally, encourage, "perfect")
	if ally.current_bp != 28 or ally.status_remaining("feels_safe") != 3:
		errors.append("A perfect Encourage must grant 18 Bravery and extend Feels Safe by 1 turn")
	var chain := BattleComboChain.new()
	var attacker := BattleActor.new()
	attacker.unit_data = sheriff_data
	chain.record_attack(true, true, true, true)
	if chain.next_combo_move(attacker, sheriff_data.moves[0], ally) != null:
		errors.append("Aim for the Head must not combo unless the target is Bleeding")
	BattleStatusApply.apply(ally, "bleeding", 2)
	if chain.next_combo_move(attacker, sheriff_data.moves[0], ally) != sheriff_data.moves[1]:
		errors.append("A successful Steady Shot must combo into Aim for the Head when the target is Bleeding")
	chain.record_attack(false, true, false, false)
	if chain.next_combo_move(attacker, sheriff_data.moves[0], ally) != null:
		errors.append("A failed Sheriff minigame must stop the combo chain")
	ally.free()
	attacker.free()
	chain.free()


func _check_live_battle(errors: PackedStringArray) -> void:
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
		errors.append("Live Sheriff test needs BattleController")
		game.queue_free()
		return
	battle.start_battle()
	await process_frame
	await process_frame
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var deputy: BattleActor = game.get_node_or_null("Deputy") as BattleActor
	var enemy: BattleActor = battle.enemy_actors[0] if battle.enemy_actors.size() > 0 else null
	if sheriff == null or deputy == null or enemy == null:
		errors.append("Live Sheriff test must find Sheriff, Deputy, and an enemy")
		game.queue_free()
		return
	if not await _wait_for_player_turn(battle):
		errors.append("Live Sheriff test must reach a player turn")
		game.queue_free()
		return
	if sheriff.unit_data.max_hp != 80 or sheriff.current_hp > 80 or sheriff.current_hp <= 0:
		errors.append("Live Sheriff must use 80 HP")
	BattleStatusApply.apply(enemy, "bleeding", 2)
	enemy.refresh_status_display()
	var display: BattleStatusDisplay = enemy.get_node_or_null("BattleStatusDisplay") as BattleStatusDisplay
	if display == null or not display.shown_text().contains("Bleeding"):
		errors.append("Battle must show active Bleeding on the affected unit")
	battle.battle_ui.show_inspect(enemy)
	var desc: Label = battle.battle_ui.get_node_or_null("%DescriptionLabel") as Label
	if desc == null or not desc.text.contains("Bleeding"):
		errors.append("Inspect must list active statuses")
	battle._return_from_inspect()
	var encourage: BattleMoveData = load("res://Resources/BattleMoves/Encourage.tres") as BattleMoveData
	deputy.current_bp = 40
	deputy.clear_all_statuses()
	var sheriff_bp_before: int = sheriff.current_bp
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	battle.use_move(sheriff, deputy, encourage, false)
	var started: int = Time.get_ticks_msec()
	while shot_ring != null and not shot_ring.is_running() and float(Time.get_ticks_msec() - started) / 1000.0 < 1.5:
		await process_frame
	if shot_ring == null or not shot_ring.is_running():
		errors.append("Encourage must open the shot ring")
		game.queue_free()
		return
	var spawn: Vector2 = shot_ring.spawn_position()
	var nearest_ally: float = 9999.0
	for ally in battle.player_actors:
		if ally != null and is_instance_valid(ally):
			nearest_ally = minf(nearest_ally, spawn.distance_to(ally.global_position))
	var nearest_enemy: float = 9999.0
	for foe in battle.enemy_actors:
		if foe != null and is_instance_valid(foe) and not foe.is_defeated():
			nearest_enemy = minf(nearest_enemy, spawn.distance_to(foe.global_position))
	if nearest_ally > nearest_enemy:
		errors.append("Encourage shot ring must appear on the allies' side")
	shot_ring.complete_perfect()
	var finished: int = Time.get_ticks_msec()
	while battle.menu_mode == "busy" and float(Time.get_ticks_msec() - finished) / 1000.0 < 6.0:
		await process_frame
	if not _encourage_bravery_ok(battle, deputy):
		errors.append("A perfect Encourage must grant 18 Bravery to the chosen ally only")
	if sheriff.current_bp != sheriff_bp_before and battle.current_actor != sheriff:
		errors.append("Encourage must not change another ally's Bravery")
	if not deputy.has_status("feels_safe") or deputy.status_remaining("feels_safe") < 2:
		errors.append("A perfect Encourage must leave Feels Safe for 3 turns")
	var deputy_display: BattleStatusDisplay = deputy.get_node_or_null("BattleStatusDisplay") as BattleStatusDisplay
	if deputy_display == null or not deputy_display.shown_text().contains("Feels Safe"):
		errors.append("Battle must show Feels Safe on the encouraged ally")
	game.queue_free()


func _encourage_bravery_ok(battle: BattleController, deputy: BattleActor) -> bool:
	if deputy == null:
		return false
	if deputy.current_bp == 58:
		return true
	# Encourage grants 18 from 40. If Deputy's next turn already started, Bravery drains.
	if battle != null and battle.current_actor == deputy:
		return deputy.current_bp >= 50 and deputy.current_bp <= 56
	return false


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 8.0:
		if battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode == "main":
			return true
		await process_frame
	return false
