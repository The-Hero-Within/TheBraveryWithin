extends CanvasLayer

## Bottom-left version marker for the main menu, battle, and other game screens.
## Stays on screen when Q hides the battle HUD.

const MARGIN := 4.0
const VERSION := preload("res://Scripts/UI/GameVersion.gd")

var _label: Label


func _ready() -> void:
	layer = 120
	_label = Label.new()
	_label.name = "VersionLabel"
	_label.text = VERSION.display_text()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	BraveryUITypography.apply_name_label(_label, BraveryUITypography.PLACEHOLDER_FONT_SIZE)
	add_child(_label)
	_place_bottom_left()
	var viewport: Viewport = get_viewport()
	if viewport != null:
		viewport.size_changed.connect(_place_bottom_left)


func marker_text() -> String:
	if _label == null:
		return ""
	return _label.text


func marker_label() -> Label:
	return _label


func _place_bottom_left() -> void:
	if _label == null:
		return
	var view_size: Vector2 = UILayoutConstants.DESIGN_SIZE
	var viewport: Viewport = get_viewport()
	if viewport != null:
		view_size = viewport.get_visible_rect().size
	_label.reset_size()
	var label_size: Vector2 = _label.get_minimum_size()
	if label_size.x < 1.0 or label_size.y < 1.0:
		label_size = _label.size
	_label.position = Vector2(MARGIN, view_size.y - label_size.y - MARGIN)
	_label.size = label_size
