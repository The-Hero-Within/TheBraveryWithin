extends Node
class_name BattleUI

signal attack_pressed
signal item_pressed
signal flee_pressed
signal move_chosen(move: BattleMoveData)

@export_group("Health Bars")
@export var show_hp_text_in_bar: bool = true
@export var health_bar_base_width: float = 22.0
@export var health_bar_min_width: float = 14.0
@export var health_bar_max_width: float = 46.0
@export var health_bar_height: float = 2.0

@export_group("Damage Indicators")
@export var damage_float_distance: float = 12.0
@export var damage_float_duration: float = 0.45
@export var damage_font_size: int = 10
@export var crit_color: Color = Color(1.0, 0.85, 0.1, 1.0)
@export var weak_color: Color = Color(0.5, 0.6, 1.0, 1.0)
@export var miss_color: Color = Color(0.7, 0.7, 0.7, 1.0)
@export var normal_color: Color = Color(1.0, 1.0, 1.0, 1.0)

@export_group("Turn Order")
@export var turn_order_visible_slots: int = 7

@export_group("Timing")
@export var enemy_turn_pause_seconds: float = 0.5

var _ui_layer: CanvasLayer
var _menu_panel: PanelContainer
var _menu_box: VBoxContainer
var _attack_button: Button
var _item_button: Button
var _flee_button: Button
var _info_panel: PanelContainer
var _info_label: Label
var _turn_order_strip: HBoxContainer

var _actor_health_bars: Dictionary = {}
var _current_moves: Array[BattleMoveData] = []
var _display_mode: String = "main"
var _selected_move_button: Button = null


func create_ui() -> void:
	if _ui_layer != null:
		return

	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 100
	add_child(_ui_layer)

	_build_action_panel()
	_build_info_panel()
	_build_turn_order_strip()

	_menu_panel.visible = false
	_info_panel.visible = false
	call_deferred("_sync_panel_heights")


func _build_action_panel() -> void:
	_menu_panel = PanelContainer.new()
	_menu_panel.position = Vector2(16, 276)
	_menu_panel.custom_minimum_size = Vector2(70, 58)
	_ui_layer.add_child(_menu_panel)

	_menu_box = VBoxContainer.new()
	_menu_panel.add_child(_menu_box)

	_attack_button = _make_button("Attack", 0)
	_item_button = _make_button("Item", 1)
	_flee_button = _make_button("Flee", 2)
	_menu_box.add_child(_attack_button)
	_menu_box.add_child(_item_button)
	_menu_box.add_child(_flee_button)


func _build_info_panel() -> void:
	_info_panel = PanelContainer.new()
	_info_panel.position = Vector2(94, 276)
	_info_panel.custom_minimum_size = Vector2(410, 58)
	_ui_layer.add_child(_info_panel)

	var box := VBoxContainer.new()
	_info_panel.add_child(box)

	_info_label = Label.new()
	_info_label.text = "Choose an action."
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.add_theme_font_size_override("font_size", 10)
	box.add_child(_info_label)


func _build_turn_order_strip() -> void:
	_turn_order_strip = HBoxContainer.new()
	_turn_order_strip.position = Vector2(8, 8)
	_ui_layer.add_child(_turn_order_strip)


func _make_button(label: String, index: int) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(62, 16)
	btn.add_theme_font_size_override("font_size", 11)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(_on_button_pressed.bind(index))
	btn.mouse_entered.connect(_on_button_hovered.bind(index))
	btn.mouse_exited.connect(_on_button_unhovered.bind(index))
	return btn


func _sync_panel_heights() -> void:
	if _menu_panel == null or _info_panel == null:
		return
	_info_panel.position.y = _menu_panel.position.y
	_info_panel.custom_minimum_size.y = _menu_panel.size.y
	_info_panel.size.y = _menu_panel.size.y


func show_main_menu() -> void:
	_display_mode = "main"
	_selected_move_button = null
	_reset_highlights()
	_attack_button.text = "Attack"
	_attack_button.disabled = false
	_item_button.text = "Item"
	_item_button.disabled = false
	_flee_button.text = "Flee"
	_flee_button.disabled = false
	_info_label.text = "Choose an action."
	_menu_panel.visible = true
	_info_panel.visible = true


func show_move_buttons(moves: Array[BattleMoveData]) -> void:
	_current_moves = moves
	_display_mode = "moves"
	_selected_move_button = null
	_reset_highlights()
	var btns := _get_buttons()
	for i in range(btns.size()):
		if i < moves.size() and moves[i] != null:
			btns[i].text = moves[i].display_name
			btns[i].disabled = false
		else:
			btns[i].text = "---"
			btns[i].disabled = true
	_info_label.text = "Choose an attack."


func enter_targeting_mode(_move: BattleMoveData) -> void:
	_info_label.text = "Select a target."
	if _selected_move_button != null:
		_selected_move_button.modulate = Color(1.2, 1.2, 0.55, 1.0)


func hide() -> void:
	if _menu_panel != null: _menu_panel.visible = false
	if _info_panel != null: _info_panel.visible = false


func show_message(text: String) -> void:
	if _menu_panel != null: _menu_panel.visible = false
	if _info_panel != null: _info_panel.visible = true
	if _info_label != null: _info_label.text = text


