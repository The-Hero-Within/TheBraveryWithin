extends Node
class_name BattleWaveTransition

## Between-wave walk and banner. The party approaches the next enemies, then settles on player markers.

const APPROACH_GAP := 56.0
const APPROACH_DISTANCE := 150.0

var _battle: BattleController
var _walk: BattleWaveWalk
var _arrival: BattleWaveArrival
var _banner: BattleWaveBanner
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
	_banner = BattleWaveBanner.new()
	_banner.name = "BattleWaveBanner"
	add_child(_banner)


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
	_spawn_next_wave_on_markers(next_wave_number)
	_run_party_approach_then_settle()
	await _banner.play(next_wave_number)
	while _arrival.is_arriving():
		await get_tree().process_frame
	_arrived_in_place = true
	_playing = false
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


func banner() -> BattleWaveBanner:
	return _banner


func _spawn_next_wave_on_markers(next_wave_number: int) -> void:
	if _battle == null or _battle.wave_manager == null:
		return
	_battle.wave_manager.spawn_wave_number(_battle, next_wave_number, true)
	_battle.collect_battle_actors()
	for enemy in _battle.enemy_actors:
		if enemy != null:
			enemy.play_idle()
			enemy.refresh_health_bar()


func _run_party_approach_then_settle() -> void:
	_start_party_approach()
	while _arrival.is_arriving() and _playing:
		await get_tree().process_frame
	if _playing:
		_start_party_settle()


func _start_party_approach() -> void:
	if _battle == null:
		return
	var actors: Array[Node2D] = []
	var targets: Array[Vector2] = []
	var enemy_line_x: float = _leftmost_enemy_x()
	for actor in _living_party():
		var approach_x: float = actor.global_position.x + APPROACH_DISTANCE
		if enemy_line_x > 0.0:
			approach_x = minf(approach_x, enemy_line_x - APPROACH_GAP)
		approach_x = maxf(approach_x, actor.global_position.x)
		actors.append(actor)
		targets.append(Vector2(approach_x, actor.global_position.y))
	_arrival.start_arrival(actors, targets)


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
	_arrival.start_arrival(actors, targets)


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
