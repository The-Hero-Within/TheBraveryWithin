extends Node
class_name BattleWaveApproachCamera

## Follow the party for as long as they translate between waves.
## Same speed and duration as the walk. When they stop on their markers,
## stop with them and restore the normal combat camera framing.

const SPEED := BattleWaveArrival.ARRIVAL_SPEED

var _battle: BattleController
var _following: bool = false
var _last_party_x: float = 0.0


func start_follow(battle: BattleController) -> void:
	_battle = battle
	_following = battle != null
	_last_party_x = _party_x()
	if _battle == null:
		return
	var rig: BattleCameraRig = _battle.get_node_or_null("BattleCameraRig") as BattleCameraRig
	if rig != null:
		rig.freeze_in_place()
		rig.player_owns_camera = true


func stop_follow() -> void:
	_following = false
	if _battle == null:
		return
	var rig: BattleCameraRig = _battle.get_node_or_null("BattleCameraRig") as BattleCameraRig
	if rig != null:
		rig.player_owns_camera = false
		rig.ease_home()


func is_following() -> bool:
	return _following


func _process(_delta: float) -> void:
	if not _following or _battle == null:
		return
	var party_x: float = _party_x()
	var dx: float = party_x - _last_party_x
	_last_party_x = party_x
	if is_zero_approx(dx):
		return
	var camera: Camera2D = _battle.get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		return
	camera.position.x += dx
	camera.position = BattleArenaBounds.clamp_camera_position(
		camera.position,
		BattleArenaBounds.rect_from_scene(_battle)
	)


func _party_x() -> float:
	if _battle == null:
		return _last_party_x
	var total: float = 0.0
	var count: int = 0
	for actor in _battle.player_actors:
		if actor == null or not is_instance_valid(actor):
			continue
		if actor.is_defeated() or actor.is_queued_for_deletion() or not actor.visible:
			continue
		total += actor.global_position.x
		count += 1
	if count <= 0:
		return _last_party_x
	return total / float(count)
