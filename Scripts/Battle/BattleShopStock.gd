class_name BattleShopStock
extends RefCounted

## Random shop listings from the current three items. Repeats are allowed.

const MIN_LISTINGS := 3
const MAX_LISTINGS := 5
const PRICE_RANGES := {
	"healing_potion": Vector2i(10, 15),
	"brave_juice": Vector2i(8, 14),
	"sugar_cube": Vector2i(22, 36),
}


static func roll_listings() -> Array[Dictionary]:
	var listings: Array[Dictionary] = []
	var items: Array[BattleItemData] = BattleItemCatalog.all_items()
	if items.is_empty():
		return listings
	var count: int = randi_range(MIN_LISTINGS, MAX_LISTINGS)
	for _i in range(count):
		var item: BattleItemData = items[randi() % items.size()]
		listings.append({
			"item": item,
			"price": price_for(item),
		})
	return listings


static func price_for(item: BattleItemData) -> int:
	if item == null or not PRICE_RANGES.has(item.id):
		return 0
	var price_range: Vector2i = PRICE_RANGES[item.id]
	return randi_range(price_range.x, price_range.y)


static func listing_text(listing: Dictionary) -> String:
	var item: BattleItemData = listing.get("item") as BattleItemData
	var price: int = int(listing.get("price", 0))
	if item == null:
		return ""
	return "%s  %d" % [item.display_name, price]
