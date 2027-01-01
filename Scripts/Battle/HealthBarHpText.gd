extends Node2D

## Name under the battlefield health bar. The red bar itself is unchanged.

var unit_name: String = ""
var name_color: Color = Color("#ffffff")

var _label: Label


func _ready() -> void:
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.position = Vector2(-40.0, 2.0)
	_label.size = Vector2(80.0, 12.0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_apply_white_name_style()
	_apply_text()


func set_unit_name(value: String) -> void:
	if unit_name == value:
		return
	unit_name = value
	_apply_text()


func set_name_color(value: Color) -> void:
	if name_color.is_equal_approx(value):
		return
	name_color = value
	if _label != null:
		_apply_white_name_style()


func _apply_white_name_style() -> void:
	## Project theme paints Labels with the default fill. Isolate like the old world HP numbers
	## so these names draw pure white.
	if _label == null:
		return
	_label.theme = Theme.new()
	_label.label_settings = null
	var settings := LabelSettings.new()
	settings.font = ThemeDB.fallback_font
	settings.font_size = BraveryUITypography.PLACEHOLDER_FONT_SIZE
	settings.font_color = name_color
	settings.outline_size = 0
	_label.label_settings = settings
	_label.add_theme_font_override(&"font", ThemeDB.fallback_font)
	_label.add_theme_font_size_override(&"font_size", BraveryUITypography.PLACEHOLDER_FONT_SIZE)
	_label.add_theme_color_override(&"font_color", name_color)
	_label.modulate = Color.WHITE
	_label.self_modulate = Color.WHITE


func _apply_text() -> void:
	if _label == null:
		return
	_label.text = unit_name.to_upper()
