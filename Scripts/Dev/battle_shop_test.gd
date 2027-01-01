extends SceneTree

## Headless every-fifth-wave shop test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_shop_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	_check_schedule_and_prices(errors)
	await _check_shop_after_wave_five(errors)
	await _check_done_without_buying(errors)
	await _check_shift_four_skip(errors)
	_finish(errors)


func _check_schedule_and_prices(errors: PackedStringArray) -> void:
	if BattleShopSchedule.is_shop_after_wave(4) or not BattleShopSchedule.is_shop_after_wave(5):
		errors.append("The shop must open after waves 5, 10, 15, and so on")
	if not BattleShopSchedule.is_shop_after_wave(10) or BattleShopSchedule.is_shop_after_wave(6):
		errors.append("Wave 6 must stay a combat wave")
	var potion: BattleItemData = load("res://Resources/BattleItems/HealingPotion.tres") as BattleItemData
	var juice: BattleItemData = load("res://Resources/BattleItems/BraveJuice.tres") as BattleItemData
	var sugar: BattleItemData = load("res://Resources/BattleItems/SugarCube.tres") as BattleItemData
	var revival: BattleItemData = load("res://Resources/BattleItems/RevivalStone.tres") as BattleItemData
	if revival == null or revival.display_name != "Revival Stone" or BattleShopStock.price_for(revival) != 240:
		errors.append("Revival Stone must be sold in the shop for 240 gold")
	for _i in range(16):
		var potion_price: int = BattleShopStock.price_for(potion)
		var juice_price: int = BattleShopStock.price_for(juice)
		var sugar_price: int = BattleShopStock.price_for(sugar)
		if potion_price < 10 or potion_price > 15:
			errors.append("Healing Potion shop price must stay in 10-15")
			break
		if juice_price < 8 or juice_price > 14:
			errors.append("Brave Juice shop price must stay in 8-14")
			break
		if sugar_price < 22 or sugar_price > 36:
			errors.append("Sugar Cube shop price must stay in 22-36")
			break
	var listings: Array[Dictionary] = BattleShopStock.roll_listings()
	if listings.size() < 3 or listings.size() > 5:
		errors.append("The shop must show a random 3 to 5 items")
	var revival_count := 0
	for listing in listings:
		var listed: BattleItemData = listing.get("item") as BattleItemData
		if listed != null and listed.id == "revival_stone":
			revival_count += 1
			if int(listing.get("price", 0)) != 240:
				errors.append("Revival Stone shop price must stay 240")
	if revival_count != 1:
		errors.append("The shop must list exactly one Revival Stone")


