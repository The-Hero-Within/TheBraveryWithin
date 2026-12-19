extends RefCounted
class_name BraveryUITypography

## Shared pixel font + placeholder label colors (Aseprite sheet, tinted in UI).

const THEME_PATH: String = "res://Assets/UI/bravery_ui_theme.tres"

## Sampled from UI_buttons_Attack.png / UI_buttons_items.png (58×23).
## Box border #361d19 @(0,0); box bg #6e5442 @(25,5); outline #4a2e22 @(20,9); fill #b4947d @(21,9).
const FILL: Color = Color("#b4947d")
const OUTLINE: Color = Color("#4a2e22")
const SHADOW: Color = Color("#594235")

const HP_VALUE_FILL: Color = Color("#ffffff")
const PLACEHOLDER_FONT_SIZE: int = 8
const DESCRIPTION_FONT_SIZE: int = 11
const HUD_HP_VALUE_FONT_SIZE: int = 8
const WORLD_HP_VALUE_FONT_SIZE: int = 6
const OUTLINE_SIZE: int = 1
const SHADOW_OFFSET: Vector2i = Vector2i(1, 1)


static func apply_name_label(label: Label, font_size: int = BattleHudLayout.NAME_LABEL_FONT_SIZE) -> void:
	## Same tan glyph fill as Attack/Items lettering (#b4947d), not the outline color.
	_apply_label_settings(label, font_size, FILL, OUTLINE, OUTLINE_SIZE, SHADOW)


static func apply_hp_value_label(label: Label, font_size: int = HUD_HP_VALUE_FONT_SIZE) -> void:
	## White current/max for HUD bar overlay and world HealthBar HPLabel.
	_apply_label_settings(label, font_size, HP_VALUE_FILL, Color("#361d19"), 1, Color(0, 0, 0, 0.4))
	# `project.godot` [gui] theme/custom → bravery_ui_theme.tres `Label/colors/font_color`
	# (#b4947d) still wins over LabelSettings alone for the Aseprite bitmap font at draw time.
	label.add_theme_color_override(&"font_color", HP_VALUE_FILL)
	label.add_theme_color_override(&"font_outline_color", Color("#361d19"))


static func apply_description_label(label: Label) -> void:
	_apply_label_settings(label, DESCRIPTION_FONT_SIZE, FILL, OUTLINE, OUTLINE_SIZE, SHADOW)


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