class_name BattleHoverBox
extends Label

## A small floating box that follows the cursor: move descriptions, and the Health and Bravery numbers.

const MAX_WIDTH := 150.0
const CURSOR_GAP := Vector2(14, 14)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scale = DustyUi.PIXEL_SCALE
	z_index = 90
	autowrap_mode = TextServer.AUTOWRAP_WORD
	BraveryUITypography.apply_menu_label(self)
	add_theme_stylebox_override("normal", DustyUi.box("panel", 8, Vector2(7, 6)))
	visible = false


## An empty text hides the box.
func show_text(words: String) -> void:
	visible = not words.is_empty()
	if not visible:
		return
	if text != words:
		text = words
		var wide: float = label_settings.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, label_settings.font_size).x
		size = Vector2(minf(wide + 16.0, MAX_WIDTH), 0)
		size.y = get_minimum_size().y
	var room: Vector2 = get_viewport_rect().size - size * scale
	var spot: Vector2 = get_viewport().get_mouse_position() + CURSOR_GAP
	# Flips above the cursor instead of covering it when there is no room below.
	if spot.y > room.y:
		spot.y -= size.y * scale.y + CURSOR_GAP.y * 2.0
	position = spot.clamp(Vector2.ZERO, room)
