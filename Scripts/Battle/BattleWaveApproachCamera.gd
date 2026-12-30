extends Node
class_name BattleWaveApproachCamera

## During the between-wave party approach, move the battle camera toward the
## enemies at the same speed as the party walk. Settle, shop, and arcade start
## leave the camera alone.

const SPEED := BattleWaveArrival.ARRIVAL_SPEED

var _battle: BattleController
var _following: bool = false
var _last_front_x: float = 0.0


func start_follow(battle: BattleController) -> void:
	_battle = battle
	_following = battle != null
	_last_front_x = _front_party_x()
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


func is_following() -> bool:
	return _following


func _process(_delta: float) -> void:
	if not _following or _battle == null:
		return
	var front_x: float = _front_party_x()
	var dx: float = front_x - _last_front_x
	_last_front_x = front_x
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


func _front_party_x() -> float:
	if _battle == null:
		return _last_front_x
	var front_x: float = 0.0
	var found: bool = false
	for actor in _battle.player_actors:
		if actor == null or not is_instance_valid(actor):
			continue
		if actor.is_defeated() or actor.is_queued_for_deletion() or not actor.visible:
			continue
		if not found or actor.global_position.x > front_x:
			front_x = actor.global_position.x
			found = true
	if not found:
		return _last_front_x
	return front_x
