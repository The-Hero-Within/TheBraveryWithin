extends RefCounted
class_name BraveryUITypography

## Shared pixel font + placeholder label colors (Aseprite sheet, tinted in UI).

const THEME_PATH: String = "res://Assets/UI/bravery_ui_theme.tres"

## Sampled from UI_buttons_Attack.png / UI_buttons_items.png (58×23).
## Box border #361d19 @(0,0); box bg #6e5442 @(25,5); outline #4a2e22 @(20,9).
## Battle generated text matches available Attack-menu moves: fill #b4947d with
## grey modulate 0.62 over the whole line, including shadow #594235.
## Main-menu generated text keeps the lighter 1.13.2 look: same fill and shadow,
## no grey modulate. Cooldown-move text keeps the same fill with white modulate.
## Outline size is 0 so a 1 px outline cannot cover the 7 px Aseprite glyphs.
const FILL: Color = Color("#b4947d")
const COOLDOWN_FILL: Color = Color("#b4947d")
const DEFAULT_MODULATE: Color = Color(0.62, 0.62, 0.62, 1.0)
const OUTLINE: Color = Color("#4a2e22")
const SHADOW: Color = Color("#594235")

const HP_VALUE_FILL: Color = Color("#ffffff")
const PLACEHOLDER_FONT_SIZE: int = 8
const DESCRIPTION_FONT_SIZE: int = 11
const HUD_HP_VALUE_FONT_SIZE: int = 8
const WORLD_HP_VALUE_FONT_SIZE: int = 8
const OUTLINE_SIZE: int = 0
const SHADOW_OFFSET: Vector2i = Vector2i(1, 1)


static func apply_name_label(label: Label, font_size: int = BattleHudLayout.NAME_LABEL_FONT_SIZE) -> void:
	## Battle generated text: Attack-menu ready look, dark brown shadow, no covering outline.
	_apply_label_settings(label, font_size, FILL, OUTLINE, OUTLINE_SIZE, SHADOW)
	_apply_default_modulate(label)


static func apply_menu_label(label: Label, font_size: int = PLACEHOLDER_FONT_SIZE) -> void:
	## Main-menu generated text: 1.13.2 light fill, dark brown shadow, no grey modulate.
	_apply_label_settings(label, font_size, FILL, OUTLINE, OUTLINE_SIZE, SHADOW)
	if label == null:
		return
	label.modulate = Color.WHITE
	label.self_modulate = Color.WHITE


static func apply_hp_value_label(label: Label, font_size: int = HUD_HP_VALUE_FONT_SIZE) -> void:
	## White current/max — Aseprite bitmap + project gui/custom theme keeps painting the default fill;
	## use engine fallback font on an isolated theme so draw color is actually white.
	label.theme = Theme.new()
	label.label_settings = null
	var settings := LabelSettings.new()
	settings.font = ThemeDB.fallback_font
	settings.font_size = font_size
	settings.font_color = HP_VALUE_FILL
	settings.outline_size = 0
	label.label_settings = settings
	label.add_theme_font_override(&"font", ThemeDB.fallback_font)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", HP_VALUE_FILL)
	label.modulate = Color.WHITE
	label.self_modulate = Color.WHITE
	label.z_index = 20


static func apply_description_label(label: Label) -> void:
	_apply_label_settings(label, DESCRIPTION_FONT_SIZE, FILL, OUTLINE, OUTLINE_SIZE, SHADOW)
	_apply_default_modulate(label)


static func apply_white_label(label: Label, font_size: int = DESCRIPTION_FONT_SIZE) -> void:
	## Project theme paints Labels with the default fill. Isolate so this text draws pure white.
	if label == null:
		return
	label.theme = Theme.new()
	label.label_settings = null
	var settings := LabelSettings.new()
	settings.font = ThemeDB.fallback_font
	settings.font_size = font_size
	settings.font_color = HP_VALUE_FILL
	settings.outline_size = 0
	label.label_settings = settings
	label.add_theme_font_override(&"font", ThemeDB.fallback_font)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", HP_VALUE_FILL)
	label.modulate = Color.WHITE
	label.self_modulate = Color.WHITE


static func apply_white_button(button: BaseButton, font_size: int = DESCRIPTION_FONT_SIZE) -> void:
	if button == null:
		return
	button.add_theme_font_override(&"font", ThemeDB.fallback_font)
	button.add_theme_font_size_override(&"font_size", font_size)
	button.add_theme_color_override(&"font_color", HP_VALUE_FILL)
	button.add_theme_color_override(&"font_hover_color", HP_VALUE_FILL)
	button.add_theme_color_override(&"font_pressed_color", HP_VALUE_FILL)
	button.add_theme_color_override(&"font_focus_color", HP_VALUE_FILL)
	button.add_theme_color_override(&"font_hover_pressed_color", HP_VALUE_FILL)
	button.add_theme_color_override(&"font_disabled_color", HP_VALUE_FILL)


static func _apply_label_settings(
	label: Label,
	font_size: int,
	fill: Color,
	outline: Color,
	outline_size: int,
	shadow: Color
) -> void:
	if label == null:
		return
	var theme: Theme = load(THEME_PATH) as Theme
	var font: Font = theme.get_font(&"font", &"Label") if theme != null else null
	if font == null:
		push_warning("BraveryUITypography: missing font in theme at %s" % THEME_PATH)
		return

	var settings := LabelSettings.new()
	settings.font = font
	settings.font_size = font_size
	settings.font_color = fill
	settings.outline_color = outline
	settings.outline_size = outline_size
	settings.shadow_color = shadow
	settings.shadow_offset = Vector2(SHADOW_OFFSET) if shadow.a > 0.0 else Vector2.ZERO
	label.label_settings = settings


static func _apply_default_modulate(label: Label) -> void:
	if label == null:
		return
	label.modulate = DEFAULT_MODULATE
	label.self_modulate = Color.WHITE