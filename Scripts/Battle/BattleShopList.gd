extends Control
class_name BattleShopList

## Shop listings on their own wooden panel.
## Items fill left to right in two columns. Done sits alone under the items.

signal listing_clicked(index: int)
signal done_pressed

const LINE_HEIGHT: float = 16.0
const LINE_SEPARATION: int = 2
const COLUMN_COUNT: int = 2
const GOLD_HEIGHT: float = 16.0
const DONE_HEIGHT: float = 18.0
const COLUMN_GAP: int = 24
## Wood showing around the text, in screen pixels.
const PANEL_MARGIN := Vector2(18, 14)

var _listings: Array[Dictionary] = []
var _panel: NinePatchRect
var _lines: GridContainer
var _gold_label: Label
var _done_button: Button
var _done_label: Label


func setup() -> void:
	name = "ShopList"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = DustyUi.panel(Rect2())
	_panel.scale = DustyUi.PIXEL_SCALE
	add_child(_panel)
	_ensure_lines()
	_ensure_gold_label()
	_ensure_done_button()
	visible = false


func show_listings(listings: Array[Dictionary], gold_amount: int = 0) -> void:
	_ensure_lines()
	_ensure_gold_label()
	_clear_lines()
	_listings.clear()
	set_gold_amount(gold_amount)
	for listing in listings:
		var index: int = _listings.size()
		_listings.append(listing)
		_lines.add_child(_make_line(index, listing))
	visible = true
	if _done_button != null:
		_done_button.visible = true
		_done_button.disabled = false
	_layout_shop()


func hide_listings() -> void:
	_clear_lines()
	_listings.clear()
	if _done_button != null:
		_done_button.visible = false
	if _gold_label != null:
		_gold_label.visible = false
	visible = false


func set_gold_amount(gold_amount: int) -> void:
	_ensure_gold_label()
	if _gold_label != null:
		_gold_label.text = gold_text_for(gold_amount)
		_gold_label.visible = true


func gold_text() -> String:
	if _gold_label == null:
		return ""
	return _gold_label.text


static func gold_text_for(gold_amount: int) -> String:
	return "Gold: %d" % gold_amount


func listed_texts() -> PackedStringArray:
	var texts: PackedStringArray = []
	for i in range(_listings.size()):
		var label: Label = line_label(i)
		if label != null:
			texts.append(label.text)
	return texts


func line_label(index: int) -> Label:
	if _lines == null:
		return null
	return _lines.get_node_or_null("ShopLine%d" % (index + 1)) as Label


func click_listed(index: int) -> void:
	if index < 0 or index >= _listings.size():
		return
	listing_clicked.emit(index)


func click_done() -> void:
	if _done_button == null or _done_button.disabled or not visible:
		return
	done_pressed.emit()


func done_button() -> Button:
	return _done_button


func done_label() -> Label:
	return _done_label


func _ensure_lines() -> void:
	if _lines != null:
		return
	_lines = GridContainer.new()
	_lines.name = "ShopLines"
	_lines.columns = COLUMN_COUNT
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_theme_constant_override("h_separation", COLUMN_GAP)
	_lines.add_theme_constant_override("v_separation", LINE_SEPARATION)
	add_child(_lines)


func _ensure_gold_label() -> void:
	if _gold_label != null:
		return
	_gold_label = Label.new()
	_gold_label.name = "ShopGold"
	_gold_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gold_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_gold_label.offset_right = 200.0
	_gold_label.offset_bottom = GOLD_HEIGHT
	BraveryUITypography.apply_description_label(_gold_label)
	add_child(_gold_label)


func _ensure_done_button() -> void:
	if _done_button != null:
		return
	_done_button = Button.new()
	_done_button.name = "DoneButton"
	_done_button.text = ""
	_done_button.flat = true
	_done_button.focus_mode = Control.FOCUS_NONE
	_done_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_done_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_done_label = Label.new()
	_done_label.name = "DoneLabel"
	_done_label.text = "Done"
	_done_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	BraveryUITypography.apply_description_label(_done_label)
	_done_button.add_child(_done_label)
	_done_button.pressed.connect(_on_done_pressed)
	add_child(_done_button)


func _on_done_pressed() -> void:
	done_pressed.emit()


func _make_line(index: int, listing: Dictionary) -> Label:
	var label := Label.new()
	label.name = "ShopLine%d" % (index + 1)
	label.text = "%d. %s" % [index + 1, BattleShopStock.listing_text(listing)]
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	label.custom_minimum_size = Vector2(0.0, LINE_HEIGHT)
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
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


func _layout_shop() -> void:
	if _gold_label != null:
		_gold_label.position = Vector2.ZERO
		_gold_label.size = Vector2(200.0, GOLD_HEIGHT)
	if _lines != null:
		_lines.position = Vector2(0.0, GOLD_HEIGHT + 2.0)
		_lines.reset_size()
		var line_size: Vector2 = _lines.get_combined_minimum_size()
		_lines.size = Vector2(maxf(line_size.x, size.x), line_size.y)
	if _done_button != null and _done_label != null:
		_done_label.reset_size()
		var done_size: Vector2 = _done_label.get_minimum_size()
		if done_size.x < 1.0 or done_size.y < 1.0:
			done_size = Vector2(40.0, DONE_HEIGHT)
		_done_label.position = Vector2.ZERO
		_done_label.size = done_size
		var done_y: float = GOLD_HEIGHT + 2.0
		if _lines != null:
			done_y += _lines.size.y + 2.0
		_done_button.position = Vector2(0.0, done_y)
		_done_button.size = Vector2(done_size.x, maxf(done_size.y, DONE_HEIGHT))
		_done_button.custom_minimum_size = _done_button.size
		_panel.position = -PANEL_MARGIN
		_panel.size = (Vector2(size.x, _done_button.position.y + _done_button.size.y) + PANEL_MARGIN * 2.0) / _panel.scale
