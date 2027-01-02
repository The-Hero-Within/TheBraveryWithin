extends SceneTree

## Headless gold and item drop test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_gold_and_drops_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	_check_current_enemy_tiers(errors)
	_check_gold_ranges(errors)
	await _check_live_gold_and_drop(errors)
	_finish(errors)


func _check_current_enemy_tiers(errors: PackedStringArray) -> void:
	var expected := {
		"res://Resources/BattleUnits/Snake.tres": 1,
		"res://Resources/BattleUnits/Coyote.tres": 1,
		"res://Resources/BattleUnits/Buzzard.tres": 2,
		"res://Resources/BattleUnits/Skeleton.tres": 2,
	}
	for path in expected.keys():
		var data: BattleUnitData = load(path) as BattleUnitData
		if data == null:
			errors.append("Failed to load %s" % path)
			continue
		if data.tier != int(expected[path]):
			errors.append("%s must use hidden gold tier %d" % [data.display_name, int(expected[path])])
	var sheriff: BattleUnitData = load("res://Resources/BattleUnits/Sheriff.tres") as BattleUnitData
	var deputy: BattleUnitData = load("res://Resources/BattleUnits/Deputy.tres") as BattleUnitData
	if sheriff != null and sheriff.tier != 0:
		errors.append("Sheriff is a player and must not use an enemy gold tier")
	if deputy != null and deputy.tier != 0:
		errors.append("Deputy is a player and must not use an enemy gold tier")


func _check_gold_ranges(errors: PackedStringArray) -> void:
	var snake := _enemy_from("res://Resources/BattleUnits/Snake.tres")
	var coyote := _enemy_from("res://Resources/BattleUnits/Coyote.tres")
	var buzzard := _enemy_from("res://Resources/BattleUnits/Buzzard.tres")
	var skeleton := _enemy_from("res://Resources/BattleUnits/Skeleton.tres")
	_assert_range(snake, 1, 3, errors, "Snake")
	_assert_range(coyote, 1, 3, errors, "Coyote")
	_assert_range(buzzard, 2, 5, errors, "Buzzard")
	_assert_range(skeleton, 2, 5, errors, "Skeleton")
	BattleTerrorApply.apply_elite(snake, BattleTerrorApply.QUICK)
	_assert_range(snake, 4, 7, errors, "Terror Snake")
	if BattleGoldAward.popup_text(2) != "+2 Gold":
		errors.append("Gold popup text must be +N Gold")
	snake.queue_free()
	coyote.queue_free()
	buzzard.queue_free()
	skeleton.queue_free()


