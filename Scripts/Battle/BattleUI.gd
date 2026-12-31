extends CanvasLayer
class_name BattleUI

signal attack_pressed
signal item_pressed
signal flee_pressed
signal move_chosen(move: BattleMoveData)
signal item_chosen(item: BattleItemData)

@export_group("Damage Indicators")
@export var damage_float_distance: float = 12.0
@export var damage_float_duration: float = 0.45
@export var damage_font_size: int = 10
@export var crit_color: Color = Color(1.0, 0.85, 0.1, 1.0)
@export var weak_color: Color = Color(0.5, 0.6, 1.0, 1.0)
@export var miss_color: Color = Color(0.7, 0.7, 0.7, 1.0)
@export var normal_color: Color = Color(1.0, 1.0, 1.0, 1.0)

@export_group("Turn Order")
@export var turn_order_visible_slots: int = 3

@export_group("Timing")
@export var enemy_turn_pause_seconds: float = 0.5

@onready var _hud_root: Control = %HudRoot
@onready var _attack_button: BaseButton = %AttackButton
@onready var _item_button: BaseButton = %ItemButton
@onready var _flee_button: BaseButton = %FleeButton
@onready var _turn_order_strip: Control = %TurnOrderStrip
@onready var _turn_holster_decor: Panel = %TurnHolsterDecor
@onready var _bottom_bar_decor: Panel = %BottomBarDecor
@onready var _hp_bar: SegmentedHudBar = %HpBar
@onready var _hp_value_label: Label = %HpValueLabel
@onready var _bp_bar: SegmentedHudBar = %BpBar
var _bp_value_label: Label
@onready var _name_label: Label = %NameLabel
var _type_label: Label
@onready var _description_label: Label = %DescriptionLabel
@onready var _portrait: TextureRect = %Portrait
@onready var _settings_button: BaseButton = %SettingsButton
var _move_list: BattleMoveList
var _item_list: BattleItemList
var _shop_list: BattleShopList

var _hud_visible: bool = false
var _combat_chrome_visible: bool = true
var _chrome_slide: BattleUiSlide
var _chrome_sliding: bool = false

var _display_mode: String = "main"
var _flee_enabled: bool = true
var _status_actor: BattleActor = null


func _ready() -> void:
	_ensure_type_label()
	_ensure_bp_value_label()
	_ensure_move_list()
	_ensure_item_list()
	_ensure_shop_list()
	BattleHudLayout.apply(_hud_root)
	_chrome_slide = BattleUiSlide.new()
	_chrome_slide.name = "BattleUiSlide"
	add_child(_chrome_slide)
	_chrome_slide.setup(_hud_root)
	_apply_placeholder_typography()
	call_deferred("_apply_placeholder_typography")
	_seed_chrome_intended_visibility()
	_set_chrome_visible(_description_label, false)
	_set_chrome_visible(_move_list, false)
	_set_chrome_visible(_item_list, false)
	_set_chrome_visible(_shop_list, false)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item_button.disabled = false
	set_battle_hud_visible(false)
	_set_action_buttons_visible(false)
	_set_info_panel_visible(false)
	_attack_button.pressed.connect(_on_button_pressed.bind(0))
	_item_button.pressed.connect(_on_button_pressed.bind(1))
	_flee_button.pressed.connect(_on_button_pressed.bind(2))
	_settings_button.pressed.connect(_on_settings_pressed)


func _apply_placeholder_typography() -> void:
	BraveryUITypography.apply_hp_value_label(_hp_value_label)
	if _bp_value_label != null:
		BraveryUITypography.apply_hp_value_label(_bp_value_label)
	BraveryUITypography.apply_name_label(_name_label, BattleHudLayout.NAME_LABEL_FONT_SIZE)
	BraveryUITypography.apply_description_label(_description_label)
	if _type_label != null:
		BraveryUITypography.apply_name_label(_type_label, BraveryUITypography.PLACEHOLDER_FONT_SIZE)


func _set_action_buttons_visible(visible: bool) -> void:
	_set_chrome_visible(_attack_button, visible)
	_set_chrome_visible(_item_button, visible)
	if _flee_enabled:
		_set_chrome_visible(_flee_button, visible)