func _check_shop_after_wave_five(errors: PackedStringArray) -> void:
	var texture: Texture2D = load("res://Assets/Characters/ShopGoblin/ShopGoblin.png") as Texture2D
	if texture == null or texture.get_width() != 16 or texture.get_height() != 16:
		errors.append("Shop goblin must use the 16x16 ShopGoblin.png placeholder")
		return

	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	var battle: BattleController = game as BattleController
	var transition: BattleWaveTransition = game.get_node_or_null("BattleWaveTransition") as BattleWaveTransition
	var shop: BattleShopEncounter = game.get_node_or_null("BattleShopEncounter") as BattleShopEncounter
	if battle == null or transition == null or shop == null:
		errors.append("Battle must keep the wave transition and shop encounter")
		game.queue_free()
		return

	battle.start_battle()
	await process_frame
	await process_frame
	battle.wave_manager.current_wave_number = 5
	for enemy in battle.enemy_actors:
		if enemy != null:
			enemy.current_hp = 0
			enemy.visible = false
	battle.handle_wave_won()
	await process_frame
	await process_frame

	var banner: BattleWaveBanner = transition.banner()
	if banner == null or banner.banner_text() != "Shop":
		errors.append("After wave 5, the between-wave banner must say Shop")

	var started: int = Time.get_ticks_msec()
	while transition.is_playing() and float(Time.get_ticks_msec() - started) / 1000.0 < 9.0:
		await process_frame
	if not shop.is_open():
		errors.append("After the Shop banner, the shop encounter must open")
		game.queue_free()
		return
	if battle.wave_manager.current_wave_number != 5:
		errors.append("The shop must replace the next combat wave")

	var goblin: BattleShopGoblin = shop.goblin()
	var spawn: Node2D = game.get_node_or_null("BattleSpawnPoints/EnemyPoint1") as Node2D
	if goblin == null or spawn == null:
		errors.append("Shop goblin must spawn on EnemyPoint1")
	elif goblin.global_position.distance_to(spawn.global_position) > 0.5:
		errors.append("Shop goblin must pop up on EnemyPoint1")
	elif goblin.click_text() != "Click Me":
		errors.append("Shop goblin must show only Click Me under him")
	elif goblin.get_node_or_null("HealthBar") != null:
		errors.append("Shop goblin must not have a health bar")
	elif goblin.sprite_scale() != Vector2(4, 4):
		errors.append("Shop goblin must scale 4x like the other 16x16 placeholders")

	await process_frame
	if _visible_combat_enemies(game) > 0:
		errors.append("The shop must clear combat enemies")
	if not _party_on_spawn_points(game, battle):
		errors.append("The shop must place the party on the combat zone markers")
	if goblin != null and _goblin_overlaps_party(goblin, battle):
		errors.append("The shop goblin must not overlap party sprites")

	var turn_strip: CanvasItem = battle.battle_ui.get_node_or_null("%TurnOrderStrip") as CanvasItem
	if turn_strip != null and turn_strip.visible:
		errors.append("The shop must hide turn order")

	if battle.battle_ui.shop_gold_text() != BattleShopList.gold_text_for(battle.party_gold.amount):
		errors.append("When the shop opens, the description box must show gold earned so far")
	if battle.battle_ui.listed_shop_texts().size() != 0:
		errors.append("The shop listings must stay closed until the shopkeeper is clicked")

	_click_goblin(game, goblin)
	await process_frame
	await process_frame
	if not shop.is_shop_panel_open():
		errors.append("Clicking the shopkeeper must open the shop in the description box")
	var listed: PackedStringArray = battle.battle_ui.listed_shop_texts()
	if listed.size() < 3 or listed.size() > 5:
		errors.append("The open shop must show 3 to 5 shop listings")
	elif not listed[0].begins_with("1. "):
		errors.append("Shop listings must be numbered")
	elif listed[0].split(" ").size() < 3:
		errors.append("Each shop listing must show its price")
	if battle.battle_ui.shop_gold_text() != BattleShopList.gold_text_for(battle.party_gold.amount):
		errors.append("The open shop must keep showing gold earned so far")
	var done_label: Label = battle.battle_ui.shop_done_label()
	if done_label == null or done_label.text != "Done":
		errors.append("The shop description box must show a Done button")
	elif done_label.label_settings == null or done_label.label_settings.font == null:
		errors.append("Done must use the Aseprite description font")
	elif not done_label.label_settings.font_color.is_equal_approx(Color("#b4947d")):
		errors.append("Done must use fill #b4947d")
	elif not done_label.modulate.is_equal_approx(Color(0.62, 0.62, 0.62, 1.0)):
		errors.append("Done must use the Attack-menu ready grey modulate 0.62")
	elif done_label.label_settings.outline_size != 0:
		errors.append("Done must not cover the fill with an outline")
	elif not done_label.label_settings.shadow_color.is_equal_approx(Color("#594235")):
		errors.append("Done must use shadow #594235")

	var listing: Dictionary = shop.listings()[0]
	var price: int = int(listing.get("price", 0))
	var item: BattleItemData = listing.get("item") as BattleItemData
	battle.party_gold.reset()
	var owned_before: int = battle.party_inventory.owned_items().size()
	if shop.buy_listing(0):
		errors.append("A shop listing must not sell when gold is too low")
	if battle.party_inventory.owned_items().size() != owned_before:
		errors.append("A failed shop purchase must not add the item")
	battle.party_gold.add(price)
	if not shop.buy_listing(0):
		errors.append("A shop listing must sell when gold is enough")
	if battle.party_gold.amount != 0:
		errors.append("Buying must spend the listing price")
	if item == null or battle.party_inventory.owned_items().size() != owned_before + 1:
		errors.append("Buying must add the item to inventory")

	battle.battle_ui.click_shop_done()
	await process_frame
	if shop.is_open():
		errors.append("Done must close the shop")
	var leave_started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - leave_started) / 1000.0 < 16.0:
		if battle.wave_manager.current_wave_number >= 6 and battle.battle_active:
			break
		await process_frame
	if battle.wave_manager.current_wave_number != 6:
		errors.append("Done must advance to the next wave")
	if not battle.battle_active:
		errors.append("Done must start the next combat wave")
	if goblin != null and goblin.visible:
		errors.append("Done must hide the shop goblin")

	game.queue_free()


