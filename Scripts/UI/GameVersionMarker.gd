extends Control

## Bottom-left version marker for the main menu only.
## Sits level with the YouTube and Discord links. Hidden during gameplay.

const LEFT_MARGIN := 8.0
const VERSION := preload("res://Scripts/UI/GameVersion.gd")

var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_label = Label.new()
	_label.name = "VersionLabel"
	_label.text = VERSION.display_text()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	BraveryUITypography.apply_name_label(_label, BraveryUITypography.PLACEHOLDER_FONT_SIZE)
	add_child(_label)
	call_deferred("_place_with_links")
	var viewport: Viewport = get_viewport()
	if viewport != null:
		viewport.size_changed.connect(_place_with_links)


func marker_text() -> String:
	if _label == null:
		return ""
	return _label.text


func marker_label() -> Label:
	return _label


func _place_with_links() -> void:
	if _label == null:
		return
	_label.reset_size()
	var label_size: Vector2 = _label.get_minimum_size()
	if label_size.x < 1.0 or label_size.y < 1.0:
		label_size = _label.size
	_label.size = label_size
	_label.position = Vector2(LEFT_MARGIN, _link_center_y() - label_size.y * 0.5)


func _link_center_y() -> float:
	var menu: Node = get_parent()
	if menu == null:
		return UILayoutConstants.DESIGN_SIZE.y - 24.0
	var youtube: Control = menu.get_node_or_null("%YoutubeButton") as Control
	var discord: Control = menu.get_node_or_null("%DiscordButton") as Control
	var centers: Array[float] = []
	if youtube != null:
		centers.append(youtube.get_global_rect().get_center().y)
	if discord != null:
		centers.append(discord.get_global_rect().get_center().y)
	if centers.is_empty():
		return UILayoutConstants.DESIGN_SIZE.y - 24.0
	var total: float = 0.0
	for center_y in centers:
		total += center_y
	return total / float(centers.size())
