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
	_finish(errors)


func _check_schedule_and_prices(errors: PackedStringArray) -> void:
	if BattleShopSchedule.is_shop_after_wave(4) or not BattleShopSchedule.is_shop_after_wave(5):
		errors.append("The shop must open after waves 5, 10, 15, and so on")
	if not BattleShopSchedule.is_shop_after_wave(10) or BattleShopSchedule.is_shop_after_wave(6):
		errors.append("Wave 6 must stay a combat wave")
	var potion: BattleItemData = load("res://Resources/BattleItems/HealingPotion.tres") as BattleItemData
	var juice: BattleItemData = load("res://Resources/BattleItems/BraveJuice.tres") as BattleItemData
	var sugar: BattleItemData = load("res://Resources/BattleItems/SugarCube.tres") as BattleItemData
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
	while transition.is_playing() and float(Time.get_ticks_msec() - started) / 1000.0 < 6.0:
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

	var turn_strip: CanvasItem = battle.battle_ui.get_node_or_null("%TurnOrderStrip") as CanvasItem
	if turn_strip != null and turn_strip.visible:
		errors.append("The shop must hide turn order")

	await process_frame
	var listed: PackedStringArray = battle.battle_ui.listed_shop_texts()
	if listed.size() < 3 or listed.size() > 5:
		errors.append("The open shop must show 3 to 5 shop listings")
	elif listed[0].split(" ").size() < 2:
		errors.append("Each shop listing must show its price")
	var done_label: Label = battle.battle_ui.shop_done_label()
	if done_label == null or done_label.text != "Done":
		errors.append("The shop description box must show a Done button")
	elif done_label.label_settings == null or done_label.label_settings.font == null:
		errors.append("Done must use the Aseprite description font")
	elif not done_label.label_settings.font_color.is_equal_approx(Color("#b4947d")):
		errors.append("Done must use fill #b4947d")
	elif not done_label.label_settings.outline_color.is_equal_approx(Color("#4a2e22")):
		errors.append("Done must use outline #4a2e22")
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
	while float(Time.get_ticks_msec() - leave_started) / 1000.0 < 8.0:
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
	while transition.is_playing() and float(Time.get_ticks_msec() - started) / 1000.0 < 6.0:
		await process_frame
	if not shop.is_open():
		errors.append("The shop must open before Done can be used")
		game.queue_free()
		return
	var owned_before: int = battle.party_inventory.owned_items().size()
	battle.battle_ui.click_shop_done()
	await process_frame
	var leave_started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - leave_started) / 1000.0 < 8.0:
		if battle.wave_manager.current_wave_number >= 6 and battle.battle_active:
			break
		await process_frame
	if battle.wave_manager.current_wave_number != 6:
		errors.append("Done must start wave 6 even when nothing is bought")
	if battle.party_inventory.owned_items().size() != owned_before:
		errors.append("Leaving with Done must not require a purchase")
	game.queue_free()


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_SHOP_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_SHOP_TEST: " + e)
		quit(1)
