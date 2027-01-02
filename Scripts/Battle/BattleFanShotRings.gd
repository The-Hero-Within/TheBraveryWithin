extends Node2D
class_name BattleFanShotRings

## Spawns several shot rings for one move, one on each shot's target. Each ring appears
## after the authored interval and decides its own shot. Clicks go to the closest open ring.

signal shot_resolved(index: int, result: Dictionary)

var battle_root: Node
var targets: Array[BattleActor] = []

var _rings: Array[BattleShotRingMinigame] = []
var _results: Array[Dictionary] = []
var _spawn_times_msec: Array[int] = []
var _running: bool = false
var _spawned: int = 0
var _resolved: int = 0
var _count: int = 0


func is_running() -> bool:
	return _running


func spawned_count() -> int:
	return _spawned


func resolved_count() -> int:
	return _resolved


func spawn_times_msec() -> Array[int]:
	return _spawn_times_msec.duplicate()


func ring_at(index: int) -> BattleShotRingMinigame:
	if index < 0 or index >= _rings.size():
		return null
	return _rings[index]


func result_at(index: int) -> Dictionary:
	if index < 0 or index >= _results.size():
		return {}
	return _results[index]


func run(root: Node, shot_targets: Array[BattleActor], interval_seconds: float) -> void:
	_clear_rings()
	battle_root = root
	targets = shot_targets
	_count = targets.size()
	# Emptied first: results left from the last use would make every new ring look decided.
	_results.clear()
	_results.resize(_count)
	_spawn_times_msec.clear()
	_spawned = 0
	_resolved = 0
	_running = true
	set_process_unhandled_input(true)
	for index in range(_count):
		if index > 0 and interval_seconds > 0.0:
			await get_tree().create_timer(interval_seconds, false).timeout
		if not _running:
			return
		_spawn_ring(index)
	while _running and _resolved < _count:
		await get_tree().process_frame


func complete_oldest_perfect() -> void:
	for ring in _rings:
		if ring != null and ring.is_running():
			ring.complete_perfect()
			return


func click_at(world_position: Vector2) -> void:
	var ring: BattleShotRingMinigame = _ring_for_click(world_position)
	if ring != null:
		ring.click_at(world_position)


func stop() -> void:
	_running = false
	set_process_unhandled_input(false)
	_clear_rings()


func _spawn_ring(index: int) -> void:
	var ring := BattleShotRingMinigame.new()
	ring.name = "FanShotRing%d" % index
	ring.set_managed_input(true)
	add_child(ring)
	_rings.append(ring)
	_spawn_times_msec.append(Time.get_ticks_msec())
	_spawned += 1
	ring.completed.connect(_on_ring_completed.bind(index), CONNECT_ONE_SHOT)
	ring.run(battle_root, targets[index])


func _on_ring_completed(result: Dictionary, index: int) -> void:
	if index < 0 or index >= _results.size():
		return
	if not _results[index].is_empty():
		return
	_results[index] = result
	_resolved += 1
	shot_resolved.emit(index, result)
	if _resolved >= _count:
		_running = false
		set_process_unhandled_input(false)


func _unhandled_input(event: InputEvent) -> void:
	if not _running:
		return
	if not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if mouse.button_index != MOUSE_BUTTON_LEFT or not mouse.pressed:
		return
	get_viewport().set_input_as_handled()
	click_at(get_global_mouse_position())


func _ring_for_click(world_position: Vector2) -> BattleShotRingMinigame:
	var chosen: BattleShotRingMinigame = null
	var best_distance: float = INF
	var oldest: BattleShotRingMinigame = null
	for ring in _rings:
		if ring == null or not ring.is_running():
			continue
		if oldest == null:
			oldest = ring
		var distance: float = world_position.distance_to(ring.spawn_position())
		if distance <= BattleShotRingMinigame.CLICK_RADIUS and distance < best_distance:
			best_distance = distance
			chosen = ring
	if chosen != null:
		return chosen
	return oldest


func _clear_rings() -> void:
	for ring in _rings:
		if ring != null and is_instance_valid(ring):
			ring.queue_free()
	_rings.clear()
