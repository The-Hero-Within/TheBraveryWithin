extends Node
class_name IntroSnakeCutscene

# ============================================================
# INTRO SNAKE CUTSCENE
# ============================================================
# This script is the scene-specific cutscene controller for the first snake intro.
# The global CutsceneManager handles input. This script only decides what
# advance_cutscene() and skip_cutscene() mean for this specific cutscene.

@onready var game: Node2D = $".."

@onready var sheriff: Node2D = $"../Sheriff"
@onready var sheriff_sprite: AnimatedSprite2D = $"../Sheriff/SheriffSprite"

@onready var deputy: Node2D = get_node_or_null("../Deputy")
@onready var deputy_sprite: AnimatedSprite2D = get_node_or_null("../Deputy/DeputySprite")

@onready var snake: Node2D = $"../Snake"
@onready var snake_sprite: AnimatedSprite2D = $"../Snake/SnakeSprite"

@onready var camera: Camera2D = $"../Camera2D"

@onready var dialogue_box: CanvasLayer = $"../DialogueBox"
@onready var dialogue_text: Label = $"../DialogueBox/Panel/DialogueText"


# ============================================================
# CUTSCENE SETTINGS
# ============================================================

@export var sheriff_speed: float = 55.0
@export var stop_distance_from_snake: float = 80.0
@export var deputy_follow_distance: float = 34.0

@export var intro_camera_zoom: Vector2 = UILayoutConstants.INTRO_CAMERA_ZOOM
@export var dialogue_camera_zoom: Vector2 = UILayoutConstants.DIALOGUE_CAMERA_ZOOM
@export var intro_camera_offset: Vector2 = Vector2(0, -30)
@export var dialogue_camera_offset: Vector2 = Vector2(40, -35)


# ============================================================
# CUTSCENE STATE
# ============================================================

var walking_to_snake: bool = false
var dialogue_active: bool = false
var dialogue_index: int = 0
var cutscene_started: bool = false
var cutscene_finished: bool = false
var active_tween: Tween = null
var pending_start_next_wave_after_dialogue: bool = false

var dialogue_lines: Array[String] = [
	"Sheriff: Not again. These damned snakes...",
	"Sheriff: Always cloggin' up the walkin' path...",
	"Sheriff: Scarin' the horses n' such.",
	"Snake: Hssss...",
	"Sheriff: If this keeps up...",
	"Sheriff: I'll get a new pair o' snakeskin boots in no time.",
	"Snake: Hssss...",
	"Sheriff: Damn I hate snakes.",
	"Deputy: Easy now, Sheriff. We got this one together."
]


# ============================================================
# READY / PROCESS
# ============================================================

func _ready() -> void:
	dialogue_box.visible = false

	camera.enabled = true
	camera.zoom = intro_camera_zoom
	camera.global_position = sheriff.global_position + intro_camera_offset

	play_animation_if_available(sheriff_sprite, "SheriffIdle")
	play_animation_if_available(deputy_sprite, "SheriffIdle")
	play_animation_if_available(snake_sprite, "SnakeIdle")
	connect_battle_signals()

	start_intro()


func _process(delta: float) -> void:
	if cutscene_finished:
		return

	if walking_to_snake:
		move_sheriff(delta)
		follow_sheriff()


# ============================================================
# CUTSCENE START
# ============================================================

func start_intro() -> void:
	if cutscene_started:
		return

	cutscene_started = true
	CutsceneManager.register_cutscene(self)

	kill_active_tween()

	active_tween = create_tween()
	active_tween.tween_property(camera, "zoom", intro_camera_zoom, 0.6)
	active_tween.tween_interval(0.4)
	active_tween.tween_callback(start_walking)


func start_walking() -> void:
	if cutscene_finished:
		return

	if dialogue_active:
		return

	walking_to_snake = true
	play_animation_if_available(sheriff_sprite, "SheriffWalk")
	play_animation_if_available(deputy_sprite, "SheriffWalk")


func move_sheriff(delta: float) -> void:
	var target_x: float = get_sheriff_dialogue_x_position()

	sheriff.global_position.x += sheriff_speed * delta

	if sheriff.global_position.x >= target_x:
		sheriff.global_position.x = target_x
		stop_sheriff()

	if deputy != null:
		deputy.global_position.x = sheriff.global_position.x - deputy_follow_distance


func follow_sheriff() -> void:
	camera.global_position = sheriff.global_position + intro_camera_offset


func stop_sheriff() -> void:
	if cutscene_finished:
		return

	walking_to_snake = false
	play_animation_if_available(sheriff_sprite, "SheriffIdle")
	play_animation_if_available(deputy_sprite, "SheriffIdle")

	kill_active_tween()

	active_tween = create_tween()
	active_tween.tween_property(camera, "global_position", get_dialogue_camera_position(), 1.0)
	active_tween.parallel().tween_property(camera, "zoom", dialogue_camera_zoom, 1.0)
	active_tween.tween_callback(start_dialogue)


# ============================================================
# DIALOGUE
# ============================================================

