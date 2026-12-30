extends Node
class_name BattleWaveTransition

## Between-wave walk and banner. The party keeps its V while approaching, then settles on player markers.
## Next-wave enemies slide in slowly from the side onto their combat markers.

const APPROACH_GAP := 56.0
const APPROACH_DISTANCE := 150.0
const ENEMY_SLIDE_SPEED := 48.0

var _battle: BattleController
var _walk: BattleWaveWalk
var _arrival: BattleWaveArrival
var _enemy_arrival: BattleWaveArrival
var _banner: BattleWaveBanner
var _approach_camera: BattleWaveApproachCamera
var _playing: bool = false
var _arrived_in_place: bool = false


func _ready() -> void:
	_battle = get_parent() as BattleController
	_walk = BattleWaveWalk.new()
	_walk.name = "BattleWaveWalk"
	add_child(_walk)
	_arrival = BattleWaveArrival.new()
	_arrival.name = "BattleWaveArrival"
	add_child(_arrival)
	_enemy_arrival = BattleWaveArrival.new()
	_enemy_arrival.name = "BattleWaveEnemyArrival"
	add_child(_enemy_arrival)
	_banner = BattleWaveBanner.new()
	_banner.name = "BattleWaveBanner"
	add_child(_banner)
	_approach_camera = BattleWaveApproachCamera.new()
	_approach_camera.name = "BattleWaveApproachCamera"
	add_child(_approach_camera)


func play(next_wave_number: int, allow_shop: bool = true) -> void:
	if _playing or _battle == null:
		return
	_playing = true
	_arrived_in_place = false
	var cleared_wave: int = 0
	if _battle.wave_manager != null:
		cleared_wave = _battle.wave_manager.current_wave_number
	var shop_next: bool = allow_shop and BattleShopSchedule.is_shop_after_wave(cleared_wave)
	if shop_next:
		_walk.start_walk(_battle)
		await _banner.play_text("Shop")
		_walk.stop_walk()
		_playing = false
		var shop: BattleShopEncounter = _battle.get_node_or_null("BattleShopEncounter") as BattleShopEncounter
		if shop != null:
			shop.open_shop()
		return
	_spawn_next_wave_offstage(next_wave_number)
	_start_enemy_slide()
	_run_party_approach_then_settle()
	await _banner.play(next_wave_number)
	while _arrival.is_arriving() or _enemy_arrival.is_arriving():
		_keep_party_walking()
		await get_tree().process_frame
	if _approach_camera != null:
		_approach_camera.stop_follow()
	_playing = false
	_stop_party_walk()
	_arrived_in_place = true
	if _battle.wave_manager != null and _battle.wave_manager.waiting_for_wave_start:
		_battle.start_next_wave()


func consume_arrived_in_place() -> bool:
	var arrived: bool = _arrived_in_place
	_arrived_in_place = false
	return arrived


func is_playing() -> bool:
	return _playing


func walk() -> BattleWaveWalk:
	return _walk


func arrival() -> BattleWaveArrival:
	return _arrival


func enemy_arrival() -> BattleWaveArrival:
	return _enemy_arrival


func approach_camera() -> BattleWaveApproachCamera:
	return _approach_camera


func banner() -> BattleWaveBanner:
	return _banner


func _spawn_next_wave_offstage(next_wave_number: int) -> void:
	if _battle == null or _battle.wave_manager == null:
		return
	_battle.wave_manager.spawn_wave_number(_battle, next_wave_number, false)
	_battle.collect_battle_actors()
	for enemy in _battle.enemy_actors:
		if enemy != null:
			enemy.play_idle()
			enemy.refresh_health_bar()


func _start_enemy_slide() -> void:
	if _battle == null:
		return
	var spawn_points: BattleSpawnPoints = _battle.get_node_or_null("BattleSpawnPoints") as BattleSpawnPoints
	if spawn_points == null:
		return
	var ordered: Array[BattleActor] = _battle.enemy_actors.duplicate()
	ordered.sort_custom(func(a: BattleActor, b: BattleActor) -> bool:
		return String(a.name) < String(b.name)
	)
	var actors: Array[Node2D] = []
	var targets: Array[Vector2] = []
	for i in range(ordered.size()):
		var actor: BattleActor = ordered[i]
		var point: Node2D = spawn_points.enemy_point(i)
		if actor == null or point == null:
			continue
		actors.append(actor)
		targets.append(point.global_position)
	_enemy_arrival.start_arrival(actors, targets, ENEMY_SLIDE_SPEED)


