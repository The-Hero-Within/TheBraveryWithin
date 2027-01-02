extends SceneTree

## Headless Bravery, Afraid, Terrified, and shop rest test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_bravery_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	_check_caps_and_combat(errors)
	_check_turn_drain_and_zero(errors)
	_check_afraid_and_terrified(errors)
	_check_shop_rest(errors)
	await _check_live_battle(errors)
	_finish(errors)


func _check_caps_and_combat(errors: PackedStringArray) -> void:
	var sheriff := _player()
	var snake := _enemy()
	BattleBravery.fill(sheriff)
	if sheriff.current_bp != 100:
		errors.append("Arcade start must fill friendly Bravery to 100")
	BattleBravery.gain(sheriff, 20)
	if sheriff.current_bp != 100:
		errors.append("Bravery must stay capped at 100")
	sheriff.current_bp = 4
	BattleBravery.lose(sheriff, 9)
	if sheriff.current_bp != 0:
		errors.append("Bravery must stay at least 0")
	snake.current_bp = 40
	BattleBravery.lose(snake, 3)
	BattleBravery.gain(snake, 3)
	if snake.current_bp != 40:
		errors.append("Only friendly units have Bravery")
	sheriff.current_bp = 50
	var hit_gain: int = BattleBraveryCombat.after_hit(sheriff, snake, {"missed": false, "dodged": false}, null, 2)
	if hit_gain != 2 or sheriff.current_bp != 52:
		errors.append("A friendly landed attack must grant 1-3 Bravery")
	var miss_loss: int = BattleBraveryCombat.after_hit(sheriff, snake, {"missed": true, "dodged": false}, null, 3)
	if miss_loss != -3 or sheriff.current_bp != 49:
		errors.append("A friendly miss must cost 2-4 Bravery")
	var dodge_loss: int = BattleBraveryCombat.after_hit(sheriff, snake, {"missed": true, "dodged": true}, null, 4)
	if dodge_loss != -4 or sheriff.current_bp != 45:
		errors.append("An enemy dodge must cost 3-5 Bravery")
	var enemy_hit: int = BattleBraveryCombat.after_hit(snake, sheriff, {"missed": false, "dodged": false}, null, 2)
	if enemy_hit != -2 or sheriff.current_bp != 43:
		errors.append("A landed enemy attack must cost the target 1-3 Bravery")
	var enemy_miss: int = BattleBraveryCombat.after_hit(snake, sheriff, {"missed": true, "dodged": false}, null, 3)
	if enemy_miss != 3 or sheriff.current_bp != 46:
		errors.append("An enemy miss must give the target 1-3 Bravery")
	var player_dodge: int = BattleBraveryCombat.friendly_dodge(sheriff, null, 3)
	if player_dodge != 3 or sheriff.current_bp != 49:
		errors.append("A friendly dodge of an enemy attack must grant 2-3 Bravery")
	var fan: BattleMoveData = load("res://Resources/BattleMoves/FanTheHammer.tres") as BattleMoveData
	sheriff.current_bp = 50
	var multi_hit: int = BattleBraveryCombat.after_hit(sheriff, snake, {"missed": false, "dodged": false}, null, 1, fan, {"grade": "other"})
	if multi_hit != 1 or sheriff.current_bp != 51:
		errors.append("A multi-hit landed shot must grant 1-2 Bravery")
	var multi_perfect: int = BattleBraveryCombat.after_hit(sheriff, snake, {"missed": false, "dodged": false}, null, 1, fan, {"grade": "perfect"})
	if multi_perfect != 2 or sheriff.current_bp != 53:
		errors.append("A multi-hit perfect shot must grant 2 Bravery")
	var multi_miss: int = BattleBraveryCombat.after_hit(sheriff, snake, {"missed": true, "dodged": false}, null, 2, fan, {"grade": "bad"})
	if multi_miss != -2 or sheriff.current_bp != 51:
		errors.append("A multi-hit miss or dodge must cost 1-2 Bravery")
	sheriff.free()
	snake.free()