func _check_live_gold_and_drop(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	var battle: BattleController = game as BattleController
	if battle == null or battle.battle_ui == null:
		errors.append("game.tscn root must stay BattleController with BattleUI")
		game.queue_free()
		return

	var encounter: BattleEncounterData = load("res://Resources/BattleEncounters/FirstSnakeEncounter.tres").duplicate()
	# A Terror pays more than a tier 1 Snake.
	encounter.terrors_enabled = false
	battle.start_battle(1, encounter)
	await process_frame
	await process_frame
	if battle.party_gold == null or battle.party_gold.amount != 0:
		errors.append("A run must start at 0 Gold")
	if battle.party_inventory == null or not battle.party_inventory.is_empty():
		errors.append("A run must start with no items")
	if not await _wait_for_player_turn(battle):
		errors.append("Gold test must reach a player turn")
		game.queue_free()
		return

	var enemy: BattleActor = _first_living_enemy(battle)
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	if enemy == null or shot_ring == null or battle.current_actor == null or battle.current_actor.unit_data == null:
		errors.append("Gold test must find a living enemy, shot minigame, and current attacker")
		game.queue_free()
		return

	enemy.current_hp = 1
	enemy.unit_data.dodge_chance = 0.0
	enemy.unit_data.save = 0.0
	var move: BattleMoveData = battle.current_actor.unit_data.moves[0]
	battle.use_move(battle.current_actor, enemy, move, false)
	var wait_prompt: int = 0
	while not shot_ring.is_running() and wait_prompt < 120:
		await process_frame
		wait_prompt += 1
	if shot_ring.is_running():
		shot_ring.complete_perfect()
	else:
		errors.append("Gold test must open the shot ring minigame")

	var gold_text: String = ""
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 4.0:
		gold_text = _gold_floater(enemy)
		if gold_text.begins_with("+") and gold_text.ends_with(" Gold"):
			break
		await process_frame
	if gold_text.is_empty():
		errors.append("A dead enemy must show a gold popup at its spot")
	elif gold_text != BattleGoldAward.popup_text(battle.party_gold.amount):
		errors.append("Gold popup text must match the gold earned")
	if battle.party_gold.amount < 1 or battle.party_gold.amount > 3:
		errors.append("A dead tier 1 Snake must award 1-3 Gold")

	var potion: BattleItemData = load("res://Resources/BattleItems/HealingPotion.tres") as BattleItemData
	var drop_enemy: BattleActor = _first_living_enemy(battle)
	if drop_enemy == null:
		drop_enemy = enemy
	var before_hp: int = battle.current_actor.current_hp if battle.current_actor != null else 0
	var before_count: int = battle.party_inventory.owned_items().size()
	BattleDefeatRewards.award_enemy_death(
		drop_enemy,
		battle.party_gold,
		battle.party_inventory,
		battle.battle_ui,
		-1,
		true,
		potion
	)
	if battle.party_inventory.owned_items().size() != before_count + 1:
		errors.append("A forced item drop must add the item to the party inventory")
	if battle.current_actor != null and battle.current_actor.current_hp != before_hp:
		errors.append("Adding a dropped item must not change stats")

	battle.battle_ui.set_battle_hud_visible(true)
	battle.battle_ui.show_main_menu()
	battle.battle_ui.show_item_list(battle.party_inventory)
	await process_frame
	var listed: PackedStringArray = battle.battle_ui.listed_item_texts()
	if listed.is_empty() or listed[0] != "Healing Potion":
		errors.append("Owned items must show by name in the items list")
	var owned_before_select: int = battle.party_inventory.owned_items().size()
	battle.battle_ui.click_listed_item(0)
	await process_frame
	if battle.party_inventory.owned_items().size() != owned_before_select:
		errors.append("Choosing an item must not consume it before a target is chosen")
	if battle.current_actor != null and battle.current_actor.current_hp != before_hp:
		errors.append("Choosing an item must not change stats before a target is chosen")
	if battle.menu_mode != "targeting":
		errors.append("Choosing an owned item must enter friendly targeting")

	game.queue_free()


func _assert_range(actor: BattleActor, low: int, high: int, errors: PackedStringArray, label: String) -> void:
	if actor == null:
		errors.append("%s must load for gold range checks" % label)
		return
	for _i in range(24):
		var amount: int = BattleGoldAward.amount_for(actor)
		if amount < low or amount > high:
			errors.append("%s gold must stay in %d-%d" % [label, low, high])
			return


func _enemy_from(path: String) -> BattleActor:
	var data: BattleUnitData = load(path) as BattleUnitData
	if data == null:
		return null
	var actor := BattleActor.new()
	actor.unit_data = data.duplicate(true) as BattleUnitData
	actor.add_to_group("battle_enemies")
	root.add_child(actor)
	return actor


func _first_living_enemy(battle: BattleController) -> BattleActor:
	for enemy in battle.enemy_actors:
		if enemy != null and not enemy.is_defeated():
			return enemy
	return null


func _gold_floater(actor: BattleActor) -> String:
	if actor == null:
		return ""
	for child in actor.get_children():
		if child is Label:
			var text: String = (child as Label).text
			if text.begins_with("+") and text.ends_with(" Gold"):
				return text
	return ""


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor):
			return true
		await process_frame
	return false


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_GOLD_AND_DROPS_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_GOLD_AND_DROPS_TEST: " + e)
		quit(1)
