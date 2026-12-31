class_name BattleShopStock
extends RefCounted

## Random shop listings. Revival Stone is always sold for 240 gold.

const MIN_LISTINGS := 3
const MAX_LISTINGS := 5
const PRICE_RANGES := {
	"healing_potion": Vector2i(10, 15),
	"brave_juice": Vector2i(8, 14),
	"sugar_cube": Vector2i(22, 36),
}
const FIXED_PRICES := {
	"revival_stone": 240,
}


static func roll_listings() -> Array[Dictionary]:
	var listings: Array[Dictionary] = []
	var items: Array[BattleItemData] = BattleItemCatalog.shop_items()
	if items.is_empty():
		return listings
	var count: int = randi_range(MIN_LISTINGS, MAX_LISTINGS)
	for _i in range(count):
		var item: BattleItemData = items[randi() % items.size()]
		listings.append({
			"item": item,
			"price": price_for(item),
		})
	_ensure_revival_stone(listings)
	return listings


static func price_for(item: BattleItemData) -> int:
	if item == null:
		return 0
	if FIXED_PRICES.has(item.id):
		return int(FIXED_PRICES[item.id])
	if not PRICE_RANGES.has(item.id):
		return 0
	var price_range: Vector2i = PRICE_RANGES[item.id]
	return randi_range(price_range.x, price_range.y)


static func _ensure_revival_stone(listings: Array[Dictionary]) -> void:
	var revival: BattleItemData = BattleItemCatalog.revival_stone()
	if revival == null or listings.is_empty():
		return
	for listing in listings:
		var item: BattleItemData = listing.get("item") as BattleItemData
		if item != null and item.id == revival.id:
			listing["price"] = price_for(revival)
			return
	listings[listings.size() - 1] = {
		"item": revival,
		"price": price_for(revival),
	}


static func listing_text(listing: Dictionary) -> String:
	var item: BattleItemData = listing.get("item") as BattleItemData
	var price: int = int(listing.get("price", 0))
	if item == null:
		return ""
	return "%s  %d" % [item.display_name, price]
