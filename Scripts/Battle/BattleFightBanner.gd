extends CanvasLayer
class_name BattleFightBanner

## "Fight!" slides across the screen, slowing down through the center.

const TEXT := "FIGHT!"
const PIXEL_SCALE := 10.0
const TEXT_COLOR := Color("#e8b65a")
## Share of the screen's width covered slowly, around the center.
const SLOW_WIDTH := 0.1
const FAST_SECONDS := 0.35
const SLOW_SECONDS := 0.9


func play() -> void:
	layer = 190
	var label := Label.new()
	label.text = TEXT
	BraveryUITypography.apply_menu_label(label)
	label.label_settings.font_color = TEXT_COLOR
	label.scale = Vector2.ONE * PIXEL_SCALE
	add_child(label)
	var screen: Vector2 = label.get_viewport_rect().size
	var text_size: Vector2 = label.get_minimum_size() * PIXEL_SCALE
	var center: float = (screen.x - text_size.x) / 2.0
	var slow: float = screen.x * SLOW_WIDTH / 2.0
	label.position = Vector2(-text_size.x, screen.y * 0.3 - text_size.y / 2.0)
	var tween: Tween = create_tween()
	tween.tween_property(label, "position:x", center - slow, FAST_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(label, "position:x", center + slow, SLOW_SECONDS)
	tween.tween_property(label, "position:x", screen.x, FAST_SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tween.finished
	label.queue_free()
