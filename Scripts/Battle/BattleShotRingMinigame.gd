extends Node2D
class_name BattleShotRingMinigame

## Osu-style shot prompt. One ring per shot. A circle appears near the enemies,
## then an outer ring closes quickly. Click when the rings meet.

signal completed(result: Dictionary)

const INNER_RADIUS := 16.0
const START_RADIUS := 52.0
const CLOSE_SECONDS := 0.9
const LATE_SECONDS := 0.15
const CLICK_RADIUS := 20.0
const MIN_SPAWN_OFFSET := 32.0
const MAX_SPAWN_OFFSET := 64.0
const PERFECT_GAP := 0.4
const RING_WIDTH := 2.0

var battle_root: Node
var target: BattleActor

var _running: bool = false
var _elapsed: float = 0.0
var _outer_radius: float = START_RADIUS
var _resolved: bool = false
var _managed_input: bool = false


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
	_resolve_click(get_global_mouse_position())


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
	draw_circle(Vector2.ZERO, INNER_RADIUS, Color(0.95, 0.82, 0.35, 0.28))
	draw_arc(Vector2.ZERO, INNER_RADIUS, 0.0, TAU, 48, Color(0.95, 0.86, 0.45, 1.0), RING_WIDTH, true)
	draw_arc(Vector2.ZERO, maxf(_outer_radius, 1.0), 0.0, TAU, 64, Color(0.98, 0.95, 0.82, 1.0), RING_WIDTH, true)


func _pick_spawn() -> Vector2:
	var anchors: Array[BattleActor] = _living_enemies()
	if target != null and is_instance_valid(target) and target.is_in_group("battle_players"):
		anchors = _living_players()
	if anchors.is_empty() and target != null and is_instance_valid(target):
		anchors.append(target)
	if anchors.is_empty():
		return Vector2(400, 240)
	var anchor: BattleActor = anchors[randi() % anchors.size()]
	if target != null and is_instance_valid(target) and not target.is_defeated() and randf() < 0.65:
		anchor = target
	var angle: float = randf() * TAU
	var distance: float = randf_range(MIN_SPAWN_OFFSET, MAX_SPAWN_OFFSET)
	var spawn: Vector2 = anchor.global_position + Vector2.from_angle(angle) * distance
	if battle_root != null:
		spawn = BattleArenaBounds.clamp_camera_position(
			spawn,
			BattleArenaBounds.rect_from_scene(battle_root)
		)
	if spawn.distance_to(anchor.global_position) < MIN_SPAWN_OFFSET * 0.5:
		spawn = anchor.global_position + Vector2(MIN_SPAWN_OFFSET, -MIN_SPAWN_OFFSET * 0.5)
	return spawn


func _living_players() -> Array[BattleActor]:
	var living: Array[BattleActor] = []
	if battle_root == null:
		return living
	var battle: BattleController = battle_root as BattleController
	if battle == null:
		return living
	for player in battle.player_actors:
		if player == null or not is_instance_valid(player):
			continue
		if player.is_defeated() or player.is_queued_for_deletion() or not player.visible:
			continue
		living.append(player)
	return living


func _living_enemies() -> Array[BattleActor]:
	var living: Array[BattleActor] = []
	if battle_root == null:
		return living
	var battle: BattleController = battle_root as BattleController
	if battle == null:
		return living
	for enemy in battle.enemy_actors:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.is_defeated() or enemy.is_queued_for_deletion() or not enemy.visible:
			continue
		living.append(enemy)
	return living
