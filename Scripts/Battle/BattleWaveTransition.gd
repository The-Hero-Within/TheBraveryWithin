extends Node
class_name BattleWaveTransition

## Between-wave walk and banner. Living party members play the walk on their battle
## spots while the next enemies walk onto theirs. Combat starts when that arrival finishes.

const ENEMY_SLIDE_SPEED := 48.0
const ENEMY_OFFSTAGE_OFFSET := 100.0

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
	_banner.play(next_wave_number)
	if _approach_camera != null:
		_approach_camera.start_follow(_battle)
	_start_party_walk_onto_spots()
	_play_party_walk()
	while (_arrival.is_arriving() or _enemy_arrival.is_arriving()) and _playing:
		_play_party_walk()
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


func _start_party_walk_onto_spots() -> void:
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
		if actor.global_position.distance_to(points[i].global_position) <= 1.0:
			continue
		actors.append(actor)
		targets.append(points[i].global_position)
	if actors.is_empty():
		return
	_arrival.start_arrival(actors, targets, BattleWaveArrival.ARRIVAL_SPEED, true)


func _play_party_walk() -> void:
	for actor in _living_party():
		if not actor.is_walking():
			actor.play_walk()


func _stop_party_walk() -> void:
	for actor in _living_party():
		actor.play_idle()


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
