@tool
class_name SegmentedHudBar
extends Control

## Repeats a 1×N segment column across the bar and clips fill to value / max_value.
## Shading rows stay at the texture's native height.

@export var segment_texture: Texture2D:
	set(tex):
		segment_texture = tex
		queue_redraw()

@export var max_value: float = 100.0:
	set(v):
		max_value = v
		queue_redraw()

@export var value: float = 100.0:
	set(v):
		value = v
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func fill_ratio() -> float:
	if max_value <= 0.0:
		return 0.0
	return clampf(value / max_value, 0.0, 1.0)


func _draw() -> void:
	if segment_texture == null:
		return
	var tex_w: float = float(segment_texture.get_width())
	var tex_h: float = float(segment_texture.get_height())
	if tex_w <= 0.0 or tex_h <= 0.0 or size.x <= 0.0 or size.y <= 0.0:
		return

	var fill_w: float = size.x * fill_ratio()
	if fill_w <= 0.0:
		return

	# Draw each native column at the shared 2× art scale; keep saved bar rects.
	var scale: float = UILayoutConstants.ART_SCALE
	var draw_w: float = tex_w * scale
	var draw_h: float = tex_h * scale
	var y: float = floorf((size.y - draw_h) * 0.5)
	var x: float = 0.0
	while x < fill_w:
		var col_w: float = minf(draw_w, fill_w - x)
		var src_w: float = col_w / scale
		draw_texture_rect_region(
			segment_texture,
			Rect2(x, y, col_w, draw_h),
			Rect2(0.0, 0.0, src_w, tex_h)
		)
		x += draw_w