func set_battle_hud_visible(visible: bool) -> void:
	_hud_visible = visible
	_hud_root.visible = visible
	if not visible:
		_combat_chrome_visible = true
		_chrome_sliding = false
		if _chrome_slide != null:
			_chrome_slide.snap_home()
		_hud_root.modulate = Color.WHITE
		_set_action_buttons_visible(false)
		_set_info_panel_visible(false)
		_clear_turn_order_slot_content()
	_apply_combat_chrome_visibility()


func is_battle_hud_visible() -> bool:
	return _hud_visible


func set_combat_chrome_visible(visible: bool, animate: bool = false) -> void:
	if animate and _hud_visible and _chrome_slide != null:
		_animate_combat_chrome(visible)
		return
	_combat_chrome_visible = visible
	_chrome_sliding = false
	if _chrome_slide != null:
		if visible:
			_chrome_slide.snap_home()
		else:
			_chrome_slide.snap_away()
	_apply_combat_chrome_visibility()


func _animate_combat_chrome(visible: bool) -> void:
	if visible:
		if _combat_chrome_visible and not _chrome_sliding and (_chrome_slide == null or not _chrome_slide.is_away()):
			_apply_combat_chrome_visibility()
			return
		_combat_chrome_visible = true
		_chrome_sliding = true
		_apply_combat_chrome_visibility()
		_chrome_slide.slide_in(_on_chrome_slide_finished)
		return
	if not _combat_chrome_visible and not _chrome_sliding and _chrome_slide != null and _chrome_slide.is_away():
		_apply_combat_chrome_visibility()
		return
	_combat_chrome_visible = false
	_chrome_sliding = true
	_apply_combat_chrome_visibility()
	_chrome_slide.slide_out(_on_chrome_slide_finished)


func _on_chrome_slide_finished() -> void:
	_chrome_sliding = false
	_apply_combat_chrome_visibility()


func is_combat_chrome_visible() -> bool:
	return _combat_chrome_visible


func set_hud_modulate(color: Color) -> void:
	if _hud_root != null:
		_hud_root.modulate = color


func get_hud_modulate() -> Color:
	if _hud_root == null:
		return Color.WHITE
	return _hud_root.modulate


func _seed_chrome_intended_visibility() -> void:
	if _hud_root == null:
		return
	for child in _hud_root.get_children():
		if child is CanvasItem:
			var item := child as CanvasItem
			item.set_meta("chrome_intended_visible", item.visible)


func _set_chrome_visible(node: CanvasItem, intended_visible: bool) -> void:
	if node == null:
		return
	node.set_meta("chrome_intended_visible", intended_visible)
	if node == _settings_button:
		node.visible = intended_visible
		return
	node.visible = intended_visible and _chrome_nodes_shown()


func _apply_combat_chrome_visibility() -> void:
	if _hud_root == null:
		return
	for child in _hud_root.get_children():
		if not child is CanvasItem:
			continue
		var item := child as CanvasItem
		if item == _settings_button:
			item.visible = true
			continue
		var intended: bool = true
		if item.has_meta("chrome_intended_visible"):
			intended = bool(item.get_meta("chrome_intended_visible"))
		else:
			intended = item.visible
			item.set_meta("chrome_intended_visible", intended)
		item.visible = intended and _chrome_nodes_shown()
	if _settings_button != null:
		_settings_button.visible = true


func _chrome_nodes_shown() -> bool:
	return _combat_chrome_visible or _chrome_sliding


func is_flee_enabled() -> bool:
	return _flee_enabled


func set_flee_enabled(enabled: bool) -> void:
	_flee_enabled = enabled
	_set_chrome_visible(_flee_button, enabled)
	if not enabled:
		_flee_button.disabled = true


func set_active_actor(actor: BattleActor) -> void:
	_status_actor = actor
	_apply_actor_status(actor)


func refresh_actor_status(actor: BattleActor) -> void:
	if actor == null:
		return
	if _status_actor == actor:
		_apply_actor_status(actor)


func get_status_actor() -> BattleActor:
	return _status_actor


func _apply_actor_status(actor: BattleActor) -> void:
	if actor == null or actor.unit_data == null:
		_portrait.texture = null
		_set_chrome_visible(_portrait, false)
		return
	_name_label.text = actor.get_display_name().to_upper()
	_hp_bar.max_value = actor.unit_data.max_hp
	_hp_bar.value = actor.current_hp
	_hp_value_label.text = "%d/%d" % [actor.current_hp, actor.unit_data.max_hp]
	BraveryUITypography.apply_hp_value_label(_hp_value_label)
	_apply_bravery_or_type(actor)
	var portrait_tex: Texture2D = _idle_portrait_texture(actor)
	_portrait.texture = portrait_tex
	_set_chrome_visible(_portrait, portrait_tex != null)
	_portrait.modulate = Color.WHITE


