extends Node2D
class_name MiniGame

## The timing bar: a small upright bar beside the attacker, with a white marker running up
## and down it. Space stops the marker. The green middle is the preferred area, yellow and
## orange still hit for less, and the red ends miss.

signal completed(result: Dictionary)  # { "success": bool, "quality": float, "grade": String, "timed_out": bool }

const BAR_SIZE := Vector2(7, 40)
const MARKER_HEIGHT := 3.0
## One pass up or down the bar takes 0.8 seconds.
const MARKER_SPEED := 50.0
## How far from the middle each area reaches, where 1 is the end of the bar.
const GREEN_REACH := 0.2
const HIT_REACH := 0.75
## Where the bar's bottom left corner stands, measured from the attacker's feet.
const BESIDE_ATTACKER := Vector2(18, -6)
const SHOW_RESULT_SECONDS := 0.3
const OUTLINE_COLOR := Color("#e8b65a")
const EDGE_COLOR := Color("#241611")
const MARKER_COLOR := Color("#fffdf2")
const GREEN := Color("#6fa83c")
const YELLOW := Color("#e3c04a")
const ORANGE := Color("#d9822b")
const RED := Color("#b8402e")
const GREEN_SHADE := Color(0.78, 1.0, 0.62, 0.4)

var _running: bool = false
## The marker's middle, in pixels up from the bottom of the bar.
var _marker: float = 0.0
var _direction: float = 1.0
var _elapsed: float = 0.0
var _colors: Gradient
var _key: Label


func _ready() -> void:
	z_index = 80
	visible = false
	_colors = Gradient.new()
	_colors.offsets = PackedFloat32Array([0.0, GREEN_REACH, 0.45, 0.7, 1.0])
	_colors.colors = PackedColorArray([GREEN, GREEN, YELLOW, ORANGE, RED])
	_key = Label.new()
	_key.text = "SPACE"
	_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	BraveryUITypography.apply_name_label(_key, BraveryUITypography.PLACEHOLDER_FONT_SIZE)
	# The usual tan fill is lost against the dusty ground, so the caption matches the marker.
	_key.label_settings.font_color = MARKER_COLOR
	add_child(_key)
	# To the right of the bar, level with the green area, clear of the attacker's sprite.
	_key.position = Vector2(BAR_SIZE.x + 5.0, -(BAR_SIZE.y + _key.get_minimum_size().y) * 0.5)


## Stands the bar beside `attacker` and starts the marker at the bottom.
func run(_minigame_type: String, attacker: BattleActor = null) -> void:
	if attacker != null:
		global_position = attacker.global_position + BESIDE_ATTACKER
	_marker = 0.0
	_direction = 1.0
	_elapsed = 0.0
	_running = true
	visible = true
	queue_redraw()


func complete_perfect() -> void:
	if not _running:
		return
	_marker = BAR_SIZE.y * 0.5
	_resolve(false)


## 1 in the green area, falling to 0.1 at the edge of the red, and 0 inside it.
func quality_at(marker: float) -> float:
	var from_middle: float = absf(marker / BAR_SIZE.y - 0.5) * 2.0
	if from_middle <= GREEN_REACH:
		return 1.0
	if from_middle >= HIT_REACH:
		return 0.0
	return remap(from_middle, GREEN_REACH, HIT_REACH, 0.98, 0.1)


func _process(delta: float) -> void:
	if not _running:
		return
	_elapsed += delta
	if _elapsed >= BattleMinigameTiming.COMPLETE_SECONDS:
		_resolve(true)
		return
	_marker += MARKER_SPEED * _direction * delta
	if _marker >= BAR_SIZE.y:
		_marker = BAR_SIZE.y
		_direction = -1.0
	elif _marker <= 0.0:
		_marker = 0.0
		_direction = 1.0
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not _running:
		return
	if not event.is_action_pressed("ui_accept"):
		return
	get_viewport().set_input_as_handled()
	_resolve(false)


func _resolve(timed_out: bool) -> void:
	_running = false
	var quality: float = 0.0 if timed_out else quality_at(_marker)
	var success: bool = quality > 0.0
	var grade: String = "bad"
	if quality >= 0.99:
		grade = "perfect"
	elif success:
		grade = "other"
	queue_redraw()
	completed.emit({
		"success": success,
		"quality": quality,
		"grade": grade,
		"timed_out": timed_out,
	})
	await get_tree().create_timer(SHOW_RESULT_SECONDS, false).timeout
	if not _running:
		visible = false


# Drawn up from the bar's bottom left corner.
func _draw() -> void:
	var bar := Rect2(0, -BAR_SIZE.y, BAR_SIZE.x, BAR_SIZE.y)
	draw_rect(bar.grow(2), EDGE_COLOR)
	draw_rect(bar.grow(1), OUTLINE_COLOR)
	for row in range(int(BAR_SIZE.y)):
		var from_middle: float = absf((row + 0.5) / BAR_SIZE.y - 0.5) * 2.0
		draw_rect(Rect2(0, -row - 1, BAR_SIZE.x, 1), _colors.sample(from_middle))
	var green_half: float = BAR_SIZE.y * 0.5 * GREEN_REACH
	draw_rect(Rect2(0, -BAR_SIZE.y * 0.5 - green_half, BAR_SIZE.x, green_half * 2.0), GREEN_SHADE)
	var marker := Rect2(-2, -_marker - MARKER_HEIGHT * 0.5, BAR_SIZE.x + 4, MARKER_HEIGHT)
	draw_rect(marker.grow(1), EDGE_COLOR)
	draw_rect(marker, MARKER_COLOR)
