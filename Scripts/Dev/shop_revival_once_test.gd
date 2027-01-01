extends SceneTree

## Headless shop Revival Stone uniqueness test — run:
## Godot --path . --headless -s res://Scripts/Dev/shop_revival_once_test.gd

const SHOP_ROLLS := 2000


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	var saw_repeat_other := false
	var saw_three := false
	var saw_four := false
	var saw_five := false
	for _i in range(SHOP_ROLLS):
		var listings: Array[Dictionary] = BattleShopStock.roll_listings()
		if listings.size() < 3 or listings.size() > 5:
			errors.append("The shop must still show a random 3 to 5 items")
			break
		if listings.size() == 3:
			saw_three = true
		elif listings.size() == 4:
			saw_four = true
		elif listings.size() == 5:
			saw_five = true
		var revival_count := 0
		var seen_other: Dictionary = {}
		for listing in listings:
			var item: BattleItemData = listing.get("item") as BattleItemData
			if item == null:
				errors.append("A shop listing must keep its item")
				break
			if item.id == "revival_stone":
				revival_count += 1
				if int(listing.get("price", 0)) != 240:
					errors.append("Revival Stone shop price must stay 240")
					break
			elif seen_other.has(item.id):
				saw_repeat_other = true
			else:
				seen_other[item.id] = true
		if revival_count != 1:
			errors.append("Each shop must list exactly one Revival Stone")
			break
		if not errors.is_empty():
			break
	if not saw_three or not saw_four or not saw_five:
		errors.append("Many shop rolls must still produce 3, 4, and 5 listings")
	if not saw_repeat_other:
		errors.append("Other shop items must still be allowed to repeat")
	_finish(errors)


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("SHOP_REVIVAL_ONCE_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("SHOP_REVIVAL_ONCE_TEST: " + e)
		quit(1)
