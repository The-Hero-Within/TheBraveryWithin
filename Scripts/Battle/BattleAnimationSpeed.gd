extends Node
class_name BattleAnimationSpeed

## Slows every on-screen battle sprite, then restores the saved speeds.

var _saved_sprite_speeds: Dictionary = {}
var _saved_player_speeds: Dictionary = {}
var _slowed: bool = false


func is_slowed() -> bool:
	return _slowed


func slow_on_screen(root: Node) -> void:
	restore()
	if root == null:
		return
	_slow_node(root)
	_slowed = true


func restore() -> void:
	for sprite in _saved_sprite_speeds.keys():
		if is_instance_valid(sprite):
			(sprite as AnimatedSprite2D).speed_scale = float(_saved_sprite_speeds[sprite])
	for player in _saved_player_speeds.keys():
		if is_instance_valid(player):
			(player as AnimationPlayer).speed_scale = float(_saved_player_speeds[player])
	_saved_sprite_speeds.clear()
	_saved_player_speeds.clear()
	_slowed = false


func _slow_node(node: Node) -> void:
	if node is AnimatedSprite2D:
		var sprite := node as AnimatedSprite2D
		_saved_sprite_speeds[sprite] = sprite.speed_scale
		sprite.speed_scale = BattleMinigameTiming.ANIMATION_SPEED
	elif node is AnimationPlayer:
		var player := node as AnimationPlayer
		_saved_player_speeds[player] = player.speed_scale
		player.speed_scale = BattleMinigameTiming.ANIMATION_SPEED
	for child in node.get_children():
		_slow_node(child)