func _on_button_pressed(index: int) -> void:
	if _display_mode == "main":
		match index:
			0: attack_pressed.emit()
			1: item_pressed.emit()
			2: flee_pressed.emit()
		return
	if _display_mode == "moves":
		if index < _current_moves.size() and _current_moves[index] != null:
			_selected_move_button = _get_buttons()[index]
			move_chosen.emit(_current_moves[index])


func _on_button_hovered(index: int) -> void:
	if _display_mode != "moves" or _selected_move_button != null:
		return
	if index < _current_moves.size() and _current_moves[index] != null:
		_show_move_stats(_current_moves[index])


func _on_button_unhovered(_index: int) -> void:
	if _display_mode != "moves":
		return
	_info_label.text = "Choose an attack." if _selected_move_button == null else "Select a target."


func _show_move_stats(move: BattleMoveData) -> void:
	_info_label.text = (
		move.display_name
		+ " | Dmg x" + str(move.damage_multiplier)
		+ " | +Rand " + str(move.random_damage_min) + "-" + str(move.random_damage_max)
		+ " | Acc " + str(roundi(move.accuracy * 100)) + "%"
		+ " | Crit +" + str(roundi(move.crit_chance_bonus * 100)) + "%"
		+ " | Weak " + str(roundi(move.weak_hit_chance * 100)) + "%"
	)


func _get_buttons() -> Array[Button]:
	return [_attack_button, _item_button, _flee_button]


func _reset_highlights() -> void:
	for btn in _get_buttons():
		if btn != null:
			btn.modulate = Color(1, 1, 1, 1)


func create_health_bars(actors: Array[BattleActor]) -> void:
	for actor in actors:
		create_health_bar(actor)


func create_health_bar(actor: BattleActor) -> void:
	if actor == null or actor.unit_data == null or _actor_health_bars.has(actor):
		return

	var bar_width: float = clamp(
		health_bar_base_width * actor.unit_data.unit_size_rating * actor.unit_data.health_bar_width_multiplier,
		health_bar_min_width,
		health_bar_max_width
	)

	var holder := Node2D.new()
	holder.name = "HealthBarHolder"
	holder.position = actor.unit_data.health_bar_offset
	actor.add_child(holder)

	var bg := Polygon2D.new()
	bg.color = Color(0.08, 0.02, 0.02, 1.0)
	holder.add_child(bg)

	var fill := Polygon2D.new()
	fill.color = Color(0.8, 0.05, 0.05, 1.0)
	holder.add_child(fill)

	var hp_label: Label = null
	if show_hp_text_in_bar:
		hp_label = Label.new()
		hp_label.add_theme_font_size_override("font_size", 6)
		hp_label.position = Vector2(-bar_width * 0.5, 0)
		hp_label.custom_minimum_size = Vector2(bar_width, health_bar_height + 2)
		holder.add_child(hp_label)

	_set_bar_polygon(bg, bar_width)
	_set_bar_polygon(fill, bar_width)

	_actor_health_bars[actor] = { "holder": holder, "fill": fill, "max_width": bar_width, "hp_label": hp_label }
	update_health_bar(actor)


func remove_health_bar(actor: BattleActor) -> void:
	if not _actor_health_bars.has(actor):
		return
	var data: Dictionary = _actor_health_bars[actor]
	if data["holder"] != null:
		data["holder"].queue_free()
	_actor_health_bars.erase(actor)


func update_health_bar(actor: BattleActor) -> void:
	if actor == null or not _actor_health_bars.has(actor):
		return
	var data: Dictionary = _actor_health_bars[actor]
	var max_width: float = data["max_width"]
	var fill_width: float = max_width * clamp(float(actor.current_hp) / float(actor.unit_data.max_hp), 0.0, 1.0)

	data["fill"].polygon = PackedVector2Array([
		Vector2(-max_width * 0.5, 0),
		Vector2(-max_width * 0.5 + fill_width, 0),
		Vector2(-max_width * 0.5 + fill_width, health_bar_height),
		Vector2(-max_width * 0.5, health_bar_height),
	])

	if show_hp_text_in_bar and data["hp_label"] != null:
		data["hp_label"].text = str(actor.current_hp) + "/" + str(actor.unit_data.max_hp)


func _set_bar_polygon(poly: Polygon2D, width: float) -> void:
	poly.polygon = PackedVector2Array([
		Vector2(-width * 0.5, 0), Vector2(width * 0.5, 0),
		Vector2(width * 0.5, health_bar_height), Vector2(-width * 0.5, health_bar_height),
	])


func show_damage(target: BattleActor, result: Dictionary) -> void:
	if target == null:
		return

	var text: String
	var color: Color

	if result.get("missed", false):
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


func refresh_turn_order(upcoming: Array[BattleActor]) -> void:
	if _turn_order_strip == null:
		return
	for child in _turn_order_strip.get_children():
		child.queue_free()
	for i in range(upcoming.size()):
		var lbl := Label.new()
		lbl.text = upcoming[i].unit_data.display_name
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.custom_minimum_size = Vector2(40, 12)
		lbl.modulate = Color(1.0, 1.0, 0.3, 1.0) if i == 0 else Color(0.8, 0.8, 0.8, 1.0)
		_turn_order_strip.add_child(lbl)
