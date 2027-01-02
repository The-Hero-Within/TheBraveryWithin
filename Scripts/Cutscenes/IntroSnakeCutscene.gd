extends Node
class_name IntroSnakeCutscene

## Fade in → walk-in → combat at **one** camera zoom (no fight-start zoom punch).

@onready var game: Node2D = $".."
@onready var sheriff: Node2D = $"../Sheriff"
@onready var sheriff_sprite: AnimatedSprite2D = $"../Sheriff/SheriffSprite"
@onready var deputy: Node2D = get_node_or_null("../Deputy")
@onready var deputy_sprite: AnimatedSprite2D = get_node_or_null("../Deputy/DeputySprite")
@onready var snake: Node2D = $"../Snake"
@onready var snake_sprite: AnimatedSprite2D = $"../Snake/SnakeSprite"
@onready var camera: Camera2D = $"../Camera2D"

@export var sheriff_speed: float = 55.0
@export var stop_distance_from_snake: float = 80.0
@export var deputy_follow_distance: float = 34.0
@export var fade_in_seconds: float = 0.45
@export var intro_camera_zoom: Vector2 = UILayoutConstants.INTRO_CAMERA_ZOOM
@export var intro_camera_offset: Vector2 = UILayoutConstants.BATTLE_CAMERA_OFFSET
## When true, keep actor and camera transforms from `game.tscn` (fade only, no walk).
@export var respect_scene_layout: bool = true
## Turn off in a battle scene that something else starts, such as a CutscenePlayer.
@export var auto_start: bool = true

var walking_to_snake: bool = false
var cutscene_started: bool = false
var cutscene_finished: bool = false
var active_tween: Tween = null
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect


func _ready() -> void:
	_hide_legacy_dialogue()
	camera.enabled = true
	camera.zoom = intro_camera_zoom
	if not respect_scene_layout:
		camera.global_position = sheriff.global_position + intro_camera_offset

	play_animation_if_available(sheriff_sprite, "SheriffIdle")
	play_animation_if_available(deputy_sprite, "DeputyStanding")
	play_animation_if_available(snake_sprite, "SnakeIdle")
	connect_battle_signals()

	if auto_start:
		_begin_intro_sequence()


func _hide_legacy_dialogue() -> void:
	var box: CanvasLayer = get_node_or_null("../DialogueBox") as CanvasLayer
	if box != null:
		box.visible = false
		box.process_mode = Node.PROCESS_MODE_DISABLED


func _begin_intro_sequence() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 250
	game.add_child.call_deferred(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.anchor_right = 1.0
	_fade_rect.anchor_bottom = 1.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.color = Color(0, 0, 0, 1)
	call_deferred("_start_fade_tween")


func _start_fade_tween() -> void:
	if _fade_layer == null:
		start_intro()
		return
	_fade_layer.add_child(_fade_rect)
	kill_active_tween()
	active_tween = create_tween()
	active_tween.tween_property(_fade_rect, "color:a", 0.0, fade_in_seconds)
	active_tween.tween_callback(_on_fade_complete)


func _on_fade_complete() -> void:
	if _fade_layer != null:
		_fade_layer.queue_free()
		_fade_layer = null
		_fade_rect = null
	start_intro()


func _process(delta: float) -> void:
	if cutscene_finished:
		return
	if walking_to_snake:
		move_sheriff(delta)
		follow_sheriff()


func start_intro() -> void:
	if cutscene_started:
		return
	if game is BattleController and (game as BattleController).battle_active:
		cutscene_started = true
		cutscene_finished = true
		return
	cutscene_started = true
	CutsceneManager.register_cutscene(self)
	camera.zoom = intro_camera_zoom
	if respect_scene_layout:
		play_animation_if_available(sheriff_sprite, "SheriffIdle")
		play_animation_if_available(deputy_sprite, "DeputyStanding")
		play_animation_if_available(snake_sprite, "SnakeIdle")
		_finish_intro_and_start_battle()
		return
	start_walking()


func start_walking() -> void:
	if cutscene_finished:
		return
	walking_to_snake = true
	play_animation_if_available(sheriff_sprite, "SheriffWalk")
	play_animation_if_available(deputy_sprite, "SheriffWalk")


func move_sheriff(delta: float) -> void:
	var target_x: float = get_sheriff_stop_x()
	sheriff.global_position.x += sheriff_speed * delta
	if sheriff.global_position.x >= target_x:
		sheriff.global_position.x = target_x
		stop_sheriff()
	if deputy != null:
		deputy.global_position.x = sheriff.global_position.x - deputy_follow_distance


func follow_sheriff() -> void:
	camera.zoom = intro_camera_zoom
	camera.global_position = sheriff.global_position + intro_camera_offset


func stop_sheriff() -> void:
	if cutscene_finished:
		return
	walking_to_snake = false
	play_animation_if_available(sheriff_sprite, "SheriffIdle")
	play_animation_if_available(deputy_sprite, "DeputyStanding")
	play_animation_if_available(snake_sprite, "SnakeIdle")
	camera.zoom = intro_camera_zoom
	camera.global_position = sheriff.global_position + intro_camera_offset
	_finish_intro_and_start_battle()


func advance_cutscene() -> void:
	skip_cutscene()


func skip_cutscene() -> void:
	if cutscene_finished:
		return
	_snap_to_stop_pose()
	_finish_intro_and_start_battle()


func _snap_to_stop_pose() -> void:
	kill_active_tween()
	walking_to_snake = false
	sheriff.global_position.x = get_sheriff_stop_x()
	if deputy != null:
		deputy.global_position.x = sheriff.global_position.x - deputy_follow_distance
	camera.zoom = intro_camera_zoom
	camera.global_position = sheriff.global_position + intro_camera_offset
	play_animation_if_available(sheriff_sprite, "SheriffIdle")
	play_animation_if_available(deputy_sprite, "DeputyStanding")
	play_animation_if_available(snake_sprite, "SnakeIdle")


func _finish_intro_and_start_battle() -> void:
	if cutscene_finished:
		return
	cutscene_finished = true
	walking_to_snake = false
	kill_active_tween()
	CutsceneManager.unregister_cutscene(self)

	if game.has_method("start_battle"):
		game.start_battle()
	else:
		push_warning("Game root does not have a start_battle() function yet.")


func connect_battle_signals() -> void:
	if game == null:
		return
	if game.has_signal("waiting_for_next_wave") and not game.waiting_for_next_wave.is_connected(on_waiting_for_next_wave):
		game.waiting_for_next_wave.connect(on_waiting_for_next_wave)


func on_waiting_for_next_wave(_next_wave_number: int, _total_waves: int) -> void:
	if _is_endless_arcade_run():
		return
	if game.has_method("reveal_next_wave"):
		game.reveal_next_wave()
	if game.has_method("start_next_wave"):
		game.start_next_wave()


func _is_endless_arcade_run() -> bool:
	if game is BattleController:
		var encounter: Resource = (game as BattleController).encounter_data
		return encounter != null and encounter.has_method("is_endless") and encounter.call("is_endless")
	return false


func get_sheriff_stop_x() -> float:
	return snake.global_position.x - stop_distance_from_snake


func kill_active_tween() -> void:
	if active_tween != null:
		active_tween.kill()
		active_tween = null


func play_animation_if_available(sprite: AnimatedSprite2D, animation_name: String) -> void:
	if sprite == null or not is_instance_valid(sprite) or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(animation_name):
		return
	sprite.play(animation_name)