func show_inspect(actor: BattleActor) -> void:
	if not _hud_visible or actor == null:
		return
	_display_mode = "inspect"
	_hide_move_list()
	_hide_item_list()
	set_active_actor(actor)
	_set_chrome_visible(_attack_button, false)
	_set_chrome_visible(_item_button, false)
	_set_info_text(_inspect_text(actor))
	_set_info_panel_visible(true)


func show_main_menu() -> void:
	if not _hud_visible:
		return
	_display_mode = "main"
	_hide_move_list()
	_hide_item_list()
	_reset_highlights()
	_item_button.disabled = false
	_attack_button.disabled = false
	_set_chrome_visible(_flee_button, _flee_enabled)
	if _flee_enabled:
		_flee_button.disabled = false
	else:
		_flee_button.disabled = true
	_set_info_text("Choose an action.")
	_set_action_buttons_visible(true)
	_set_info_panel_visible(true)


func show_move_buttons(moves: Array[BattleMoveData], attacker: BattleActor = null) -> void:
	_display_mode = "moves"
	_hide_item_list()
	_reset_highlights()
	_item_button.disabled = false
	_attack_button.disabled = false
	if _flee_enabled:
		_flee_button.disabled = false
	else:
		_flee_button.disabled = true
	_set_action_buttons_visible(true)
	_set_info_text("")
	if _move_list != null:
		_move_list.show_moves(moves, attacker)
		_set_chrome_visible(_move_list, true)
	_set_info_panel_visible(true)


func show_item_refuse(inventory: BattlePartyInventory, reason: String) -> void:
	show_item_list(inventory)
	_set_info_text(reason)


func hide_turn_order() -> void:
	_set_chrome_visible(_turn_holster_decor, false)
	_set_chrome_visible(_turn_order_strip, false)
	_set_turn_slot_markers_visible(false)


func show_shop_gold(gold_amount: int) -> void:
	if not _hud_visible:
		return
	_display_mode = "shop_gold"
	_hide_move_list()
	_hide_item_list()
	_hide_shop_list()
	_set_action_buttons_visible(false)
	_set_info_text(BattleShopList.gold_text_for(gold_amount))
	_set_info_panel_visible(true)


func show_shop_list(listings: Array[Dictionary], gold_amount: int = 0) -> void:
	if not _hud_visible:
		return
	_display_mode = "shop"
	_hide_move_list()
	_hide_item_list()
	_set_action_buttons_visible(false)
	_set_info_text("")
	if _shop_list != null:
		_shop_list.show_listings(listings, gold_amount)
		_set_chrome_visible(_shop_list, true)
	_set_info_panel_visible(true)


func refresh_shop_gold(gold_amount: int) -> void:
	if _shop_list != null and _display_mode == "shop":
		_shop_list.set_gold_amount(gold_amount)
	elif _display_mode == "shop_gold":
		_set_info_text(BattleShopList.gold_text_for(gold_amount))


func shop_gold_text() -> String:
	if _shop_list != null and _shop_list.visible:
		return _shop_list.gold_text()
	if _description_label != null:
		return _description_label.text
	return ""


func listed_shop_texts() -> PackedStringArray:
	if _shop_list == null:
		return PackedStringArray()
	return _shop_list.listed_texts()


func click_listed_shop(index: int) -> void:
	if _shop_list != null:
		_shop_list.click_listed(index)


func click_shop_done() -> void:
	if _shop_list != null:
		_shop_list.click_done()


func shop_done_label() -> Label:
	if _shop_list == null:
		return null
	return _shop_list.done_label()


func show_item_list(inventory: BattlePartyInventory) -> void:
	if not _hud_visible:
		return
	_display_mode = "items"
	_hide_move_list()
	_reset_highlights()
	_item_button.disabled = false
	_attack_button.disabled = false
	if _flee_enabled:
		_flee_button.disabled = false
	else:
		_flee_button.disabled = true
	_set_action_buttons_visible(true)
	_set_info_text("")
	var items: Array[BattleItemData] = []
	if inventory != null:
		items = inventory.owned_items()
	if _item_list != null:
		_item_list.show_items(items)
		_set_chrome_visible(_item_list, true)
	_set_info_panel_visible(true)


