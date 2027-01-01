extends SceneTree

## Headless battle items menu test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_items_menu_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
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
	if battle == null or battle.battle_ui == null:
		errors.append("game.tscn root must stay BattleController with BattleUI")
		_finish(errors)
		return

	battle.start_battle()
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Items menu test must reach a player turn")
		_finish(errors)
		return

	var attack_btn: BaseButton = battle.battle_ui.get_node_or_null("%AttackButton") as BaseButton
	var item_btn: BaseButton = battle.battle_ui.get_node_or_null("%ItemButton") as BaseButton
	var desc_label: Label = battle.battle_ui.get_node_or_null("%DescriptionLabel") as Label
	var item_list: Control = battle.battle_ui.get_node_or_null("HudRoot/ItemList") as Control
	var settings_btn: BaseButton = battle.battle_ui.get_node_or_null("%SettingsButton") as BaseButton
	var settings_menu: SettingsMenu = game.get_node_or_null("SettingsMenu") as SettingsMenu
	if attack_btn == null or item_btn == null or desc_label == null:
		errors.append("Battle HUD must keep Attack, Items, and the description box")
		_finish(errors)
		return
	if item_list == null:
		errors.append("BattleUI must create a description-box item list")
		_finish(errors)
		return
	if battle.party_inventory == null or not battle.party_inventory.is_empty():
		errors.append("Party inventory must start empty")
	if item_btn.disabled:
		errors.append("Items must be available on a player turn")
	if item_btn.position.distance_to(Vector2(156, 485)) > 0.5:
		errors.append("Items must stay at saved (156, 485)")
	if attack_btn.position.distance_to(Vector2(156, 440)) > 0.5:
		errors.append("Attack must stay at saved (156, 440)")
	if desc_label.position.distance_to(Vector2(287, 418)) > 0.5:
		errors.append("Description box must stay at saved (287, 418)")
	if item_list.position.distance_to(BattleHudLayout.DESCRIPTION_LABEL.position) > 0.5:
		errors.append("Item list must sit inside the saved description box")

	item_btn.pressed.emit()
	await process_frame
	if battle.menu_mode != "items":
		errors.append("Items must open the items menu")
	if not attack_btn.visible or not item_btn.visible:
		errors.append("Attack and Items must stay visible while items are listed")
	if item_btn.position.distance_to(Vector2(156, 485)) > 0.5:
		errors.append("Items must stay at saved (156, 485) after opening items")
	var listed: PackedStringArray = battle.battle_ui.listed_item_texts()
	if listed.size() != 1 or listed[0] != "No Items Available":
		errors.append("An empty party inventory must show exactly No Items Available")
	var empty_line: Label = battle.battle_ui.get_node_or_null("HudRoot/ItemList/ItemLines/ItemEmptyLine") as Label
	if empty_line == null or empty_line.text != "No Items Available":
		errors.append("Empty items text must use the description-box item list")
	elif empty_line.label_settings == null or empty_line.label_settings.font == null:
		errors.append("No Items Available must use the Aseprite description font")
	elif not empty_line.label_settings.font_color.is_equal_approx(Color("#b4947d")):
		errors.append("No Items Available must use fill #b4947d")
	elif not empty_line.modulate.is_equal_approx(Color(0.62, 0.62, 0.62, 1.0)):
		errors.append("No Items Available must use the Attack-menu ready grey modulate 0.62")
	elif empty_line.label_settings.outline_size != 0:
		errors.append("No Items Available must not cover the fill with an outline")
	elif not empty_line.label_settings.shadow_color.is_equal_approx(Color("#594235")):
		errors.append("No Items Available must use shadow #594235")

	attack_btn.pressed.emit()
	await process_frame
	if battle.menu_mode != "moves":
		errors.append("Attack must reopen the move list after Items")
	if battle.battle_ui.listed_item_texts().size() != 0:
		errors.append("Opening moves must hide the items list")

	item_btn.pressed.emit()
	await process_frame
	if battle.menu_mode != "items":
		errors.append("Items must open from the move list")
	if battle.battle_ui.listed_move_texts().size() != 0:
		errors.append("Opening items must hide the move list")

	attack_btn.pressed.emit()
	await process_frame
	battle.battle_ui.click_listed_move(0)
	await process_frame
	if battle.menu_mode != "targeting":
		errors.append("Clicking a listed move must still continue into target selection")
	if desc_label.text != "Select a target.":
		errors.append("Target selection must still ask to select a target")

	if settings_btn == null or settings_menu == null:
		errors.append("Battle must keep Settings")
	else:
		settings_btn.pressed.emit()
		await process_frame
		if not settings_menu.is_menu_visible():
			errors.append("Settings must still open from battle")
		settings_menu.hide_menu()

	var toggle: BattleUiCombatToggle = game.get_node_or_null("BattleUiCombatToggle") as BattleUiCombatToggle
	if toggle == null:
		errors.append("Battle must keep the Q HUD toggle")
	else:
		toggle.q_state = BattleUiCombatToggle.QState.HIDDEN
		battle.battle_ui.set_combat_chrome_visible(false, false)
		await process_frame
		if item_btn.visible:
			errors.append("Q hide must still hide Items")
		if item_list.visible:
			errors.append("Q hide must still hide the items list")
		if settings_btn != null and not settings_btn.visible:
			errors.append("Q hide must still leave Settings visible")
		battle.battle_ui.set_combat_chrome_visible(true, false)

	game.queue_free()
	_finish(errors)


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor):
			return true
		await process_frame
	return false


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_ITEMS_MENU_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_ITEMS_MENU_TEST: " + e)
		quit(1)
