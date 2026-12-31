extends SceneTree

## Headless battle item use test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_item_use_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	_check_effect_caps(errors)
	await _check_live_item_use(errors)
	_finish(errors)


func _check_effect_caps(errors: PackedStringArray) -> void:
	var sheriff_data: BattleUnitData = load("res://Resources/BattleUnits/Sheriff.tres") as BattleUnitData
	var deputy_data: BattleUnitData = load("res://Resources/BattleUnits/Deputy.tres") as BattleUnitData
	if sheriff_data == null or deputy_data == null:
		errors.append("Sheriff and Deputy data must load for item cap checks")
		return
	if sheriff_data.max_bp != 100 or deputy_data.max_bp != 100:
		errors.append("Current Bravery cap must stay the existing max_bp 100")
	var potion: BattleItemData = load("res://Resources/BattleItems/HealingPotion.tres") as BattleItemData
	var juice: BattleItemData = load("res://Resources/BattleItems/BraveJuice.tres") as BattleItemData
	var sugar: BattleItemData = load("res://Resources/BattleItems/SugarCube.tres") as BattleItemData
	var sheriff := _player_from(sheriff_data)
	sheriff.current_hp = sheriff.unit_data.max_hp - 10
	var heal: Dictionary = BattleItemUse.apply(potion, sheriff)
	if not heal.get("used", false) or sheriff.current_hp != sheriff.unit_data.max_hp:
		errors.append("Healing Potion must restore up to max health")
	sheriff.current_hp = sheriff.unit_data.max_hp
	var blocked_heal: Dictionary = BattleItemUse.apply(potion, sheriff)
	if blocked_heal.get("used", true) or sheriff.current_hp != sheriff.unit_data.max_hp:
		errors.append("Healing Potion must refuse a target already at max health")
	sheriff.current_bp = 70
	var bravery: Dictionary = BattleItemUse.apply(juice, sheriff)
	if not bravery.get("used", false) or sheriff.current_bp != 100:
		errors.append("Brave Juice must grant Bravery only up to the existing cap")
	sheriff.current_bp = 100
	var blocked_juice: Dictionary = BattleItemUse.apply(juice, sheriff)
	if blocked_juice.get("used", true) or sheriff.current_bp != 100:
		errors.append("Brave Juice must refuse a target already at the Bravery cap")
	var start_speed: int = sheriff.effective_speed()
	var cube: Dictionary = BattleItemUse.apply(sugar, sheriff)
	if not cube.get("used", false) or not cube.get("speed_changed", false):
		errors.append("Sugar Cube must apply a speed bonus")
	if sheriff.effective_speed() != start_speed + 7:
		errors.append("Sugar Cube must grant +7 speed with no invented speed cap")
	sheriff.queue_free()