func enter_targeting_mode(_move: BattleMoveData = null) -> void:
	_hide_move_list()
	_hide_item_list()
	_set_info_text("Select a target.")
	_set_info_panel_visible(true)


func hide_ui() -> void:
	_hide_move_list()
	_hide_item_list()
	_hide_shop_list()
	_set_action_buttons_visible(false)
	_set_info_panel_visible(false)


func show_message(text: String) -> void:
	if not _hud_visible:
		return
	_hide_move_list()
	_hide_item_list()
	_set_action_buttons_visible(false)
	_set_info_panel_visible(true)
	_set_info_text(text)


func show_info(text: String) -> void:
	_hide_move_list()
	_hide_item_list()
	_set_info_text(text)
	if _hud_visible:
		_set_info_panel_visible(true)


func show_passive_info(text: String) -> void:
	_hide_move_list()
	_hide_item_list()
	_set_info_text(text)
	if _hud_visible:
		_set_info_panel_visible(true)


func listed_move_texts() -> PackedStringArray:
	if _move_list == null:
		return PackedStringArray()
	return _move_list.listed_texts()


func listed_item_texts() -> PackedStringArray:
	if _item_list == null:
		return PackedStringArray()
	return _item_list.listed_texts()


func click_listed_move(index: int) -> void:
	if _move_list != null:
		_move_list.click_listed(index)


func click_listed_item(index: int) -> void:
	if _item_list != null:
		_item_list.click_listed(index)


func _set_info_panel_visible(visible: bool) -> void:
	_set_chrome_visible(_description_label, visible)
	if not visible:
		_set_chrome_visible(_move_list, false)
		_set_chrome_visible(_item_list, false)
		_set_chrome_visible(_shop_list, false)


func _set_info_text(text: String) -> void:
	if _description_label != null:
		_description_label.text = text


func turn_info_text(actor: BattleActor) -> String:
	if actor == null:
		return "Choose an action."
	return "It's " + actor.get_display_name() + "'s turn. Choose an action."


func _ensure_bp_value_label() -> void:
	if _hud_root == null:
		return
	_bp_value_label = _hud_root.get_node_or_null("BpValueLabel") as Label
	if _bp_value_label != null:
		return
	_bp_value_label = Label.new()
	_bp_value_label.name = "BpValueLabel"
	_bp_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bp_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bp_value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bp_value_label.z_index = 100
	_hud_root.add_child(_bp_value_label)


func _ensure_move_list() -> void:
	if _hud_root == null:
		return
	_move_list = _hud_root.get_node_or_null("MoveList") as BattleMoveList
	if _move_list == null:
		_move_list = BattleMoveList.new()
		_hud_root.add_child(_move_list)
	_move_list.setup()
	if not _move_list.move_clicked.is_connected(_on_listed_move_clicked):
		_move_list.move_clicked.connect(_on_listed_move_clicked)
	_set_chrome_visible(_move_list, false)


func _hide_move_list() -> void:
	if _move_list == null:
		return
	_move_list.hide_moves()
	_set_chrome_visible(_move_list, false)


func _ensure_item_list() -> void:
	if _hud_root == null:
		return
	_item_list = _hud_root.get_node_or_null("ItemList") as BattleItemList
	if _item_list == null:
		_item_list = BattleItemList.new()
		_hud_root.add_child(_item_list)
	_item_list.setup()
	if not _item_list.item_clicked.is_connected(_on_listed_item_clicked):
		_item_list.item_clicked.connect(_on_listed_item_clicked)
	_set_chrome_visible(_item_list, false)


func _hide_item_list() -> void:
	if _item_list == null:
		return
	_item_list.hide_items()
	_set_chrome_visible(_item_list, false)


func _ensure_shop_list() -> void:
	if _hud_root == null:
		return
	_shop_list = _hud_root.get_node_or_null("ShopList") as BattleShopList
	if _shop_list == null:
		_shop_list = BattleShopList.new()
		_hud_root.add_child(_shop_list)
	_shop_list.setup()
	if not _shop_list.listing_clicked.is_connected(_on_listed_shop_clicked):
		_shop_list.listing_clicked.connect(_on_listed_shop_clicked)
	if not _shop_list.done_pressed.is_connected(_on_shop_done_pressed):
		_shop_list.done_pressed.connect(_on_shop_done_pressed)
	_set_chrome_visible(_shop_list, false)


