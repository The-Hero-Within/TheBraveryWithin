extends RefCounted
class_name CutsceneStage

## What the steps of one playing cutscene act on: the scene, its camera, the fade and the sounds.

var fade: CutsceneFade

var _root: Node
var _sound_parent: Node
var _actors: Dictionary = {}
var _sounds: Array[AudioStreamPlayer] = []


func _init(root: Node, sound_parent: Node) -> void:
	_root = root
	_sound_parent = sound_parent
	fade = CutsceneFade.new()
	sound_parent.add_child(fade)


func actor(path: NodePath) -> CutsceneActor:
	var node: Node2D = _root.get_node_or_null(path) as Node2D if not path.is_empty() else null
	if node == null:
		push_warning("Cutscene: %s has no actor at %s" % [_root.name, path])
		return null
	if not _actors.has(node):
		_actors[node] = CutsceneActor.new(node)
	return _actors[node]


func point(path: NodePath, fallback: Vector2) -> Vector2:
	if path.is_empty():
		return fallback
	var node: Node2D = _root.get_node_or_null(path) as Node2D
	if node == null:
		push_warning("Cutscene: %s has nothing at %s" % [_root.name, path])
		return fallback
	return node.global_position


## Shows something over the scene. It goes away with the cutscene player at the latest.
func add_overlay(overlay: CanvasLayer) -> void:
	_sound_parent.add_child(overlay)


## Stops the battle's own camera easing first, so the two don't pull against each other.
func take_camera() -> Camera2D:
	if _root is BattleController:
		(_root as BattleController).camera_rig.freeze_in_place()
	return _root.get_viewport().get_camera_2d()


func clamp_camera(at: Vector2) -> Vector2:
	if _root is BattleController:
		return BattleArenaBounds.clamp_camera_position(at, BattleArenaBounds.rect_from_scene(_root))
	return at


func play_sound(sound: AudioStream, volume_db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = sound
	player.volume_db = volume_db
	GameAudioSettings.assign_sfx(player)
	_sound_parent.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	_sounds.append(player)
	return player


func stop_sounds() -> void:
	for player in _sounds:
		if is_instance_valid(player):
			player.queue_free()
	_sounds.clear()


## Free roam sets its own facing every frame. Battles never do, so a mirrored actor would stay mirrored.
func restore_battle_facing() -> void:
	if _root is BattleController:
		for found in _actors.values():
			(found as CutsceneActor).restore_flip()