func _check_live_item_use(errors: PackedStringArray) -> void:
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

	var encounter: Resource = load("res://Resources/BattleEncounters/FirstSnakeEncounter.tres")
	battle.start_battle(1, encounter)
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Item use test must reach a player turn")
		game.queue_free()
		return

	var user: BattleActor = battle.current_actor
	var ally: BattleActor = _other_living_player(battle, user)
	var potion: BattleItemData = load("res://Resources/BattleItems/HealingPotion.tres") as BattleItemData
	var juice: BattleItemData = load("res://Resources/BattleItems/BraveJuice.tres") as BattleItemData
	var sugar: BattleItemData = load("res://Resources/BattleItems/SugarCube.tres") as BattleItemData
	if user == null or ally == null or potion == null or juice == null or sugar == null:
		errors.append("Item use test must find the current player, an ally, and the three items")
		game.queue_free()
		return

	battle.party_inventory.add_item(potion)
	battle.party_inventory.add_item(juice)
	battle.party_inventory.add_item(sugar)
	battle.battle_ui.show_item_list(battle.party_inventory)
	await process_frame
	battle.battle_ui.click_listed_item(0)
	await process_frame
	if battle.menu_mode != "targeting":
		errors.append("Choosing an owned item must enter targeting")
	if battle.target_candidates.size() != battle.player_actors.size():
		errors.append("Item targeting must include every living friendly unit")
	if not battle.target_candidates.has(user):
		errors.append("Item targeting must include the user")
	var desc_label: Label = battle.battle_ui.get_node_or_null("%DescriptionLabel") as Label
	if desc_label == null or desc_label.text != "Select a target.":
		errors.append("Item targeting must ask to select a target")

	user.current_hp = user.unit_data.max_hp
	var owned_before_refuse: int = battle.party_inventory.owned_items().size()
	battle.use_item(user, user, potion)
	await process_frame
	if battle.party_inventory.owned_items().size() != owned_before_refuse:
		errors.append("A refused Healing Potion must not be consumed")
	if battle.current_actor != user:
		errors.append("A refused item use must not spend the turn")

	user.current_hp = user.unit_data.max_hp - 20
	battle.party_inventory.add_item(potion)
	battle.use_item(user, user, potion)
	await process_frame
	if user.current_hp != mini(user.unit_data.max_hp, user.unit_data.max_hp - 20 + 25):
		errors.append("Healing Potion must restore 25 health without exceeding max health")
	if not _owns(battle, "healing_potion"):
		errors.append("A second Healing Potion copy must stay in the inventory")
	if battle.current_actor != user or battle.menu_mode != "main":
		errors.append("Using an item must keep the same unit's turn")

	ally.current_bp = 50
	battle.use_item(user, ally, juice)
	await process_frame
	if ally.current_bp != 90:
		errors.append("Brave Juice must grant 40 Bravery")
	if _owns(battle, "brave_juice"):
		errors.append("A successful Brave Juice must consume one copy")
	if battle.current_actor != user or battle.menu_mode != "main":
		errors.append("A second different item must keep the same unit's turn")

	var owned_before_repeat: int = battle.party_inventory.owned_items().size()
	user.current_hp = user.unit_data.max_hp - 20
	battle.use_item(user, user, potion)
	await process_frame
	if battle.party_inventory.owned_items().size() != owned_before_repeat:
		errors.append("A second Healing Potion in the same turn must not be consumed")
	if user.current_hp != user.unit_data.max_hp - 20:
		errors.append("A second Healing Potion in the same turn must not heal again")
	if battle.current_actor != user:
		errors.append("A refused second use of the same item must not end the turn")

	var ally_speed: int = ally.effective_speed()
	battle.use_item(user, ally, sugar)
	await process_frame
	if ally.effective_speed() != ally_speed + 7:
		errors.append("Sugar Cube must grant +7 speed")
	if ally.speed_bonus_turns != 3:
		errors.append("Sugar Cube must last 3 turns")
	if _owns(battle, "sugar_cube"):
		errors.append("A successful Sugar Cube must consume one copy")
	if battle.current_actor != user or battle.menu_mode != "main":
		errors.append("After using items, the same unit must still be able to act")

	var attack_btn: BaseButton = battle.battle_ui.get_node_or_null("%AttackButton") as BaseButton
	if attack_btn == null:
		errors.append("Attack must stay available after item use")
	else:
		attack_btn.pressed.emit()
		await process_frame
		if battle.menu_mode != "moves":
			errors.append("After using items, the unit must still be able to attack")

	game.queue_free()


func _player_from(data: BattleUnitData) -> BattleActor:
	var actor := BattleActor.new()
	actor.unit_data = data.duplicate(true) as BattleUnitData
	actor.add_to_group("battle_players")
	actor.current_hp = actor.unit_data.max_hp
	actor.current_bp = actor.unit_data.max_bp
	root.add_child(actor)
	return actor


func _other_living_player(battle: BattleController, user: BattleActor) -> BattleActor:
	for player in battle.player_actors:
		if player != null and player != user and not player.is_defeated():
			return player
	return null


func _owns(battle: BattleController, item_id: String) -> bool:
	if battle.party_inventory == null:
		return false
	for item in battle.party_inventory.owned_items():
		if item != null and item.id == item_id:
			return true
	return false


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode == "main":
			return true
		await process_frame
	return false


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_ITEM_USE_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_ITEM_USE_TEST: " + e)
		quit(1)
