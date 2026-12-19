extends RefCounted
class_name BraveryUITypography

## Shared pixel font + placeholder label colors (Aseprite sheet, tinted in UI).

const THEME_PATH: String = "res://Assets/UI/bravery_ui_theme.tres"

## Sampled from UI_buttons_Attack.png / UI_buttons_items.png (58×23).
## Box border #361d19 @(0,0); box bg #6e5442 @(25,5); outline #4a2e22 @(20,9); fill #b4947d @(21,9).
const FILL: Color = Color("#b4947d")
const OUTLINE: Color = Color("#4a2e22")
const SHADOW: Color = Color("#594235")

const PLACEHOLDER_FONT_SIZE: int = 8
const OUTLINE_SIZE: int = 1
const SHADOW_OFFSET: Vector2i = Vector2i(1, 1)


static func apply_placeholder_label(label: Label, font_size: int = PLACEHOLDER_FONT_SIZE) -> void:
	if label == null:
		return
	var theme: Theme = load(THEME_PATH) as Theme
	var font: Font = theme.get_font(&"font", &"Label") if theme != null else null
	if font == null:
		push_warning("BraveryUITypography: missing font in theme at %s" % THEME_PATH)
		return

	# LabelSettings wins over project `gui/theme/custom` and scene theme overrides.
	var settings := LabelSettings.new()
	settings.font = font
	settings.font_size = font_size
	settings.font_color = FILL
	settings.outline_color = OUTLINE
	settings.outline_size = OUTLINE_SIZE
	settings.shadow_color = SHADOW
	settings.shadow_offset = Vector2(SHADOW_OFFSET)
	label.label_settings = settings