func _check_done_without_buying(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn for the Done skip-buy check")
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	var battle: BattleController = game as BattleController
	var transition: BattleWaveTransition = game.get_node_or_null("BattleWaveTransition") as BattleWaveTransition
	var shop: BattleShopEncounter = game.get_node_or_null("BattleShopEncounter") as BattleShopEncounter
	if battle == null or transition == null or shop == null:
		errors.append("Done skip-buy check needs the shop encounter")
		game.queue_free()
		return

	battle.start_battle()
	await process_frame
	await process_frame
	battle.wave_manager.current_wave_number = 5
	for enemy in battle.enemy_actors:
		if enemy != null:
			enemy.current_hp = 0
			enemy.visible = false
	battle.handle_wave_won()
	await process_frame
	await process_frame
	var started: int = Time.get_ticks_msec()
	while transition.is_playing() and float(Time.get_ticks_msec() - started) / 1000.0 < 9.0:
		await process_frame
	if not shop.is_open():
		errors.append("The shop must open before Done can be used")
		game.queue_free()
		return
	_click_goblin(game, shop.goblin())
	await process_frame
	await process_frame
	var owned_before: int = battle.party_inventory.owned_items().size()
	battle.battle_ui.click_shop_done()
	await process_frame
	var leave_started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - leave_started) / 1000.0 < 16.0:
		if battle.wave_manager.current_wave_number >= 6 and battle.battle_active:
			break
		await process_frame
	if battle.wave_manager.current_wave_number != 6:
		errors.append("Done must start wave 6 even when nothing is bought")
	if battle.party_inventory.owned_items().size() != owned_before:
		errors.append("Leaving with Done must not require a purchase")
	game.queue_free()


