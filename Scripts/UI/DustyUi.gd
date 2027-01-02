class_name DustyUi
extends RefCounted

## Shared pieces of the dusty wood UI: panel boxes, plaque buttons and text.
## Everything is drawn on the 480x270 art grid, so nodes using these sit at PIXEL_SCALE.

const DIR := "res://Assets/UI/Dusty/"
const PIXEL_SCALE := Vector2(2, 2)
const ART_SIZE := Vector2(480, 270)
const GOLD := Color("#fce296")
const DIM := Color(0, 0, 0, 0.55)
const PLAQUE_HEIGHT := 17.0


static func tex(file: String) -> Texture2D:
	return load(DIR + file + ".png") as Texture2D


static func box(file: String, margin: float, padding: Vector2 = Vector2.ZERO) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = tex(file)
	style.set_texture_margin_all(margin)
	style.content_margin_left = padding.x
	style.content_margin_right = padding.x
	style.content_margin_top = padding.y
	style.content_margin_bottom = padding.y
	return style


static func panel_box() -> StyleBoxTexture:
	return box("panel", 8, Vector2(10, 8))


## A wooden panel background, for placing behind other controls.
static func panel(rect: Rect2) -> NinePatchRect:
	var bg := NinePatchRect.new()
	bg.texture = tex("panel")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		bg.set_patch_margin(side, 8)
	bg.position = rect.position
	bg.size = rect.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bg


static func label(text: String = "", color: Color = BraveryUITypography.FILL) -> Label:
	var made := Label.new()
	made.text = text
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	BraveryUITypography.apply_menu_label(made)
	made.label_settings.font_color = color
	return made


## A wooden plaque button with its text on a label, so it matches the other text.
static func plaque(text: String, size: Vector2 = Vector2(58, PLAQUE_HEIGHT)) -> Button:
	var button := Button.new()
	button.size = size
	button.custom_minimum_size = size
	style_plaque(button)
	var caption := label(text)
	caption.name = "Caption"
	caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(caption)
	return button


static func style_plaque(button: BaseButton) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", box("plaque", 8))
	button.add_theme_stylebox_override("hover", box("plaque_hover", 8))
	button.add_theme_stylebox_override("pressed", box("plaque_pressed", 8))
	button.add_theme_stylebox_override("disabled", box("plaque_disabled", 8))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


## Shows the head of a unit's frame inside `clip`, a round holder of `diameter` art pixels.
## Small sprites, like the 16 pixel enemies, are doubled so they fill the holder.
static func fit_portrait(portrait: TextureRect, frame: Texture2D, diameter: float) -> void:
	portrait.texture = frame
	if frame == null:
		return
	var used: Rect2 = Rect2(frame.get_image().get_used_rect())
	var zoom: float = 2.0 if used.size.y <= 24.0 else 1.0
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.size = frame.get_size() * zoom
	var half: float = diameter / (2.0 * zoom)
	# Big holders show the sprite from the top; small ones centre on the face, not the hat.
	var head := Vector2(used.get_center().x, used.position.y + maxf(used.size.y * 0.22, half - 1.0))
	if used.size.x > used.size.y:
		# Low, long animals face left: show the head end.
		head = Vector2(used.position.x + half, used.get_center().y)
	portrait.position = (Vector2(diameter, diameter) / 2.0 - head * zoom).round()