func _check_turn_drain_and_zero(errors: PackedStringArray) -> void:
	var sheriff := _player()
	sheriff.current_bp = 20
	var tick: Dictionary = BattleBraveryTurn.start_of_turn(sheriff, null, 4, 3)
	if int(tick.get("drain", 0)) != 4 or sheriff.current_bp != 16:
		errors.append("A friendly turn must lose 2-5 Bravery at the start")
	BattleFearApply.apply_afraid(sheriff, "terror:1")
	sheriff.current_bp = 20
	tick = BattleBraveryTurn.start_of_turn(sheriff, null, 3, 2)
	if int(tick.get("afraid_drain", 0)) != 2 or sheriff.current_bp != 15:
		errors.append("Afraid must drain an extra 2-3 Bravery at the start of each turn")
	sheriff.current_bp = 0
	if not BattleZeroBravery.is_blocked(sheriff):
		errors.append("0 Bravery must block Attack")
	if BattleZeroBravery.refuse_line(0) != "Too afraid to move" or BattleZeroBravery.refuse_line(1) != "Scared still":
		errors.append("0 Bravery Attack must say Too afraid to move or Scared still")
	sheriff.current_bp = 1
	if BattleZeroBravery.is_blocked(sheriff):
		errors.append("Bravery above 0 must allow Attack")
	sheriff.free()


func _check_afraid_and_terrified(errors: PackedStringArray) -> void:
	var sheriff := _player()
	var deputy := _player()
	var terror := _enemy()
	terror.unit_data.is_terror = true
	BattleStatusApply.apply(sheriff, "feels_safe", 2)
	if BattleFearApply.apply_afraid(sheriff, "terror:1") or sheriff.has_status("afraid"):
		errors.append("Feels Safe must block Afraid")
	sheriff.clear_all_statuses()
	BattleFearApply.apply_afraid(sheriff, "terror:1")
	BattleFearApply.apply_from_fear(sheriff)
	BattleStatusApply.apply(sheriff, "feels_safe", 2)
	if sheriff.has_status("afraid") or sheriff.has_status("terrified") or not sheriff.afraid_sources.is_empty():
		errors.append("Feels Safe must cleanse Afraid already on that unit")
	sheriff.clear_all_statuses()
	var players: Array[BattleActor] = [sheriff, deputy]
	var enemies: Array[BattleActor] = [terror]
	BattleFearApply.apply_terror_to_party(players, enemies)
	if not sheriff.has_status("afraid") or not deputy.has_status("afraid"):
		errors.append("A Terror must apply Afraid to the party when combat starts")
	if sheriff.has_status("terrified"):
		errors.append("One Afraid source must stay Afraid")
	BattleFearApply.apply_from_fear(sheriff)
	if not sheriff.has_status("terrified") or sheriff.has_status("afraid"):
		errors.append("A second Afraid source must replace Afraid with Terrified")
	sheriff.current_bp = 40
	var lost: int = BattleBravery.lose(sheriff, 2, null, 3)
	if lost != 5 or sheriff.current_bp != 35:
		errors.append("Terrified must add 1-3 Bravery to any Bravery loss")
	BattleFearApply.remove_source(sheriff, BattleFearApply.FEAR_SOURCE)
	if not sheriff.has_status("afraid") or sheriff.has_status("terrified"):
		errors.append("Removing one Afraid source must downgrade Terrified to Afraid")
	BattleFearApply.clear_terror(players, terror)
	if sheriff.has_status("afraid") or deputy.has_status("afraid"):
		errors.append("Afraid from a Terror must clear when that Terror dies")
	BattleFearApply.apply_afraid(sheriff, "status")
	BattleStatusTick.start_of_turn(sheriff, 0)
	BattleStatusTick.start_of_turn(sheriff, 0)
	BattleStatusTick.start_of_turn(sheriff, 0)
	if not sheriff.has_status("afraid"):
		errors.append("Afraid must last until its source is removed")
	sheriff.free()
	deputy.free()
	terror.free()


