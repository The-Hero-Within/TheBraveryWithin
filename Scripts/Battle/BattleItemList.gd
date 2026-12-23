extends Control
class_name BattleItemList

## Item names shown inside the battle description box, matching the moves list.

signal item_clicked(item: BattleItemData)

const EMPTY_TEXT := "No Items Available"
const LINE_HEIGHT: float = 16.0
const LINE_SEPARATION: int = 2

var _listed_items: Array[BattleItemData] = []
var _lines: VBoxContainer


func setup() -> void:
	name = "ItemList"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_ensure_lines()
	visible = false


func show_items(items: Array[BattleItemData]) -> void:
	_ensure_lines()
	_clear_lines()
	_listed_items.clear()
	for item in items:
		if item == null:
			continue
		_listed_items.append(item)
		_lines.add_child(_make_item_line(_listed_items.size(), item))
	if _listed_items.is_empty():
		_lines.add_child(_make_empty_line())
	visible = true


func hide_items() -> void:
	_clear_lines()
	_listed_items.clear()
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


func listed_items() -> Array[BattleItemData]:
	return _listed_items.duplicate()


func click_listed(index: int) -> void:
	if index < 0 or index >= _listed_items.size():
		return
	item_clicked.emit(_listed_items[index])


func _ensure_lines() -> void:
	if _lines != null:
		return
	_lines = VBoxContainer.new()
	_lines.name = "ItemLines"
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines.add_theme_constant_override("separation", LINE_SEPARATION)
	add_child(_lines)


func _make_item_line(number: int, item: BattleItemData) -> Label:
	var label := Label.new()
	label.name = "ItemLine%d" % number
	label.text = item.display_name
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	label.custom_minimum_size = Vector2(0.0, LINE_HEIGHT)
	BraveryUITypography.apply_description_label(label)
	label.gui_input.connect(_on_line_gui_input.bind(item))
	return label


func _on_line_gui_input(event: InputEvent, item: BattleItemData) -> void:
	if not (event is InputEventMouseButton):
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return
	item_clicked.emit(item)
	accept_event()


func _make_empty_line() -> Label:
	var label := Label.new()
	label.name = "ItemEmptyLine"
	label.text = EMPTY_TEXT
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.custom_minimum_size = Vector2(0.0, LINE_HEIGHT)
	BraveryUITypography.apply_description_label(label)
	return label


func _clear_lines() -> void:
	if _lines == null:
		return
	for child in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
