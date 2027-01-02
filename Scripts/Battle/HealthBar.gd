extends Node2D
class_name HealthBar

@export var bar_width: float = 22.0
@export var bar_height: float = 1.0
# Names under units are off: the turn bar and the portrait name the unit.
@export var show_hp_text: bool = false

@onready var _background: Polygon2D = $Background
@onready var _fill: Polygon2D = $Fill
@onready var _bp_background: Polygon2D = get_node_or_null("BpBackground") as Polygon2D
@onready var _bp_fill: Polygon2D = get_node_or_null("BpFill") as Polygon2D
@onready var _hp_text: Node2D = $HpText

var _show_bravery_bar: bool = false


func _ready() -> void:
	_set_polygon(_background, bar_width)
	_set_bravery_visible(_show_bravery_bar)
	_hp_text.visible = show_hp_text


func set_health(current: int, max_hp: int) -> void:
	var ratio: float = clamp(float(current) / float(max(max_hp, 1)), 0.0, 1.0)
	_set_polygon(_fill, bar_width * ratio)


func set_bravery(current: int, max_bp: int, show_bar: bool) -> void:
	_show_bravery_bar = show_bar
	_set_bravery_visible(show_bar)
	if not show_bar or _bp_fill == null:
		return
	var ratio: float = clamp(float(current) / float(max(max_bp, 1)), 0.0, 1.0)
	_set_polygon_at(_bp_fill, bar_width * ratio, 2.0)
	if _bp_background != null:
		_set_polygon_at(_bp_background, bar_width, 2.0)


func set_unit_name(unit_name: String) -> void:
	if not show_hp_text or _hp_text == null:
		return
	if _hp_text.has_method("set_unit_name"):
		_hp_text.set_unit_name(unit_name)


func set_name_color(color: Color) -> void:
	if not show_hp_text or _hp_text == null:
		return
	if _hp_text.has_method("set_name_color"):
		_hp_text.set_name_color(color)


func _set_bravery_visible(show_bar: bool) -> void:
	if _bp_background != null:
		_bp_background.visible = show_bar
	if _bp_fill != null:
		_bp_fill.visible = show_bar
	if _hp_text != null:
		_hp_text.position.y = 2.0 if show_bar else 0.0


# Bars grow from the left edge so the fill shrinks toward it as HP drops.
func _set_polygon(poly: Polygon2D, width: float) -> void:
	_set_polygon_at(poly, width, 0.0)


func _set_polygon_at(poly: Polygon2D, width: float, top: float) -> void:
	if poly == null:
		return
	var left: float = -bar_width * 0.5
	poly.polygon = PackedVector2Array([
		Vector2(left, top),
		Vector2(left + width, top),
		Vector2(left + width, top + bar_height),
		Vector2(left, top + bar_height),
	])