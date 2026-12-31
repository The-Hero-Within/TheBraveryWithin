extends Node
class_name BattleShopEncounter

## Peaceful shop after every fifth cleared wave.
## Done leaves the shop and continues the existing between-wave flow.

const SPAWN_INDEX := 0

var _battle: BattleController
var _goblin: BattleShopGoblin
var _listings: Array[Dictionary] = []
var _open: bool = false
var _shop_visible: bool = false


func setup(battle: BattleController) -> void:
	_battle = battle
	_goblin = BattleShopGoblin.new()
	_goblin.setup()
	if _battle != null:
		_battle.add_child(_goblin)
	set_process_input(true)


func is_open() -> bool:
	return _open


func is_shop_panel_open() -> bool:
	return _shop_visible


func goblin() -> BattleShopGoblin:
	return _goblin


func listings() -> Array[Dictionary]:
	return _listings.duplicate()


func open_shop() -> void:
	if _battle == null:
		return
	_open = true
	_shop_visible = false
	_listings = BattleShopStock.roll_listings()
	_setup_shop_zone()
	if _battle != null:
		BattleShopRest.apply(_battle.player_actors, _battle.battle_ui)
	_show_peaceful_hud()
	_show_shop_gold()


func open_shop_panel() -> void:
	if not _open or _battle == null or _battle.battle_ui == null:
		return
	_shop_visible = true
	_battle.battle_ui.show_shop_list(_listings, _gold_amount())


func buy_listing(index: int) -> bool:
	if not _open or _battle == null or index < 0 or index >= _listings.size():
		return false
	var listing: Dictionary = _listings[index]
	var item: BattleItemData = listing.get("item") as BattleItemData
	var price: int = int(listing.get("price", 0))
	if item == null or _battle.party_gold == null or _battle.party_inventory == null:
		return false
	if not _battle.party_gold.spend(price):
		return false
	_battle.party_inventory.add_item(item)
	if _shop_visible and _battle.battle_ui != null:
		_battle.battle_ui.refresh_shop_gold(_gold_amount())
	return true


func leave_shop() -> void:
	if not _open or _battle == null:
		return
	_open = false
	_shop_visible = false
	if _goblin != null:
		_goblin.hide_goblin()
	if _battle.battle_ui != null:
		_battle.battle_ui.hide_ui()
		_battle.battle_ui.set_battle_hud_visible(false)
	var next_wave: int = 1
	if _battle.wave_manager != null:
		next_wave = _battle.wave_manager.current_wave_number + 1
	var transition: BattleWaveTransition = _battle.get_node_or_null("BattleWaveTransition") as BattleWaveTransition
	if transition != null:
		await transition.play(next_wave, false)
		return
	if _battle.wave_manager != null and _battle.wave_manager.waiting_for_wave_start:
		_battle.start_next_wave()


func _setup_shop_zone() -> void:
	if _battle == null:
		return
	var spawn_points: BattleSpawnPoints = _battle.get_node_or_null("BattleSpawnPoints") as BattleSpawnPoints
	if spawn_points != null:
		spawn_points.place_players(_battle)
	if _battle.wave_manager != null:
		_battle.wave_manager.clear_all_enemies()
	_battle.enemy_actors.clear()
	_place_goblin(spawn_points)


func _place_goblin(spawn_points: BattleSpawnPoints) -> void:
	if _goblin == null or _battle == null:
		return
	if spawn_points != null:
		spawn_points.place_enemy(_goblin, SPAWN_INDEX)
		_goblin.visible = true
		return
	_goblin.appear_at(_battle.global_position)


func _show_peaceful_hud() -> void:
	if _battle == null or _battle.battle_ui == null:
		return
	_battle.battle_ui.set_battle_hud_visible(true)
	_battle.battle_ui.hide_turn_order()
	_battle.battle_ui.hide_ui()
	_battle.battle_ui.set_battle_hud_visible(true)
	_battle.battle_ui.hide_turn_order()


func _show_shop_gold() -> void:
	if _battle == null or _battle.battle_ui == null:
		return
	_battle.battle_ui.show_shop_gold(_gold_amount())


func _gold_amount() -> int:
	if _battle == null or _battle.party_gold == null:
		return 0
	return _battle.party_gold.amount


func _input(event: InputEvent) -> void:
	if not _open or _goblin == null or _battle == null:
		return
	if not (event is InputEventMouseButton):
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return
	if _goblin.contains_point(_battle.get_global_mouse_position()):
		open_shop_panel()
		get_viewport().set_input_as_handled()
