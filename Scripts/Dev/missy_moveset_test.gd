extends SceneTree

## Headless Missy moves, Slow, Bandage Up, Dazzle, and passives test — run:
## Godot --path . --headless -s res://Scripts/Dev/missy_moveset_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	_check_resources(errors)
	_check_slow_and_dazed(errors)
	_check_bandage(errors)
	_check_dazzle(errors)
	await _check_live_battle(errors)
	if errors.is_empty():
		print("MISSY_MOVESET_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("MISSY_MOVESET_TEST: " + e)
		quit(1)


func _check_resources(errors: PackedStringArray) -> void:
	var missy: BattleUnitData = load("res://Resources/BattleUnits/Missy.tres") as BattleUnitData
	var knees: BattleMoveData = load("res://Resources/BattleMoves/ShootTheKnees.tres") as BattleMoveData
	var bandage: BattleMoveData = load("res://Resources/BattleMoves/BandageUp.tres") as BattleMoveData
	var dazzle: BattleMoveData = load("res://Resources/BattleMoves/Dazzle.tres") as BattleMoveData
	var slow: BattleStatusData = load("res://Resources/BattleStatuses/Slow.tres") as BattleStatusData
	var dazed: BattleStatusData = load("res://Resources/BattleStatuses/Dazed.tres") as BattleStatusData
	if missy == null or missy.display_name != "Missy" or missy.unit_type != "Support":
		errors.append("Missy must be a Support named Missy")
	if missy == null or missy.max_hp != 75 or missy.base_damage != 8 or missy.defense != 1 or missy.speed != 8:
		errors.append("Missy must use HP 75, base damage 8, Defense 1, and Speed 8")
	if missy == null or not is_equal_approx(missy.crit_chance, 0.05):
		errors.append("Missy must use 5% crit chance")
	if missy == null or missy.moves.size() != 3:
		errors.append("Missy must have Shoot the Knees, Bandage Up, and Dazzle (Passive)")
		return
	if missy.moves[0] == null or missy.moves[0].display_name != "Shoot the Knees":
		errors.append("Missy's first move must be Shoot the Knees")
	if missy.moves[1] == null or missy.moves[1].display_name != "Bandage Up":
		errors.append("Missy's second move must be Bandage Up")
	if missy.moves[2] == null or missy.moves[2].display_name != "Dazzle (Passive)":
		errors.append("Missy's third move must be Dazzle (Passive)")
	if knees == null or not is_equal_approx(knees.accuracy, 0.8) or not is_equal_approx(knees.damage_multiplier, 1.0):
		errors.append("Shoot the Knees must use 80% accuracy and a 1x damage multiplier")
	if knees == null or knees.minigame_type != "shot_ring" or knees.on_hit_apply_status != "slow":
		errors.append("Shoot the Knees must use the circle shot ring and apply Slow")
	if knees == null or not is_equal_approx(knees.on_hit_status_chance, 0.25) or knees.on_hit_status_turns != 2:
		errors.append("Shoot the Knees must have a 25% chance to apply Slow for 2 turns")
	if bandage == null or not bandage.is_buff() or bandage.target_enemies or bandage.cooldown != 5:
		errors.append("Bandage Up must target one ally and use a 5-turn cooldown")
	if bandage == null or bandage.combo_condition != "" or bandage.minigame_type != "timing_bar":
		errors.append("Bandage Up must never combo and must use the slider minigame")
	if dazzle == null or not dazzle.is_passive_move() or dazzle.minigame_type != "none":
		errors.append("Dazzle must be a passive with no minigame")
	if slow == null or not slow.is_debuff() or slow.default_turns != 2:
		errors.append("Slow must be a 2-turn debuff")
	if dazed == null or not dazed.is_debuff() or dazed.default_turns != 1:
		errors.append("Dazed must be a 1-turn debuff")
	var packed: PackedScene = load("res://Scenes/BattleActors/MissyBattleActor.tscn") as PackedScene
	if packed == null:
		errors.append("Missy battle actor scene must load")
		return
	var actor: BattleActor = packed.instantiate() as BattleActor
	var sprite: AnimatedSprite2D = actor.get_node_or_null("MissySprite") as AnimatedSprite2D if actor != null else null
	if sprite == null or sprite.sprite_frames == null:
		errors.append("Missy must use the Sheriff sprite frames")
	elif sprite.modulate.r < 0.95 or sprite.modulate.g > 0.90 or sprite.modulate.b < 0.80 or sprite.modulate.b >= 1.0:
		errors.append("Missy must use the Sheriff sprite tinted slightly pink")
	if actor != null:
		actor.free()


func _check_slow_and_dazed(errors: PackedStringArray) -> void:
	var missy_data: BattleUnitData = (load("res://Resources/BattleUnits/Missy.tres") as BattleUnitData).duplicate() as BattleUnitData
	var snake_data: BattleUnitData = (load("res://Resources/BattleUnits/Snake.tres") as BattleUnitData).duplicate() as BattleUnitData
	var player := BattleActor.new()
	player.unit_data = missy_data
	player.current_hp = missy_data.max_hp
	player.add_to_group("battle_players")
	var enemy := BattleActor.new()
	enemy.unit_data = snake_data
	enemy.current_hp = snake_data.max_hp
	enemy.add_to_group("battle_enemies")
	if player.effective_speed() != 8:
		errors.append("Missy Speed must start at 8")
	BattleStatusApply.apply(player, "slow", 2)
	if player.effective_speed() != 7:
		errors.append("Slow must cut Missy Speed 8 by 20% and round up to 7")
	BattleStatusApply.apply(enemy, "slow", 2)
	if enemy.effective_speed() != 3:
		errors.append("Slow must cut Snake Speed 4 by 20% and round down to 3")
	var logic := BattleLogic.new()
	var knees: BattleMoveData = load("res://Resources/BattleMoves/ShootTheKnees.tres") as BattleMoveData
	var snake_bite: BattleMoveData = load("res://Resources/BattleMoves/SnakeBite.tres") as BattleMoveData
	if not is_equal_approx(logic.true_hit_chance(player, enemy, 0.0, knees), 0.8):
		errors.append("Shoot the Knees must use 80% accuracy before Dazed")
	BattleStatusApply.apply(player, "dazed", 1)
	if not is_equal_approx(logic.true_hit_chance(player, enemy, 0.0, knees), 0.65):
		errors.append("Dazed must lower Missy accuracy from 80% to 65%")
	if snake_bite != null:
		BattleStatusApply.apply(enemy, "dazed", 1)
		var enemy_accuracy: float = logic.true_hit_chance(enemy, player, 0.0, snake_bite)
		if not is_equal_approx(enemy_accuracy, 0.75):
			errors.append("Dazed must lower a 90% enemy attack to 75% accuracy")
	var knees_hit: Dictionary = logic.resolve_hit(player, enemy, knees, 0.0, 0.99, 0.99, 1.0, {"guaranteed_hit": true})
	if int(knees_hit.get("damage", 0)) != 8:
		errors.append("Shoot the Knees must deal Missy base damage 8 before Defense")
	if BattleStatusApply.try_apply_on_hit(enemy, knees, false, 0.26):
		errors.append("A 25% Slow roll above 25% must fail")
	enemy.clear_status("slow")
	if not BattleStatusApply.try_apply_on_hit(enemy, knees, false, 0.25):
		errors.append("A landed Shoot the Knees must be able to apply Slow")
	if enemy.status_remaining("slow") != 2:
		errors.append("Slow must last 2 turns")
	player.free()
	enemy.free()
	logic.free()


func _check_bandage(errors: PackedStringArray) -> void:
	var missy_data: BattleUnitData = (load("res://Resources/BattleUnits/Missy.tres") as BattleUnitData).duplicate() as BattleUnitData
	var sheriff_data: BattleUnitData = (load("res://Resources/BattleUnits/Sheriff.tres") as BattleUnitData).duplicate() as BattleUnitData
	var bandage: BattleMoveData = load("res://Resources/BattleMoves/BandageUp.tres") as BattleMoveData
	var ally := BattleActor.new()
	ally.unit_data = sheriff_data
	ally.current_hp = 40
	ally.add_to_group("battle_players")
	var missy := BattleActor.new()
	missy.unit_data = missy_data
	missy.current_hp = missy_data.max_hp
	var clean: Dictionary = BattleBuffApply.apply(ally, bandage, "other")
	if int(clean.get("healed", 0)) != 15 or ally.current_hp != 55:
		errors.append("Bandage Up must heal 15 when the target has no debuff")
	ally.current_hp = 40
	BattleStatusApply.apply(ally, "bleeding", 2)
	BattleStatusApply.apply(ally, "slow", 2)
	var normal: Dictionary = BattleBandageUp.apply(ally, "other", 0)
	if int(normal.get("healed", 0)) != 12 or ally.current_hp != 52:
		errors.append("Bandage Up must heal 12 when the target has a debuff")
	if ally.has_status("bleeding") == ally.has_status("slow"):
		errors.append("A normal Bandage Up must cleanse 1 random debuff")
	ally.clear_all_statuses()
	ally.current_hp = 40
	BattleStatusApply.apply(ally, "bleeding", 2)
	var failed: Dictionary = BattleBandageUp.apply(ally, "bad")
	if int(failed.get("healed", 0)) != 4 or ally.current_hp != 44:
		errors.append("A failed Bandage Up must heal 4")
	if not ally.has_status("bleeding"):
		errors.append("A failed Bandage Up must not cleanse debuffs")
	ally.current_hp = 40
	BattleStatusApply.apply(ally, "slow", 2)
	BattleStatusApply.apply(ally, "feels_safe", 2)
	var perfect: Dictionary = BattleBandageUp.apply(ally, "perfect")
	if int(perfect.get("healed", 0)) != 15 or ally.current_hp != 55:
		errors.append("A perfect Bandage Up must add 3 heal on top of the debuff heal")
	if ally.has_status("bleeding") or ally.has_status("slow"):
		errors.append("A perfect Bandage Up must cleanse all debuffs")
	if not ally.has_status("feels_safe"):
		errors.append("Bandage Up must leave buffs such as Feels Safe")
	var chain := BattleComboChain.new()
	chain.record_attack(true, true, false, true)
	if chain.next_combo_move(missy, missy_data.moves[0], ally) != null:
		errors.append("Bandage Up must never combo")
	ally.free()
	missy.free()
	chain.free()


func _check_dazzle(errors: PackedStringArray) -> void:
	var missy_data: BattleUnitData = (load("res://Resources/BattleUnits/Missy.tres") as BattleUnitData).duplicate() as BattleUnitData
	var snake_data: BattleUnitData = (load("res://Resources/BattleUnits/Snake.tres") as BattleUnitData).duplicate() as BattleUnitData
	var missy := BattleActor.new()
	missy.unit_data = missy_data
	missy.current_hp = 75
	missy.add_to_group("battle_players")
	var enemy := BattleActor.new()
	enemy.unit_data = snake_data
	enemy.current_hp = 40
	enemy.add_to_group("battle_enemies")
	var crit := {"missed": false, "was_crit": true}
	var hit := {"missed": false, "was_crit": false}
	if BattlePassive.after_hit(enemy, missy, hit, 0.0).get("dazzle", false):
		errors.append("Dazzle must wait for an enemy crit")
	if BattlePassive.after_hit(enemy, missy, crit, 0.16).get("dazzle", false):
		errors.append("A 15% Dazzle roll above 15% must fail")
	if enemy.has_status("dazed"):
		errors.append("A failed Dazzle roll must not apply Dazed")
	var triggered: Dictionary = BattlePassive.after_hit(enemy, missy, crit, 0.15)
	if not triggered.get("dazzle", false) or not enemy.has_status("dazed"):
		errors.append("An enemy crit on Missy must be able to apply Dazed")
	if enemy.status_remaining("dazed") != 1:
		errors.append("Dazed must last 1 turn")
	if BattlePassive.description_for(missy_data.moves[2]).find("15%") < 0:
		errors.append("Dazzle must describe its 15% Dazed chance")
	missy.free()
	enemy.free()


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
		errors.append("Live Missy test needs BattleController")
		game.queue_free()
		return
	battle.start_battle()
	await process_frame
	await process_frame
	var missy: BattleActor = game.get_node_or_null("Missy") as BattleActor
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	if missy == null or sheriff == null:
		errors.append("Live Missy test must find Missy and Sheriff")
		game.queue_free()
		return
	if missy.position.distance_to(Vector2(182, 296)) > 0.5:
		errors.append("Missy must join the arcade party on PlayerPoint3")
	if missy.unit_data == null or not is_equal_approx(missy.unit_data.crit_chance, 0.05):
		errors.append("Live Missy must use 5% crit chance")
	if not await _wait_for_player_turn(battle):
		errors.append("Live Missy test must reach a player turn")
		game.queue_free()
		return
	battle.pending_attacker = missy
	battle.current_actor = missy
	battle.menu_mode = "moves"
	battle.battle_ui.show_move_buttons(missy.unit_data.moves, missy)
	await process_frame
	var listed: PackedStringArray = battle.battle_ui.listed_move_texts()
	if listed.size() != 3 or listed[0] != "1. Shoot the Knees" or listed[1] != "2. Bandage Up" or listed[2] != "3. Dazzle (Passive)":
		errors.append("Missy's Attack list must show Shoot the Knees, Bandage Up, and Dazzle (Passive)")
	battle.battle_ui.click_listed_move(2)
	await process_frame
	var desc: Label = battle.battle_ui.get_node_or_null("%DescriptionLabel") as Label
	if desc == null or not desc.text.contains("Dazed"):
		errors.append("Clicking Dazzle (Passive) must show what it does")
	if battle.menu_mode == "targeting":
		errors.append("Clicking Dazzle (Passive) must not start targeting")
	game.queue_free()


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 8.0:
		if battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode == "main":
			return true
		await process_frame
	return false
