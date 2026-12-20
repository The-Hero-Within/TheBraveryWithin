extends Node2D
class_name HealthBar

@export var bar_width: float = 22.0
@export var bar_height: float = 1.0
@export var show_hp_text: bool = true

@onready var _background: Polygon2D = $Background
@onready var _fill: Polygon2D = $Fill
@onready var _hp_text: Node2D = $HpText


func _ready() -> void:
	_set_polygon(_background, bar_width)
	_hp_text.visible = show_hp_text


func set_health(current: int, max_hp: int) -> void:
	var ratio: float = clamp(float(current) / float(max(max_hp, 1)), 0.0, 1.0)
	_set_polygon(_fill, bar_width * ratio)


func set_unit_name(unit_name: String) -> void:
	if not show_hp_text or _hp_text == null:
		return
	if _hp_text.has_method("set_unit_name"):
		_hp_text.set_unit_name(unit_name)


# Bars grow from the left edge so the fill shrinks toward it as HP drops.
func _set_polygon(poly: Polygon2D, width: float) -> void:
	var left: float = -bar_width * 0.5
	poly.polygon = PackedVector2Array([
		Vector2(left, 0),
		Vector2(left + width, 0),
		Vector2(left + width, bar_height),
		Vector2(left, bar_height),
	])