extends Node2D
class_name TurnIndicator

# Visual marker for the unit whose turn it is: a bobbing arrow above the
# head and a ring on the ground. BattleController moves this node onto the
# current actor and toggles visibility; this script only draws.

@export var arrow_color: Color = Color(1.0, 0.9, 0.2, 1.0)
@export var arrow_outline_color: Color = Color(0.25, 0.15, 0.0, 1.0)
@export var ring_color: Color = Color(1.0, 0.9, 0.2, 0.6)

# Distance from the actor's origin (feet) up to the arrow tip.
@export var arrow_height: float = 42.0
@export var arrow_size: Vector2 = Vector2(10, 8)
@export var bob_amplitude: float = 3.0
@export var bob_speed: float = 6.0

@export var ring_radius: float = 15.0
@export var ring_squash: float = 0.35
@export var ring_line_width: float = 1.5

var _time: float = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	# Ground ring, squashed into an ellipse for perspective.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, ring_squash))
	draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 32, ring_color, ring_line_width, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Downward-pointing arrow that bobs above the actor's head.
	var bob: float = sin(_time * bob_speed) * bob_amplitude
	var tip := Vector2(0.0, -arrow_height + bob)
	var points := PackedVector2Array([
		tip,
		tip + Vector2(-arrow_size.x * 0.5, -arrow_size.y),
		tip + Vector2(arrow_size.x * 0.5, -arrow_size.y),
	])
	draw_colored_polygon(points, arrow_color)
	draw_polyline(points + PackedVector2Array([tip]), arrow_outline_color, 1.0, true)