func _run_party_approach_then_settle() -> void:
	_start_party_approach()
	if _approach_camera != null:
		_approach_camera.start_follow(_battle)
	while _arrival.is_arriving() and _playing:
		await get_tree().process_frame
	if _approach_camera != null:
		_approach_camera.stop_follow()
	if _playing:
		_start_party_settle()
	while _arrival.is_arriving() and _playing:
		await get_tree().process_frame
	while _playing:
		_keep_party_walking()
		await get_tree().process_frame


func _start_party_approach() -> void:
	if _battle == null:
		return
	var actors: Array[Node2D] = []
	var targets: Array[Vector2] = []
	var offset_x: float = _party_approach_offset()
	for actor in _living_party():
		actors.append(actor)
		targets.append(actor.global_position + Vector2(offset_x, 0.0))
	_arrival.start_arrival(actors, targets, BattleWaveArrival.ARRIVAL_SPEED, true)


func _start_party_settle() -> void:
	if _battle == null:
		return
	var spawn_points: BattleSpawnPoints = _battle.get_node_or_null("BattleSpawnPoints") as BattleSpawnPoints
	if spawn_points == null:
		return
	var points: Array[Node2D] = spawn_points.player_points()
	var actors: Array[Node2D] = []
	var targets: Array[Vector2] = []
	var count: int = mini(_battle.player_actors.size(), points.size())
	for i in range(count):
		var actor: BattleActor = _battle.player_actors[i]
		if actor == null or not is_instance_valid(actor) or points[i] == null:
			continue
		if actor.is_defeated() or actor.is_queued_for_deletion() or not actor.visible:
			continue
		actors.append(actor)
		targets.append(points[i].global_position)
	_arrival.start_arrival(actors, targets, BattleWaveArrival.ARRIVAL_SPEED, true)


func _keep_party_walking() -> void:
	for actor in _living_party():
		if not actor.is_walking():
			actor.play_walk()


func _stop_party_walk() -> void:
	for actor in _living_party():
		actor.play_idle()


func _party_approach_offset() -> float:
	var living: Array[BattleActor] = _living_party()
	if living.is_empty():
		return 0.0
	var front_x: float = living[0].global_position.x
	for actor in living:
		front_x = maxf(front_x, actor.global_position.x)
	var offset_x: float = APPROACH_DISTANCE
	var enemy_line_x: float = _leftmost_enemy_marker_x()
	if enemy_line_x > 0.0:
		offset_x = minf(offset_x, enemy_line_x - APPROACH_GAP - front_x)
	return maxf(offset_x, 0.0)


func _living_party() -> Array[BattleActor]:
	var living: Array[BattleActor] = []
	if _battle == null:
		return living
	for actor in _battle.player_actors:
		if actor == null or not is_instance_valid(actor):
			continue
		if actor.is_defeated() or actor.is_queued_for_deletion() or not actor.visible:
			continue
		living.append(actor)
	return living


func _leftmost_enemy_marker_x() -> float:
	var leftmost: float = 0.0
	if _battle == null:
		return leftmost
	var spawn_points: BattleSpawnPoints = _battle.get_node_or_null("BattleSpawnPoints") as BattleSpawnPoints
	if spawn_points == null:
		return _leftmost_enemy_x()
	var count: int = mini(_battle.enemy_actors.size(), spawn_points.enemy_points().size())
	for i in range(count):
		var point: Node2D = spawn_points.enemy_point(i)
		if point == null:
			continue
		if leftmost <= 0.0 or point.global_position.x < leftmost:
			leftmost = point.global_position.x
	if leftmost <= 0.0:
		return _leftmost_enemy_x()
	return leftmost


func _leftmost_enemy_x() -> float:
	var leftmost: float = 0.0
	if _battle == null:
		return leftmost
	for enemy in _battle.enemy_actors:
		if enemy == null or not is_instance_valid(enemy) or enemy.is_defeated():
			continue
		if leftmost <= 0.0 or enemy.global_position.x < leftmost:
			leftmost = enemy.global_position.x
	return leftmost