func _check_shift_four_skip(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn for the Shift+4 shop skip")
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	var battle: BattleController = game as BattleController
	var transition: BattleWaveTransition = game.get_node_or_null("BattleWaveTransition") as BattleWaveTransition
	var shop: BattleShopEncounter = game.get_node_or_null("BattleShopEncounter") as BattleShopEncounter
	var skip: BattleShopSkipHotkey = game.get_node_or_null("BattleShopSkipHotkey") as BattleShopSkipHotkey
	if battle == null or transition == null or shop == null or skip == null:
		errors.append("Shift+4 shop skip needs the isolated skip hotkey")
		game.queue_free()
		return

	battle.start_battle()
	await process_frame
	await process_frame
	if battle.wave_manager.current_wave_number != 1:
		errors.append("Shift+4 skip test must start on wave 1")
		game.queue_free()
		return

	_press_shift_four()
	await process_frame
	await process_frame
	var banner: BattleWaveBanner = transition.banner()
	if banner == null or banner.banner_text() != "Shop":
		errors.append("Shift+4 from wave 1 must jump to the shop after wave 5")
	var started: int = Time.get_ticks_msec()
	while transition.is_playing() and float(Time.get_ticks_msec() - started) / 1000.0 < 9.0:
		await process_frame
	if not shop.is_open():
		errors.append("Shift+4 from wave 1 must open the shop after wave 5")
	if battle.wave_manager.current_wave_number != 5:
		errors.append("Shift+4 from wave 1 must treat the cleared wave as wave 5")
	game.queue_free()
	await process_frame

	game = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	battle = game as BattleController
	transition = game.get_node_or_null("BattleWaveTransition") as BattleWaveTransition
	shop = game.get_node_or_null("BattleShopEncounter") as BattleShopEncounter
	if battle == null or transition == null or shop == null:
		errors.append("Shift+4 wave 6 skip needs the shop encounter")
		game.queue_free()
		return
	battle.start_battle()
	await process_frame
	await process_frame
	battle.wave_manager.current_wave_number = 6
	_press_shift_four()
	await process_frame
	await process_frame
	banner = transition.banner()
	if banner == null or banner.banner_text() != "Shop":
		errors.append("Shift+4 from wave 6 must jump to the shop after wave 10")
	started = Time.get_ticks_msec()
	while transition.is_playing() and float(Time.get_ticks_msec() - started) / 1000.0 < 9.0:
		await process_frame
	if not shop.is_open():
		errors.append("Shift+4 from wave 6 must open the shop after wave 10")
	if battle.wave_manager.current_wave_number != 10:
		errors.append("Shift+4 from wave 6 must treat the cleared wave as wave 10")
	game.queue_free()


func _visible_combat_enemies(game: Node) -> int:
	var count: int = 0
	for node in game.get_tree().get_nodes_in_group("battle_enemies"):
		if node == null or node.is_queued_for_deletion():
			continue
		if game.is_ancestor_of(node) and node is CanvasItem and (node as CanvasItem).visible:
			count += 1
	return count


func _party_on_spawn_points(game: Node, battle: BattleController) -> bool:
	var sheriff: Node2D = game.get_node_or_null("Sheriff") as Node2D
	var deputy: Node2D = game.get_node_or_null("Deputy") as Node2D
	var point1: Node2D = game.get_node_or_null("BattleSpawnPoints/PlayerPoint1") as Node2D
	var point2: Node2D = game.get_node_or_null("BattleSpawnPoints/PlayerPoint2") as Node2D
	if sheriff == null or deputy == null or point1 == null or point2 == null:
		return false
	return sheriff.global_position.distance_to(point1.global_position) <= 0.5 and deputy.global_position.distance_to(point2.global_position) <= 0.5


func _goblin_overlaps_party(goblin: BattleShopGoblin, battle: BattleController) -> bool:
	for actor in battle.player_actors:
		if actor == null or not actor.visible:
			continue
		if goblin.global_position.distance_to(actor.global_position) < 48.0:
			return true
	return false


func _click_goblin(game: Node, goblin: BattleShopGoblin) -> void:
	if goblin == null:
		return
	var camera: Camera2D = game.get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		return
	var viewport_size: Vector2 = root.get_visible_rect().size
	var screen: Vector2 = (goblin.global_position - camera.get_screen_center_position()) * camera.zoom + viewport_size * 0.5
	var position: Vector2 = screen
	var window_size: Vector2 = Vector2(DisplayServer.window_get_size())
	if window_size.x > 0.0 and window_size.y > 0.0 and viewport_size.x > 0.0 and viewport_size.y > 0.0:
		position = Vector2(screen.x * window_size.x / viewport_size.x, screen.y * window_size.y / viewport_size.y)
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	Input.parse_input_event(motion)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = position
	press.global_position = position
	Input.parse_input_event(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = position
	release.global_position = position
	Input.parse_input_event(release)


func _press_shift_four() -> void:
	var press := InputEventKey.new()
	press.keycode = KEY_4
	press.physical_keycode = KEY_4
	press.pressed = true
	press.shift_pressed = true
	Input.parse_input_event(press)
	var release := InputEventKey.new()
	release.keycode = KEY_4
	release.physical_keycode = KEY_4
	release.pressed = false
	release.shift_pressed = true
	Input.parse_input_event(release)


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_SHOP_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_SHOP_TEST: " + e)
		quit(1)
