extends SceneTree

## Headless default-text look test — run:
## Godot --path . --headless -s res://Scripts/Dev/default_text_look_test.gd

const READY_MODULATE := Color(0.62, 0.62, 0.62, 1.0)
const FILL := Color("#b4947d")
const SHADOW := Color("#594235")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_main_menu(errors)
	await _check_battle_text(errors)
	_finish(errors)


func _check_main_menu(errors: PackedStringArray) -> void:
	var menu_scene: PackedScene = load("res://Scenes/MainMenu.tscn")
	if menu_scene == null:
		errors.append("Failed to load MainMenu.tscn")
		return
	var menu: Node = menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	var marker: Node = menu.get_node_or_null("GameVersionMarker")
	var version_label: Label = null
	if marker != null and marker.has_method("marker_label"):
		version_label = marker.marker_label()
	_expect_menu_look(version_label, "The version marker", errors)
	if menu.get_node_or_null("%ComingSoonLabel") != null or _scene_has_text(menu, "Campaign coming soon."):
		errors.append("The main menu must not show Campaign coming soon")
	var play_btn: BaseButton = menu.get_node_or_null("%PlayButton") as BaseButton
	if play_btn == null or not play_btn.disabled:
		errors.append("PLAY must stay greyed out")
	menu.queue_free()
	await process_frame


func _check_battle_text(errors: PackedStringArray) -> void:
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
	battle.start_battle()
	await process_frame
	await process_frame
	var wait_player_turn: int = 0
	while battle.battle_active and battle.current_actor != null and not battle.player_actors.has(battle.current_actor) and wait_player_turn < 90:
		await create_timer(0.15).timeout
		wait_player_turn += 1
	var name_label: Label = battle.battle_ui.get_node_or_null("%NameLabel") as Label
	var desc_label: Label = battle.battle_ui.get_node_or_null("%DescriptionLabel") as Label
	var hp_label: Label = battle.battle_ui.get_node_or_null("%HpValueLabel") as Label
	_expect_default_look(name_label, "The HUD name slot", errors)
	_expect_default_look(desc_label, "The description box", errors)
	if hp_label == null or hp_label.label_settings == null or not hp_label.label_settings.font_color.is_equal_approx(Color("#ffffff")):
		errors.append("HUD HP numbers must stay white")
	elif not hp_label.modulate.is_equal_approx(Color.WHITE):
		errors.append("HUD HP numbers must not pick up the default grey modulate")
	var dialogue: Label = game.get_node_or_null("DialogueBox/Panel/DialogueText") as Label
	_expect_default_look(dialogue, "Dialogue text", errors)

	battle.battle_ui.show_info("Combat messages appear here.")
	await process_frame
	_expect_default_look(desc_label, "Battle messages", errors)

	if battle.current_actor != null:
		battle.battle_ui.show_inspect(battle.current_actor)
		await process_frame
		_expect_default_look(desc_label, "Inspect text", errors)
		if battle.current_actor.unit_data != null:
			battle.battle_ui.show_passive_info("Passive description")
			await process_frame
			_expect_default_look(desc_label, "Passive descriptions", errors)
			battle.battle_ui.show_move_buttons(battle.current_actor.unit_data.moves, battle.current_actor)
			await process_frame
			var ready_line: Label = battle.battle_ui.get_node_or_null("HudRoot/MoveList/MoveLines/MoveLine1") as Label
			_expect_default_look(ready_line, "Available Attack-menu moves", errors)

	battle.battle_ui.show_item_list(battle.party_inventory)
	await process_frame
	var empty_line: Label = battle.battle_ui.get_node_or_null("HudRoot/ItemList/ItemLines/ItemEmptyLine") as Label
	_expect_default_look(empty_line, "The Items menu", errors)

	var shop: BattleShopEncounter = game.get_node_or_null("BattleShopEncounter") as BattleShopEncounter
	if shop != null:
		shop.open_shop()
		shop.open_shop_panel()
		await process_frame
		var gold: Label = battle.battle_ui.get_node_or_null("HudRoot/ShopList/ShopGold") as Label
		var done: Label = battle.battle_ui.shop_done_label()
		var listing: Label = battle.battle_ui.get_node_or_null("HudRoot/ShopList/ShopLines/ShopLine1") as Label
		_expect_default_look(gold, "Shop gold", errors)
		_expect_default_look(done, "Shop Done", errors)
		_expect_default_look(listing, "Shop listings", errors)
	game.queue_free()


func _expect_menu_look(label: Label, title: String, errors: PackedStringArray) -> void:
	if label == null or label.label_settings == null:
		errors.append("%s must use the shared menu label settings" % title)
		return
	if not label.label_settings.font_color.is_equal_approx(FILL):
		errors.append("%s must use fill #b4947d" % title)
	elif not label.modulate.is_equal_approx(Color.WHITE):
		errors.append("%s must keep the lighter 1.13.2 look with no grey modulate" % title)
	elif label.label_settings.shadow_color != SHADOW or label.label_settings.outline_size != 0:
		errors.append("%s must keep shadow #594235 and outline 0" % title)


func _expect_default_look(label: Label, title: String, errors: PackedStringArray) -> void:
	if label == null or label.label_settings == null:
		errors.append("%s must use the shared default label settings" % title)
		return
	if not label.label_settings.font_color.is_equal_approx(FILL):
		errors.append("%s must use fill #b4947d" % title)
	elif not label.modulate.is_equal_approx(READY_MODULATE):
		errors.append("%s must use grey modulate 0.62 over the whole line" % title)
	elif label.label_settings.shadow_color != SHADOW or label.label_settings.outline_size != 0:
		errors.append("%s must keep shadow #594235 and outline 0" % title)
	elif label.modulate.r < 0.61 or label.modulate.r > 0.63:
		errors.append("%s must not be darkened twice" % title)


func _scene_has_text(node: Node, text: String) -> bool:
	if node == null:
		return false
	if node is Label and (node as Label).text == text:
		return true
	for child in node.get_children():
		if _scene_has_text(child, text):
			return true
	return false


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("DEFAULT_TEXT_LOOK_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("DEFAULT_TEXT_LOOK_TEST: " + e)
		quit(1)
