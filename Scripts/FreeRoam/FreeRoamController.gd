extends Node2D
class_name FreeRoamController

@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $Camera2D
@onready var sprite: AnimatedSprite2D = $Player/Sprite

@export var move_speed: float = 140.0
## Only walking right does anything, for stretches that lead the player one way.
@export var right_only: bool = false

var _controls_locked: bool = false


## While locked, the player, camera and player animation belong to whoever locked them.
func set_controls_locked(locked: bool) -> void:
	_controls_locked = locked
	if locked:
		player.velocity = Vector2.ZERO
		sprite.play("idle")


func _physics_process(_delta: float) -> void:
	if _controls_locked:
		return
	var direction := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if right_only:
		direction = Vector2(maxf(direction.x, 0.0), 0.0)

	player.velocity = direction.normalized() * move_speed
	player.move_and_slide()
	player.position = player.position.round()
	camera.global_position = player.global_position

	sprite.flip_h = false
	if direction == Vector2.ZERO:
		sprite.play("idle")
	else:
		sprite.play(_walk_animation(direction))


func _walk_animation(direction: Vector2) -> String:
	if absf(direction.x) > absf(direction.y):
		if direction.x < 0.0:
			return "walk_left"
		return "walk_right"
	if direction.y < 0.0:
		return "walk_back"
	return "walk_front"
