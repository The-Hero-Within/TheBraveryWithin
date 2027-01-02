extends Node2D
class_name BattleShotRingMinigame

## Timed shot prompt. One crosshair per shot. It appears on its target red,
## glows brighter until it turns orange, then fades. Click it when it is orange.

signal completed(result: Dictionary)
## The crosshair reached orange and is waiting for its click (see freeze_at_perfect).
signal frozen

const INNER_RADIUS := 16.0
const START_RADIUS := 52.0
const CLOSE_SECONDS := 0.9
const LATE_SECONDS := 0.15
const CLICK_RADIUS := 20.0
## How far from the middle of its target a crosshair can appear.
const SPAWN_REACH := 14.0
const PERFECT_GAP := 0.4
const CROSSHAIR: Texture2D = preload("res://Assets/UI/Dusty/crosshair.png")
const CROSSHAIR_GLOW: Texture2D = preload("res://Assets/UI/Dusty/crosshair_glow.png")
const START_COLOR := Color(0.72, 0.1, 0.08)
const PERFECT_COLOR := Color(1.0, 0.62, 0.16)
const GLOW_ALPHA := 0.7

var battle_root: Node
var target: BattleActor

var _running: bool = false
var _elapsed: float = 0.0
var _outer_radius: float = START_RADIUS
var _resolved: bool = false
var _managed_input: bool = false
## For the tutorial: the next crosshair stops when it turns orange and stays until it is clicked.
var freeze_at_perfect: bool = false


func set_managed_input(managed: bool) -> void:
	_managed_input = managed
	if managed:
		set_process_unhandled_input(false)


func _ready() -> void:
	z_index = 80
	visible = false
	set_process(false)
	set_process_unhandled_input(false)


func is_running() -> bool:
	return _running


func spawn_position() -> Vector2:
	return global_position


func outer_radius() -> float:
	return _outer_radius


func run(root: Node, shot_target: BattleActor = null) -> void:
	battle_root = root
	target = shot_target
	global_position = _pick_spawn()
	_elapsed = 0.0
	_outer_radius = START_RADIUS
	_resolved = false
	_running = true
	visible = true
	set_process(true)
	set_process_unhandled_input(not _managed_input)
	queue_redraw()


func complete_perfect() -> void:
	if not _running:
		return
	_outer_radius = INNER_RADIUS
	_resolve_click(global_position)


func click_at(world_position: Vector2) -> void:
	if not _running:
		return
	_resolve_click(world_position)


func quality_for_gap(gap: float) -> float:
	if gap <= PERFECT_GAP:
		return 1.0
	var max_gap: float = maxf(START_RADIUS - INNER_RADIUS, 0.01)
	var quality: float = 1.0 - clampf(gap / max_gap, 0.0, 1.0)
	return clampf(quality, 0.1, 1.0)


func _process(delta: float) -> void:
	if not _running:
		return
	_elapsed += delta
	if freeze_at_perfect and _elapsed >= CLOSE_SECONDS:
		_elapsed = CLOSE_SECONDS
		_outer_radius = INNER_RADIUS
		set_process(false)
		queue_redraw()
		frozen.emit()
		return
	var close_t: float = clampf(_elapsed / CLOSE_SECONDS, 0.0, 1.0)
	_outer_radius = lerpf(START_RADIUS, INNER_RADIUS, close_t)
	if _elapsed > CLOSE_SECONDS:
		var late_t: float = (_elapsed - CLOSE_SECONDS) / LATE_SECONDS
		_outer_radius = INNER_RADIUS - (START_RADIUS - INNER_RADIUS) * 0.12 * late_t
	queue_redraw()
	if _elapsed >= CLOSE_SECONDS + LATE_SECONDS:
		_finish(false, 0.0, true)


func _unhandled_input(event: InputEvent) -> void:
	if not _running or _managed_input:
		return
	if not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if mouse.button_index != MOUSE_BUTTON_LEFT or not mouse.pressed:
		return
	get_viewport().set_input_as_handled()
	var at: Vector2 = get_global_mouse_position()
	# Only a click on the waiting crosshair counts while it is being taught.
	if freeze_at_perfect and (is_processing() or at.distance_to(global_position) > CLICK_RADIUS):
		return
	_resolve_click(at)


func _resolve_click(world_position: Vector2) -> void:
	if world_position.distance_to(global_position) > CLICK_RADIUS:
		_finish(false, 0.0, false)
		return
	if _elapsed > CLOSE_SECONDS + LATE_SECONDS or _outer_radius < INNER_RADIUS - 4.0:
		_finish(false, 0.0, true)
		return
	var gap: float = absf(_outer_radius - INNER_RADIUS)
	var quality: float = quality_for_gap(gap)
	_finish(quality > 0.0, quality, false)


func _finish(success: bool, quality: float, timed_out: bool) -> void:
	if _resolved:
		return
	_resolved = true
	_running = false
	freeze_at_perfect = false
	visible = false
	set_process(false)
	set_process_unhandled_input(false)
	queue_redraw()
	var grade: String = "bad"
	if quality >= 0.99:
		grade = "perfect"
	elif success:
		grade = "other"
	completed.emit({
		"success": success,
		"quality": quality,
		"grade": grade,
		"timed_out": timed_out,
	})


func _draw() -> void:
	if not _running:
		return
	var glow: float = clampf(_elapsed / CLOSE_SECONDS, 0.0, 1.0)
	var fade: float = 1.0 - clampf((_elapsed - CLOSE_SECONDS) / LATE_SECONDS, 0.0, 1.0)
	var color: Color = START_COLOR.lerp(PERFECT_COLOR, glow)
	color.a = fade
	draw_texture(CROSSHAIR_GLOW, -CROSSHAIR_GLOW.get_size() * 0.5, Color(color, glow * GLOW_ALPHA * fade))
	draw_texture(CROSSHAIR, -CROSSHAIR.get_size() * 0.5, color)


func _pick_spawn() -> Vector2:
	if target == null or not is_instance_valid(target):
		return Vector2(400, 240)
	var sprite: AnimatedSprite2D = target.get_sprite()
	var body: Vector2 = sprite.global_position if sprite != null else target.global_position
	var spawn: Vector2 = body + Vector2(randf_range(-SPAWN_REACH, SPAWN_REACH), randf_range(-SPAWN_REACH, SPAWN_REACH))
	if battle_root != null:
		spawn = BattleArenaBounds.clamp_camera_position(
			spawn,
			BattleArenaBounds.rect_from_scene(battle_root)
		)
	return spawn