func _hide_shop_list() -> void:
	if _shop_list == null:
		return
	_shop_list.hide_listings()
	_set_chrome_visible(_shop_list, false)


func _on_listed_shop_clicked(index: int) -> void:
	if _display_mode != "shop":
		return
	var battle: BattleController = get_parent() as BattleController
	if battle == null:
		return
	var shop: BattleShopEncounter = battle.get_node_or_null("BattleShopEncounter") as BattleShopEncounter
	if shop != null:
		shop.buy_listing(index)


func _on_shop_done_pressed() -> void:
	if _display_mode != "shop":
		return
	var battle: BattleController = get_parent() as BattleController
	if battle == null:
		return
	var shop: BattleShopEncounter = battle.get_node_or_null("BattleShopEncounter") as BattleShopEncounter
	if shop != null:
		shop.leave_shop()


func _on_listed_move_clicked(move: BattleMoveData) -> void:
	if _display_mode != "moves" or move == null:
		return
	move_chosen.emit(move)


func _on_listed_item_clicked(item: BattleItemData) -> void:
	if _display_mode != "items" or item == null:
		return
	item_chosen.emit(item)


func _ensure_type_label() -> void:
	if _hud_root == null:
		return
	_type_label = _hud_root.get_node_or_null("TypeLabel") as Label
	if _type_label != null:
		return
	_type_label = Label.new()
	_type_label.name = "TypeLabel"
	_type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_type_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_type_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_type_label.visible = false
	_hud_root.add_child(_type_label)


func _apply_bravery_or_type(actor: BattleActor) -> void:
	var show_bp: bool = BattleUnitTypes.shows_bravery_points(actor)
	_set_chrome_visible(_bp_bar, show_bp)
	if show_bp and actor != null and actor.unit_data != null:
		_bp_bar.max_value = actor.unit_data.max_bp
		_bp_bar.value = actor.current_bp
	if _bp_value_label != null:
		if show_bp and actor != null and actor.unit_data != null:
			_bp_value_label.text = "%d/%d" % [actor.current_bp, actor.unit_data.max_bp]
			BraveryUITypography.apply_hp_value_label(_bp_value_label)
		_set_chrome_visible(_bp_value_label, show_bp)
	var type_text: String = BattleUnitTypes.type_display(actor)
	if _type_label != null:
		_type_label.text = type_text
		_set_chrome_visible(_type_label, not show_bp and not type_text.is_empty())


func _inspect_text(actor: BattleActor) -> String:
	if actor == null or actor.unit_data == null:
		return ""
	var data: BattleUnitData = actor.unit_data
	var lines: PackedStringArray = []
	lines.append(actor.get_display_name())
	if BattleUnitTypes.shows_bravery_points(actor):
		lines.append("HP %d/%d   BP %d/%d" % [actor.current_hp, data.max_hp, actor.current_bp, data.max_bp])
	else:
		lines.append("HP %d/%d" % [actor.current_hp, data.max_hp])
	var type_text: String = BattleUnitTypes.type_display(actor)
	if not type_text.is_empty():
		lines.append(type_text)
	lines.append("Fear: ---")
	lines.append("SPD %d  ATK %d  DEF %d" % [data.speed, data.base_damage, data.defense])
	var move_names: PackedStringArray = []
	for move in data.moves:
		if move != null:
			move_names.append(move.display_name)
	if not move_names.is_empty():
		lines.append("Moves: " + ", ".join(move_names))
	var status_names: PackedStringArray = actor.status_display_names()
	if not status_names.is_empty():
		lines.append("Status: " + ", ".join(status_names))
	return "\n".join(lines)


func _on_settings_pressed() -> void:
	var host: Node = get_parent()
	var settings_menu: SettingsMenu = null
	if host != null:
		settings_menu = host.get_node_or_null("SettingsMenu") as SettingsMenu
	if settings_menu != null:
		settings_menu.show_menu()
		return
	push_warning("BattleUI: Settings / pause not implemented yet.")


func _on_button_pressed(index: int) -> void:
	if _display_mode != "main" and _display_mode != "moves" and _display_mode != "items":
		return
	match index:
		0: attack_pressed.emit()
		1: item_pressed.emit()
		2:
			if _flee_enabled:
				flee_pressed.emit()


func _get_buttons() -> Array[BaseButton]:
	return [_attack_button, _item_button, _flee_button]


