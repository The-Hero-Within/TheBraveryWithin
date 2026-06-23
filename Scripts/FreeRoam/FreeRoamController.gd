extends Node2D
class_name FreeRoamController

@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $Camera2D

@export var move_speed: float = 80.0
@export var boundary_left: float = 0.0
@export var boundary_right: float = 640.0
@export var boundary_top: float = 0.0
@export var boundary_bottom: float = 360.0


func _physics_process(_delta: float) -> void:
	var direction := Vector2.ZERO

	if Input.is_action_pressed("ui_left"):  direction.x -= 1
	if Input.is_action_pressed("ui_right"): direction.x += 1
	if Input.is_action_pressed("ui_up"):    direction.y -= 1
	if Input.is_action_pressed("ui_down"):  direction.y += 1

	player.velocity = direction.normalized() * move_speed
	player.move_and_slide()

	player.global_position = Vector2(
		clamp(player.global_position.x, boundary_left, boundary_right),
		clamp(player.global_position.y, boundary_top, boundary_bottom)
	)

	camera.global_position = player.global_position
