extends SceneTree

## Headless two-column shop layout test — run:
## Godot --path . --headless -s res://Scripts/Dev/shop_two_column_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_layout(errors, 4)
	await _check_layout(errors, 5)
	_finish(errors)


func _check_layout(errors: PackedStringArray, count: int) -> void:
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
	var listings: Array[Dictionary] = _longest_listings(count)
	battle.battle_ui.show_shop_list(listings, 240)
	await process_frame
	await process_frame

	var shop_list: BattleShopList = battle.battle_ui.get_node_or_null("HudRoot/ShopList") as BattleShopList
	if shop_list == null:
		errors.append("The shop must keep ShopList inside the description box")
		game.queue_free()
		return
	var gold: Label = shop_list.get_node_or_null("ShopGold") as Label
	if gold == null or not gold.visible or gold.text != "Gold: 240":
		errors.append("The shop must keep the gold line at the top")
	elif gold.position.y > 1.0:
		errors.append("The gold line must stay at the top of the shop")

	var box: Rect2 = shop_list.get_global_rect()
	var previous: Label = null
	for i in range(count):
		var label: Label = shop_list.line_label(i)
		var expected: String = "%d. %s" % [i + 1, BattleShopStock.listing_text(listings[i])]
		if label == null:
			errors.append("Shop listing %d must stay a ShopLine label" % (i + 1))
			continue
		if label.text != expected:
			errors.append("Shop listing %d must read '%s'" % [i + 1, expected])
		if not _fits_inside(label.get_global_rect(), box):
			errors.append("Shop listing %d must not clip or leave the description box" % (i + 1))
		if label.size.x > label.get_minimum_size().x + 2.0:
			errors.append("Shop listing %d must stay clickable on its own text" % (i + 1))
		if previous != null and _rects_overlap(previous.get_global_rect(), label.get_global_rect()):
			errors.append("Shop listings must not overlap")
		previous = label
		var row: int = i / 2
		var col: int = i % 2
		var row_mate: Label = shop_list.line_label(row * 2)
		if col == 1 and row_mate != null:
			if label.global_position.x <= row_mate.global_position.x + 8.0:
				errors.append("Even shop listings must sit in the right column")
			if absf(label.global_position.y - row_mate.global_position.y) > 1.0:
				errors.append("Shop listings on the same row must share a line")
		if i >= 2:
			var above: Label = shop_list.line_label(i - 2)
			if above != null and label.global_position.y <= above.global_position.y + 4.0:
				errors.append("Later shop listings must sit on the next row")
	if count == 5:
		var fifth: Label = shop_list.line_label(4)
		var first: Label = shop_list.line_label(0)
		if fifth != null and first != null and absf(fifth.global_position.x - first.global_position.x) > 1.0:
			errors.append("A fifth shop item must sit on the third row at the left")

	var done: Button = shop_list.done_button()
	var done_label: Label = shop_list.done_label()
	var last_item: Label = shop_list.line_label(count - 1)
	if done == null or done_label == null or done_label.text != "Done":
		errors.append("Done must stay alone under the shop items")
	elif last_item != null:
		if done.global_position.y < last_item.get_global_rect().end.y - 0.5:
			errors.append("Done must sit on the line below the shop items")
		if _rects_overlap(done.get_global_rect(), last_item.get_global_rect()):
			errors.append("Done must not overlap a shop item")
		if gold != null and _rects_overlap(done.get_global_rect(), gold.get_global_rect()):
			errors.append("Done must not overlap the gold line")
		if not _fits_inside(done.get_global_rect(), box):
			errors.append("Done must not clip or leave the description box")
		if done.size.x > done_label.get_minimum_size().x + 4.0:
			errors.append("Done must stay clickable on its own text")

	game.queue_free()
	await process_frame


func _longest_listings(count: int) -> Array[Dictionary]:
	var potion: BattleItemData = load("res://Resources/BattleItems/HealingPotion.tres") as BattleItemData
	var juice: BattleItemData = load("res://Resources/BattleItems/BraveJuice.tres") as BattleItemData
	var sugar: BattleItemData = load("res://Resources/BattleItems/SugarCube.tres") as BattleItemData
	var revival: BattleItemData = load("res://Resources/BattleItems/RevivalStone.tres") as BattleItemData
	var listings: Array[Dictionary] = [
		{"item": potion, "price": 15},
		{"item": revival, "price": 240},
		{"item": sugar, "price": 36},
		{"item": juice, "price": 14},
	]
	if count >= 5:
		listings.append({"item": potion, "price": 15})
	return listings


func _fits_inside(inner: Rect2, outer: Rect2) -> bool:
	return inner.position.x >= outer.position.x - 0.5 \
		and inner.position.y >= outer.position.y - 0.5 \
		and inner.end.x <= outer.end.x + 0.5 \
		and inner.end.y <= outer.end.y + 0.5


func _rects_overlap(a: Rect2, b: Rect2) -> bool:
	return a.intersects(b)


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("SHOP_TWO_COLUMN_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("SHOP_TWO_COLUMN_TEST: " + e)
		quit(1)
