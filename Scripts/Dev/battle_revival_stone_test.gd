extends SceneTree

## Headless Revival Stone test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_revival_stone_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	_check_resource_and_revive(errors)
	await _check_live_revival(errors)
	_finish(errors)


func _check_resource_and_revive(errors: PackedStringArray) -> void:
	var stone: BattleItemData = load("res://Resources/BattleItems/RevivalStone.tres") as BattleItemData
	if stone == null or stone.id != "revival_stone" or stone.display_name != "Revival Stone":
		errors.append("Revival Stone must keep its item data on a resource")
		return
	if BattleItemCatalog.revival_stone() == null:
		errors.append("The item catalog must load Revival Stone")
	for drop_item in BattleItemCatalog.all_items():
		if drop_item != null and drop_item.id == "revival_stone":
			errors.append("Revival Stone must stay a shop item, not an enemy drop")
	var sheriff := _player()
	sheriff.current_hp = 0
	sheriff.current_bp = 12
	sheriff.visible = false
	var revived: Dictionary = BattleRevivalStone.apply(sheriff)
	if not revived.get("used", false) or sheriff.current_hp != sheriff.unit_data.max_hp or sheriff.current_bp != sheriff.unit_data.max_bp:
		errors.append("Revival Stone must restore full HP and full Bravery")
	if not sheriff.visible:
		errors.append("A revived character must return to the battlefield")
	var living := _player()
	var refused: Dictionary = BattleRevivalStone.apply(living)
	if refused.get("used", true):
		errors.append("Revival Stone must refuse when the target is not defeated")
	sheriff.free()
	living.free()


func _check_live_revival(errors: PackedStringArray) -> void:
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
		errors.append("Live Revival Stone test needs BattleController")
		game.queue_free()
		return
	battle.start_battle()
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Live Revival Stone test must reach a player turn")
		game.queue_free()
		return
	var stone: BattleItemData = load("res://Resources/BattleItems/RevivalStone.tres") as BattleItemData
	var user: BattleActor = battle.current_actor
	var ally: BattleActor = null
	for player in battle.player_actors:
		if player != null and player != user:
			ally = player
			break
	if stone == null or user == null or ally == null:
		errors.append("Live Revival Stone test must find the current player, an ally, and the stone")
		game.queue_free()
		return
	battle.party_inventory.add_item(stone)
	battle._on_item_pressed()
	await process_frame
	var listed: PackedStringArray = battle.battle_ui.listed_item_texts()
	if not listed.has("Revival Stone"):
		errors.append("Revival Stone must stay in the Items menu with the other items")
	battle._on_item_chosen(stone)
	await process_frame
	if not _owns(battle, "revival_stone"):
		errors.append("Revival Stone must stay in the Items menu when no character has died")
	if battle.menu_mode != "items":
		errors.append("Using Revival Stone with no fallen ally must keep the Items menu")
	ally.current_hp = 0
	ally.current_bp = 8
	battle.last_fallen_player = ally
	battle.player_actors.erase(ally)
	ally.visible = false
	battle._on_item_chosen(stone)
	await process_frame
	if ally.is_defeated() or ally.current_hp != ally.unit_data.max_hp or ally.current_bp != ally.unit_data.max_bp:
		errors.append("Revival Stone must fully revive the most recently fallen character")
	if not ally.visible or not battle.player_actors.has(ally):
		errors.append("A revived character must rejoin the living party")
	if _owns(battle, "revival_stone"):
		errors.append("A successful Revival Stone must be consumed")
	game.queue_free()


func _player() -> BattleActor:
	var data: BattleUnitData = (load("res://Resources/BattleUnits/Sheriff.tres") as BattleUnitData).duplicate(true) as BattleUnitData
	var actor := BattleActor.new()
	actor.unit_data = data
	actor.add_to_group("battle_players")
	actor.current_hp = data.max_hp
	actor.current_bp = data.max_bp
	root.add_child(actor)
	return actor


func _owns(battle: BattleController, item_id: String) -> bool:
	if battle.party_inventory == null:
		return false
	for item in battle.party_inventory.owned_items():
		if item != null and item.id == item_id:
			return true
	return false


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 8.0:
		if battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode == "main":
			return true
		await process_frame
	return false


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_REVIVAL_STONE_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_REVIVAL_STONE_TEST: " + e)
		quit(1)
