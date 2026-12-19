extends Node2D

## Drawn after bar polygons so HP text is not covered by Fill geometry.

var hp_text: String = ""


func set_hp_text(value: String) -> void:
	if hp_text == value:
		return
	hp_text = value
	queue_redraw()


func _draw() -> void:
	if hp_text.is_empty():
		return
	draw_string(
		ThemeDB.fallback_font,
		Vector2(-22.0, 7.0),
		hp_text,
		HORIZONTAL_ALIGNMENT_CENTER,
		44,
		BraveryUITypography.WORLD_HP_VALUE_FONT_SIZE,
		Color(1.0, 1.0, 1.0, 1.0)
	)