extends RefCounted
class_name BraveryUITypography

## Shared pixel font + placeholder label colors (Aseprite sheet, tinted in UI).

const THEME_PATH: String = "res://Assets/UI/bravery_ui_theme.tres"

## Interior fill sampled from UI_buttons_Attack / UI_buttons_items center (not border browns).
const FILL: Color = Color("#b4947d")
const OUTLINE: Color = Color("#6e5442")
const SHADOW: Color = Color("#5c4538")

const PLACEHOLDER_FONT_SIZE: int = 8
const OUTLINE_SIZE: int = 1
const SHADOW_OFFSET: Vector2i = Vector2i(1, 1)


static func apply_placeholder_label(label: Label, font_size: int = PLACEHOLDER_FONT_SIZE) -> void:
	var theme: Theme = load(THEME_PATH) as Theme
	if theme == null:
		push_warning("BraveryUITypography: missing theme at %s" % THEME_PATH)
		return
	label.add_theme_font_override("font", theme.get_font(&"font", &"Label"))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", theme.get_color(&"font_color", &"Label"))
	label.add_theme_color_override("font_outline_color", theme.get_color(&"font_outline_color", &"Label"))
	label.add_theme_color_override("font_shadow_color", theme.get_color(&"font_shadow_color", &"Label"))
	label.add_theme_constant_override("outline_size", theme.get_constant(&"outline_size", &"Label"))
	label.add_theme_constant_override("shadow_offset_x", theme.get_constant(&"shadow_offset_x", &"Label"))
	label.add_theme_constant_override("shadow_offset_y", theme.get_constant(&"shadow_offset_y", &"Label"))