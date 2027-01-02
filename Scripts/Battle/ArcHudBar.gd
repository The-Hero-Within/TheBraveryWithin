class_name ArcHudBar
extends TextureRect

## A quarter-circle bar for the corner HUD. The texture is the full bar;
## the shader hides everything past value / max_value.

const SHADER := preload("res://Assets/UI/Dusty/arc_fill.gdshader")

@export var max_value: float = 100.0:
	set(v):
		max_value = v
		_update_fill()

@export var value: float = 100.0:
	set(v):
		value = v
		_update_fill()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = SHADER
	_update_fill()


func fill_ratio() -> float:
	if max_value <= 0.0:
		return 0.0
	return clampf(value / max_value, 0.0, 1.0)


## The middle of the arc on screen, for a tutorial arrow to point at.
func mid_point() -> Vector2:
	var reach: float = texture.get_image().get_used_rect().size.x - 3.0
	return get_global_transform_with_canvas() * (Vector2(0, size.y) + Vector2(reach, 0).rotated(-PI / 4.0))


func _update_fill() -> void:
	if material != null:
		(material as ShaderMaterial).set_shader_parameter("fill", fill_ratio())