func _check_shop_rest(errors: PackedStringArray) -> void:
	var sheriff := _player()
	sheriff.current_hp = sheriff.unit_data.max_hp - 25
	sheriff.current_bp = 40
	var party: Array[BattleActor] = [sheriff]
	BattleShopRest.apply(party)
	if sheriff.current_hp != sheriff.unit_data.max_hp - 15:
		errors.append("A shop visit must heal 10 HP")
	if sheriff.current_bp != 50:
		errors.append("A shop visit must give 10 Bravery")
	sheriff.current_hp = sheriff.unit_data.max_hp - 4
	sheriff.current_bp = 96
	BattleShopRest.apply(party)
	if sheriff.current_hp != sheriff.unit_data.max_hp or sheriff.current_bp != 100:
		errors.append("Shop rest must stay capped at max HP and Bravery")
	sheriff.current_hp = 0
	sheriff.current_bp = 10
	BattleShopRest.apply(party)
	if sheriff.current_hp != 0 or sheriff.current_bp != 10:
		errors.append("Shop rest must skip dead characters")
	sheriff.free()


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
		errors.append("Live Bravery test needs BattleController")
		game.queue_free()
		return
	var encounter: BattleEncounterData = load("res://Resources/BattleEncounters/FirstSnakeEncounter.tres").duplicate()
	# A Terror of its own would make the party Terrified, not Afraid.
	encounter.terrors_enabled = false
	battle.start_battle(1, encounter)
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Live Bravery test must reach a player turn")
		game.queue_free()
		return
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var deputy: BattleActor = game.get_node_or_null("Deputy") as BattleActor
	var missy: BattleActor = game.get_node_or_null("Missy") as BattleActor
	var enemy: BattleActor = battle.enemy_actors[0] if battle.enemy_actors.size() > 0 else null
	if sheriff == null or deputy == null or missy == null or enemy == null:
		errors.append("Live Bravery test must find Sheriff, Deputy, Missy, and an enemy")
		game.queue_free()
		return
	if sheriff.current_bp < 0 or sheriff.current_bp > 100 or deputy.current_bp < 0 or deputy.current_bp > 100:
		errors.append("Live Bravery must stay between 0 and 100")
	if battle.current_actor != null and battle.player_actors.has(battle.current_actor):
		if battle.current_actor.current_bp > 98:
			errors.append("The acting friendly must lose Bravery at the start of its turn")
	var bp_value: Label = battle.battle_ui.get_node_or_null("HudRoot/BpValueLabel") as Label
	if bp_value == null or battle.current_actor == null or bp_value.text != "%d/%d" % [battle.current_actor.current_bp, battle.current_actor.unit_data.max_bp]:
		errors.append("HUD Bravery numbers must stay live")
	BattleTerrorApply.apply_elite(enemy, BattleTerrorApply.QUICK)
	BattleFearApply.apply_terror_to_party(battle.player_actors, battle.enemy_actors, battle.battle_ui)
	if not sheriff.has_status("afraid") or not deputy.has_status("afraid") or not missy.has_status("afraid"):
		errors.append("Live Terror combat must apply Afraid to the party")
	var sheriff_display: BattleStatusDisplay = sheriff.get_node_or_null("BattleStatusDisplay") as BattleStatusDisplay
	if sheriff_display == null or not sheriff_display.shown_text().contains("Afraid"):
		errors.append("Battle must show Afraid on the affected unit")
	sheriff.current_bp = 0
	battle.current_actor = sheriff
	battle.menu_mode = "main"
	battle._on_attack_pressed()
	if battle.menu_mode == "moves":
		errors.append("0 Bravery must keep Attack from opening the move list")
	var desc: Label = battle.battle_ui.get_node_or_null("%DescriptionLabel") as Label
	if desc == null or (desc.text != "Too afraid to move" and desc.text != "Scared still"):
		errors.append("0 Bravery Attack must show Too afraid to move or Scared still")
	battle._on_item_pressed()
	if battle.menu_mode != "items":
		errors.append("0 Bravery must still allow items")
	var carried_hp: int = sheriff.current_hp
	sheriff.current_bp = 70
	deputy.current_bp = 60
	battle.setup_current_wave(false)
	await process_frame
	if sheriff.current_hp != carried_hp:
		errors.append("HP must carry between waves")
	if sheriff.current_bp != 70 or deputy.current_bp != 60:
		errors.append("Bravery must carry between waves like HP")
	game.queue_free()


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 8.0:
		if battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode == "main":
			return true
		await process_frame
	return false


func _player() -> BattleActor:
	var data: BattleUnitData = (load("res://Resources/BattleUnits/Sheriff.tres") as BattleUnitData).duplicate(true) as BattleUnitData
	var actor := BattleActor.new()
	actor.unit_data = data
	actor.add_to_group("battle_players")
	actor.current_hp = data.max_hp
	actor.current_bp = data.max_bp
	root.add_child(actor)
	return actor


func _enemy() -> BattleActor:
	var data: BattleUnitData = (load("res://Resources/BattleUnits/Snake.tres") as BattleUnitData).duplicate(true) as BattleUnitData
	var actor := BattleActor.new()
	actor.unit_data = data
	actor.add_to_group("battle_enemies")
	actor.current_hp = data.max_hp
	actor.current_bp = data.max_bp
	root.add_child(actor)
	return actor


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_BRAVERY_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_BRAVERY_TEST: " + e)
		quit(1)
