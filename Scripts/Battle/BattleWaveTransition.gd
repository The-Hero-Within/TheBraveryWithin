extends Node
class_name BattleWaveTransition

## Between-wave walk and banner. Next-wave enemies arrive while the transition is still moving.

const PARTY_RETURN_DELAY_SECONDS := 0.9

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
	_walk.start_walk(_battle)
	var cleared_wave: int = 0
	if _battle.wave_manager != null:
		cleared_wave = _battle.wave_manager.current_wave_number
	var shop_next: bool = allow_shop and BattleShopSchedule.is_shop_after_wave(cleared_wave)
	if shop_next:
		await _banner.play_text("Shop")
		_walk.stop_walk()
		_playing = false
		var shop: BattleShopEncounter = _battle.get_node_or_null("BattleShopEncounter") as BattleShopEncounter
		if shop != null:
			shop.open_shop()
		return
	_spawn_next_wave_offstage(next_wave_number)
	_start_enemy_arrival()
	_return_party_during_banner()
	await _banner.play(next_wave_number)
	_walk.stop_walk()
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


func _spawn_next_wave_offstage(next_wave_number: int) -> void:
	if _battle == null or _battle.wave_manager == null:
		return
	_battle.wave_manager.spawn_wave_number(_battle, next_wave_number, false)
	_battle.collect_battle_actors()


func _start_enemy_arrival() -> void:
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
	_arrival.start_arrival(actors, targets)


func _return_party_during_banner() -> void:
	var started_msec: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started_msec) < PARTY_RETURN_DELAY_SECONDS * 1000.0:
		if not _playing:
			return
		await get_tree().process_frame
	if not _playing or _battle == null:
		return
	_walk.stop_walk()
	var spawn_points: BattleSpawnPoints = _battle.get_node_or_null("BattleSpawnPoints") as BattleSpawnPoints
	if spawn_points == null:
		return
	var players: Array[BattleActor] = []
	for node in get_tree().get_nodes_in_group("battle_players"):
		if node is BattleActor and _battle.is_ancestor_of(node) and not (node as BattleActor).is_defeated():
			players.append(node as BattleActor)
	var points: Array[Node2D] = spawn_points.player_points()
	var actors: Array[Node2D] = []
	var targets: Array[Vector2] = []
	var count: int = mini(players.size(), points.size())
	for i in range(count):
		if players[i] == null or points[i] == null:
			continue
		actors.append(players[i])
		targets.append(points[i].global_position)
	var enemy_actors: Array[Node2D] = []
	var enemy_targets: Array[Vector2] = []
	if _arrival.is_arriving():
		for actor in _battle.enemy_actors:
			if actor == null:
				continue
			enemy_actors.append(actor)
			enemy_targets.append(_enemy_marker_for(actor, spawn_points))
	_arrival.start_arrival(actors + enemy_actors, targets + enemy_targets)


func _enemy_marker_for(actor: BattleActor, spawn_points: BattleSpawnPoints) -> Vector2:
	var ordered: Array[BattleActor] = _battle.enemy_actors.duplicate()
	ordered.sort_custom(func(a: BattleActor, b: BattleActor) -> bool:
		return String(a.name) < String(b.name)
	)
	var index: int = ordered.find(actor)
	var point: Node2D = spawn_points.enemy_point(index)
	if point == null:
		return actor.global_position
	return point.global_position