func start_dialogue() -> void:
	if cutscene_finished:
		return

	kill_active_tween()

	walking_to_snake = false
	dialogue_active = true
	dialogue_index = 0

	play_animation_if_available(sheriff_sprite, "SheriffIdle")
	play_animation_if_available(snake_sprite, "SnakeIdle")

	dialogue_box.visible = true

	if dialogue_lines.is_empty():
		end_dialogue()
		return

	dialogue_text.text = dialogue_lines[dialogue_index]


func advance_cutscene() -> void:
	if cutscene_finished:
		return

	# The global CutsceneManager calls this for Enter tap and left click.
	# For this cutscene, advancing only moves dialogue forward.
	if dialogue_active:
		next_dialogue()


func next_dialogue() -> void:
	if cutscene_finished:
		return

	if not dialogue_active:
		return

	dialogue_index += 1

	if dialogue_index >= dialogue_lines.size():
		if pending_start_next_wave_after_dialogue:
			end_wave_break_dialogue()
		else:
			end_dialogue()
		return

	dialogue_text.text = dialogue_lines[dialogue_index]


# ============================================================
# SKIP BEHAVIOR
# ============================================================

func skip_cutscene() -> void:
	if cutscene_finished:
		return

	# Important design choice:
	# For this intro, holding Enter skips the walking/camera portion only.
	# It should NOT skip the conversation and jump straight into battle.
	if not dialogue_active:
		skip_intro_to_dialogue()


func skip_intro_to_dialogue() -> void:
	if cutscene_finished:
		return

	print("Intro snake movement skipped. Starting dialogue.")

	kill_active_tween()

	walking_to_snake = false
	sheriff.global_position.x = get_sheriff_dialogue_x_position()
	if deputy != null:
		deputy.global_position.x = sheriff.global_position.x - deputy_follow_distance
	camera.global_position = get_dialogue_camera_position()
	camera.zoom = dialogue_camera_zoom

	play_animation_if_available(sheriff_sprite, "SheriffIdle")
	play_animation_if_available(deputy_sprite, "SheriffIdle")
	play_animation_if_available(snake_sprite, "SnakeIdle")

	start_dialogue()



# ============================================================
# BATTLE WAVE STORY BEATS
# ============================================================

func connect_battle_signals() -> void:
	if game == null:
		return

	if game.has_signal("waiting_for_next_wave") and not game.waiting_for_next_wave.is_connected(on_waiting_for_next_wave):
		game.waiting_for_next_wave.connect(on_waiting_for_next_wave)


func _is_endless_arcade_run() -> bool:
	if game is BattleController:
		var encounter: Resource = (game as BattleController).encounter_data
		return encounter != null and encounter.has_method("is_endless") and encounter.call("is_endless")
	return false


func on_waiting_for_next_wave(next_wave_number: int, total_waves: int) -> void:
	print("IntroSnakeCutscene heard waiting_for_next_wave: ", next_wave_number, "/", total_waves)

	if _is_endless_arcade_run():
		return

	if game.has_method("reveal_next_wave"):
		game.reveal_next_wave()
	else:
		push_warning("Game root does not have reveal_next_wave(). Falling back to dialogue before start_next_wave().")

	start_wave_break_dialogue()


func start_wave_break_dialogue() -> void:
	cutscene_finished = false
	pending_start_next_wave_after_dialogue = true
	dialogue_active = true
	dialogue_index = 0
	walking_to_snake = false

	dialogue_lines = [
		"Sheriff: More snakes? Workin as a team? What kinda madness is this?"
	]

	if dialogue_box != null:
		dialogue_box.visible = true

	if dialogue_text != null:
		dialogue_text.text = dialogue_lines[dialogue_index]

	CutsceneManager.register_cutscene(self)


func end_wave_break_dialogue() -> void:
	dialogue_active = false
	pending_start_next_wave_after_dialogue = false

	if dialogue_box != null:
		dialogue_box.visible = false

	CutsceneManager.unregister_cutscene(self)

	if game.has_method("start_next_wave"):
		game.start_next_wave()
	else:
		push_warning("Game root does not have start_next_wave().")

# ============================================================
# CUTSCENE END
# ============================================================

func end_dialogue() -> void:
	if cutscene_finished:
		return

	cutscene_finished = true
	dialogue_active = false
	pending_start_next_wave_after_dialogue = false
	walking_to_snake = false
	dialogue_box.visible = false

	kill_active_tween()
	CutsceneManager.unregister_cutscene(self)

	print("Intro snake dialogue finished. Starting battle.")

	if game.has_method("start_battle"):
		game.start_battle()
	else:
		push_warning("Game root does not have a start_battle() function yet.")


# ============================================================
# POSITION HELPERS
# ============================================================

func get_sheriff_dialogue_x_position() -> float:
	return snake.global_position.x - stop_distance_from_snake


func get_dialogue_camera_position() -> Vector2:
	return sheriff.global_position + dialogue_camera_offset


# ============================================================
# UTILITY HELPERS
# ============================================================

func kill_active_tween() -> void:
	if active_tween != null:
		active_tween.kill()
		active_tween = null


func play_animation_if_available(sprite: AnimatedSprite2D, animation_name: String) -> void:
	if sprite == null:
		return

	if sprite.sprite_frames == null:
		return

	if not sprite.sprite_frames.has_animation(animation_name):
		return

	sprite.play(animation_name)
