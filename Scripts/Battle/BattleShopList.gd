extends Control
class_name BattleShopList

## Shop listings shown inside the battle description box.

signal listing_clicked(index: int)

const LINE_HEIGHT: float = 16.0
const LINE_SEPARATION: int = 2

var _listings: Array[Dictionary] = []
var _lines: VBoxContainer


func setup() -> void:
	name = "ShopList"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_ensure_lines()
	visible = false


func show_listings(listings: Array[Dictionary]) -> void:
	_ensure_lines()
	_clear_lines()
	_listings.clear()
	for listing in listings:
		_listings.append(listing)
		_lines.add_child(_make_line(_listings.size() - 1, listing))
	visible = true


func hide_listings() -> void:
	_clear_lines()
	_listings.clear()
	visible = false


func listed_texts() -> PackedStringArray:
	var texts: PackedStringArray = []
	if _lines == null:
		return texts
	for child in _lines.get_children():
		var label := child as Label
		if label != null:
			texts.append(label.text)
	return texts


func click_listed(index: int) -> void:
	if index < 0 or index >= _listings.size():
		return
	listing_clicked.emit(index)


func _ensure_lines() -> void:
	if _lines != null:
		return
	_lines = VBoxContainer.new()
	_lines.name = "ShopLines"
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines.add_theme_constant_override("separation", LINE_SEPARATION)
	add_child(_lines)


func _make_line(index: int, listing: Dictionary) -> Label:
	var label := Label.new()
	label.name = "ShopLine%d" % (index + 1)
	label.text = BattleShopStock.listing_text(listing)
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	label.custom_minimum_size = Vector2(0.0, LINE_HEIGHT)
	BraveryUITypography.apply_description_label(label)
	label.gui_input.connect(_on_line_gui_input.bind(index))
	return label


func _on_line_gui_input(event: InputEvent, index: int) -> void:
	if not (event is InputEventMouseButton):
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return
	listing_clicked.emit(index)
	accept_event()


func _clear_lines() -> void:
	if _lines == null:
		return
	for child in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
