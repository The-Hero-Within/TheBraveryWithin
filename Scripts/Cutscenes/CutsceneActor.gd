extends RefCounted
class_name CutsceneActor

## Moves and animates one character for a cutscene, whichever kind of sprite it has.
## Free roam sprites have a walk for each direction. Battle sprites have one side view, which is
## mirrored for the other side: the party is drawn facing right and enemies facing left.

enum Facing { LEFT, RIGHT, UP, DOWN }

const DIRECTION_NAMES := {
	Facing.LEFT: "left",
	Facing.RIGHT: "right",
	Facing.UP: "back",
	Facing.DOWN: "front",
}

var _node: Node2D
var _sprite: AnimatedSprite2D
var _facing: Facing
var _drawn_facing: Facing
var _original_flip: bool = false


func _init(node: Node2D) -> void:
	_node = node
	var sprites: Array[Node] = node.find_children("*", "AnimatedSprite2D", true, false)
	if not sprites.is_empty():
		_sprite = sprites[0] as AnimatedSprite2D
		_original_flip = _sprite.flip_h
	_drawn_facing = Facing.LEFT if node.is_in_group("battle_enemies") else Facing.RIGHT
	_facing = _drawn_facing


func is_valid() -> bool:
	return is_instance_valid(_node) and not _node.is_queued_for_deletion()


func position() -> Vector2:
	return _node.global_position


func set_position(at: Vector2) -> void:
	_node.global_position = at


func face(direction: Facing) -> void:
	if _is_directional() or direction == Facing.LEFT or direction == Facing.RIGHT:
		_facing = direction


func face_along(offset: Vector2) -> void:
	if offset.is_zero_approx():
		return
	if absf(offset.x) > absf(offset.y) or (not _is_directional() and offset.x != 0.0):
		face(Facing.LEFT if offset.x < 0.0 else Facing.RIGHT)
	else:
		face(Facing.UP if offset.y < 0.0 else Facing.DOWN)


func walk() -> void:
	if _node is BattleActor:
		(_node as BattleActor).play_walk()
	else:
		_play_first(["walk_" + DIRECTION_NAMES[_facing], "walk", "idle"])
	_apply_flip()


func stand() -> void:
	var walk_name: String = "walk_" + DIRECTION_NAMES[_facing]
	if _node is BattleActor:
		(_node as BattleActor).play_idle()
	elif has_animation("idle_" + DIRECTION_NAMES[_facing]):
		_sprite.play("idle_" + DIRECTION_NAMES[_facing])
	elif _facing != Facing.RIGHT and has_animation(walk_name):
		_sprite.play(walk_name)
		_sprite.stop()
	else:
		_play_first(["idle"])
	_apply_flip()


func play(animation: StringName) -> void:
	_sprite.play(animation)
	_apply_flip()


func has_animation(animation: StringName) -> bool:
	return _sprite != null and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(animation)


func animation_length(animation: StringName) -> float:
	var frames: SpriteFrames = _sprite.sprite_frames
	var speed: float = frames.get_animation_speed(animation) * absf(_sprite.speed_scale)
	if speed <= 0.0:
		return 0.0
	var total: float = 0.0
	for index in range(frames.get_frame_count(animation)):
		total += frames.get_frame_duration(animation, index)
	return total / speed


func freeze_on_last_frame(animation: StringName) -> void:
	_sprite.play(animation)
	_sprite.pause()
	_sprite.set_frame_and_progress(maxi(_sprite.sprite_frames.get_frame_count(animation) - 1, 0), 1.0)


func restore_flip() -> void:
	if is_valid() and _sprite != null:
		_sprite.flip_h = _original_flip


func _play_first(names: Array) -> void:
	for candidate in names:
		if has_animation(candidate):
			_sprite.play(candidate)
			return


func _apply_flip() -> void:
	if _sprite != null and not _is_directional():
		_sprite.flip_h = _facing != _drawn_facing


func _is_directional() -> bool:
	return has_animation("walk_left") and has_animation("walk_right")
