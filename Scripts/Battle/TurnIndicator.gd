extends Node2D
class_name TurnIndicator

# Visual marker for the unit whose turn it is: a bobbing arrow above the
# head and a ring on the ground. BattleController calls mark() with the
# current actor and toggles visibility; this script only draws.
# The ring circles the unit: its far half is drawn behind the unit's art
# (as the unit's first child) and its near half in front.

const RING: Texture2D = preload("res://Assets/UI/Dusty/turn_ring.png")
const ARROW: Texture2D = preload("res://Assets/UI/Dusty/turn_arrow.png")

# Space between the top of the actor's art and the arrow tip.
@export var arrow_gap: float = 3.0
@export var bob_amplitude: float = 2.0
@export var bob_speed: float = 5.0
# How far the ring's centre sits above the bottom of the actor's art.
@export var ring_lift: float = 3.0

var _time: float = 0.0
# Top and bottom of the actor's art, measured from its origin.
var _head: float = -42.0
var _feet: float = 9.0
# Far half of the ring. Lives inside the marked actor so it draws behind it.
var _back: Sprite2D


func _ready() -> void:
	# The arrow and the ring's near half stay in front of unit art.
	z_index = 2


## Moves onto `actor` and fits the arrow and ring to what its idle frame draws.
func mark(actor: BattleActor) -> void:
	global_position = actor.global_position
	_put_back_half_behind(actor)
	var sprite: AnimatedSprite2D = actor.get_sprite()
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(actor.get_idle_animation_name()):
		return
	var frame: Texture2D = sprite.sprite_frames.get_frame_texture(actor.get_idle_animation_name(), 0)
	var used: Rect2 = Rect2(frame.get_image().get_used_rect())
	var frame_top: float = sprite.offset.y - (frame.get_height() / 2.0 if sprite.centered else 0.0)
	_head = to_local(sprite.to_global(Vector2(0, frame_top + used.position.y))).y
	_feet = to_local(sprite.to_global(Vector2(0, frame_top + used.end.y))).y
	queue_redraw()


func _put_back_half_behind(actor: BattleActor) -> void:
	if not is_instance_valid(_back):
		_back = Sprite2D.new()
		_back.texture = RING
		_back.centered = false
		_back.region_enabled = true
		_back.region_rect = Rect2(Vector2.ZERO, Vector2(RING.get_width(), RING.get_height() / 2.0))
	if _back.get_parent() != actor:
		if _back.get_parent() != null:
			_back.get_parent().remove_child(_back)
		actor.add_child(_back)
		actor.move_child(_back, 0)


func _ring_top_left() -> Vector2:
	var ring_size: Vector2 = RING.get_size()
	return Vector2(-ring_size.x / 2.0, _feet - ring_lift - ring_size.y / 2.0).round()


func _process(delta: float) -> void:
	if is_instance_valid(_back):
		_back.visible = visible
		_back.global_position = global_position + _ring_top_left()
	if not visible:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var half := Vector2(RING.get_width(), RING.get_height() / 2.0)
	draw_texture_rect_region(RING, Rect2(_ring_top_left() + Vector2(0, half.y), half), Rect2(Vector2(0, half.y), half))
	var bob: float = sin(_time * bob_speed) * bob_amplitude
	var arrow_size: Vector2 = ARROW.get_size()
	draw_texture(ARROW, Vector2(-arrow_size.x / 2.0, _head - arrow_gap - arrow_size.y + bob).round())