func _reset_highlights() -> void:
	for btn in _get_buttons():
		btn.modulate = Color(1, 1, 1, 1)
		btn.disabled = false


func show_damage(target: BattleActor, result: Dictionary) -> void:
	if target == null:
		return

	var text: String
	var color: Color

	if result.get("dodged", false):
		text = "Dodge"
		color = miss_color
	elif result.get("missed", false):
		text = "MISS"
		color = miss_color
	elif result.get("was_crit", false):
		text = "CRIT! " + str(result.get("damage", 0))
		color = crit_color
	elif result.get("was_weak", false):
		text = str(result.get("damage", 0)) + " (WEAK)"
		color = weak_color
	else:
		text = str(result.get("damage", 0))
		color = normal_color

	_show_floater(target, text, color)


func show_combo_activated(attacker: BattleActor) -> void:
	if attacker == null:
		return
	_show_floater(attacker, "Combo Activated", Color(1.0, 0.55, 0.12, 1.0))


func show_gold(target: BattleActor, amount: int) -> void:
	if target == null or amount <= 0:
		return
	_show_floater(target, BattleGoldAward.popup_text(amount), Color(1.0, 0.85, 0.2, 1.0))


func show_status_word(target: BattleActor, word: String) -> void:
	if target == null or word == "":
		return
	_show_floater(target, word, Color(0.75, 0.9, 1.0, 1.0))


func _show_floater(target: BattleActor, text: String, color: Color) -> void:
	if target == null:
		return
	var label := Label.new()
	label.text = text
	label.modulate = color
	label.add_theme_font_size_override("font_size", damage_font_size)
	label.position = Vector2(-10, -24)
	target.add_child(label)

	var tween := create_tween()
	tween.tween_property(label, "position", label.position + Vector2(0, -damage_float_distance), damage_float_duration)
	tween.parallel().tween_property(label, "modulate:a", 0.0, damage_float_duration)
	tween.tween_callback(label.queue_free)


func refresh_turn_order(upcoming: Array[BattleActor], player_actors: Array[BattleActor] = []) -> void:
	_clear_turn_order_slot_content()

	if turn_order_visible_slots <= 0 or not _hud_visible:
		_set_chrome_visible(_turn_holster_decor, false)
		_set_chrome_visible(_turn_order_strip, false)
		_set_turn_slot_markers_visible(false)
		return

	_set_chrome_visible(_turn_holster_decor, true)
	_set_chrome_visible(_turn_order_strip, true)
	_set_turn_slot_markers_visible(true)

	var slots_to_fill: int = mini(
		upcoming.size(),
		mini(turn_order_visible_slots, BattleHudLayout.TURN_SLOT_MARKER_NAMES.size())
	)
	for i in range(slots_to_fill):
		var marker_name: String = BattleHudLayout.turn_slot_marker_name(i)
		var marker: Control = _turn_order_strip.get_node_or_null(marker_name) as Control
		if marker == null:
			continue

		var actor: BattleActor = upcoming[i]
		_populate_turn_slot_marker(marker, actor)


func _clear_turn_order_slot_content() -> void:
	for marker_name in BattleHudLayout.TURN_SLOT_MARKER_NAMES:
		var marker: Control = _turn_order_strip.get_node_or_null(marker_name) as Control
		if marker == null:
			continue
		for child in marker.get_children():
			child.queue_free()


func _set_turn_slot_markers_visible(visible: bool) -> void:
	for marker_name in BattleHudLayout.TURN_SLOT_MARKER_NAMES:
		var marker: Control = _turn_order_strip.get_node_or_null(marker_name) as Control
		if marker != null:
			marker.visible = visible


func _populate_turn_slot_marker(marker: Control, actor: BattleActor) -> void:
	var portrait := TextureRect.new()
	portrait.name = "TurnPortrait"
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait.offset_left = 0
	portrait.offset_top = 0
	portrait.offset_right = 0
	portrait.offset_bottom = 0
	portrait.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = _idle_portrait_texture(actor)
	portrait.modulate = Color.WHITE
	marker.add_child(portrait)


func _idle_portrait_texture(actor: BattleActor) -> Texture2D:
	if actor == null:
		return null
	var sprite: AnimatedSprite2D = actor.get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return null
	var idle: StringName = actor.get_idle_animation_name()
	if idle == StringName("") or not sprite.sprite_frames.has_animation(idle):
		return null
	return sprite.sprite_frames.get_frame_texture(idle, 0)