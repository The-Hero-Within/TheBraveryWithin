extends CanvasLayer
class_name BattleDefenseMinigame

## WASD defense prompt. Space is not part of this flow.
## Triggers only after the defending player's dodge chance succeeds.
## Shows only the required key above the dodging character.
## Battle animations slow to 0.2 before the prompt, then restore when it ends.

signal finished(success: bool)
## The taught prompt is up and waiting for its key (see teach_next).
signal waiting_for_key(target: BattleActor)

const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const LABELS: Array[String] = ["A", "D", "W", "S"]
const WINDOW_SECONDS := 1.0
const FAIL_DAMAGE_SCALE := 0.65
const PULSE_YELLOW := Color(1.0, 0.92, 0.18)
const PULSE_ORANGE := Color(1.0, 0.52, 0.08)
const PULSE_HZ := 2.4

## Off for fights that come before dodging is taught.
var enabled: bool = true
## For the tutorial: the next attack on a teammate always prompts, and the prompt waits for its key.
var teach_next: bool = false

var camera_pan: BattleCameraPan
var animation_speed: BattleAnimationSpeed
var battle_root: Node

var _prompt_label: Label
var _prompt_host: Node
var _window_active: bool = false
var _expected_action: StringName = &""
var _succeeded: bool = false
var _timed_out: bool = false
var _wrong_key: bool = false
var _pulse_elapsed: float = 0.0


func _ready() -> void:
	layer = 150
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	if not _window_active or _prompt_label == null or not is_instance_valid(_prompt_label):
		return
	_pulse_elapsed += delta
	var wave: float = 0.5 + 0.5 * sin(_pulse_elapsed * TAU * PULSE_HZ)
	_prompt_label.modulate = PULSE_YELLOW.lerp(PULSE_ORANGE, wave)


func setup(pan: BattleCameraPan, speed: BattleAnimationSpeed = null, root: Node = null) -> void:
	camera_pan = pan
	animation_speed = speed
	battle_root = root


func prompt_text() -> String:
	if _prompt_label == null:
		return ""
	return _prompt_label.text


func prompt_label() -> Label:
	return _prompt_label


func _input(event: InputEvent) -> void:
	if not _window_active or not (event is InputEventKey) or not (event as InputEventKey).pressed:
		return
	if event.is_echo():
		return
	if event.is_action_pressed(_expected_action):
		_succeeded = true
		_close_window()
		get_viewport().set_input_as_handled()
		return
	if _is_dodge_key(event) and not teach_next:
		_wrong_key = true
		_succeeded = false
		_close_window()
		get_viewport().set_input_as_handled()


func should_trigger(target: BattleActor, logic: BattleLogic, dodge_roll: float = -1.0) -> bool:
	if not enabled or target == null or logic == null or not target.is_in_group("battle_players"):
		return false
	if teach_next:
		return true
	var roll: float = dodge_roll if dodge_roll >= 0.0 else randf()
	return roll < logic.dodge_trigger_chance(target)


func begin_dodge_sequence() -> void:
	if camera_pan != null:
		camera_pan.set_dodge_blocking(true)


func cancel_dodge_sequence() -> void:
	if camera_pan != null:
		camera_pan.set_dodge_blocking(false)


func timed_out() -> bool:
	return _timed_out


func missed_key() -> bool:
	return _wrong_key


func run(target: BattleActor = null) -> bool:
	var pick: int = randi() % ACTIONS.size()
	_expected_action = ACTIONS[pick]
	_succeeded = false
	_timed_out = false
	_wrong_key = false
	if animation_speed != null:
		animation_speed.slow_on_screen(battle_root)
	_window_active = true
	visible = true
	_pulse_elapsed = 0.0
	set_process(true)
	if camera_pan != null:
		camera_pan.set_dodge_blocking(true)
	_show_key_above(target, LABELS[pick])
	if teach_next:
		waiting_for_key.emit(target)

	var elapsed: float = 0.0
	while (elapsed < WINDOW_SECONDS or teach_next) and _window_active:
		await get_tree().process_frame
		if not get_tree().paused:
			elapsed += get_process_delta_time()

	if _window_active:
		_timed_out = true
	teach_next = false
	_close_window()
	if animation_speed != null:
		animation_speed.restore()
	finished.emit(_succeeded)
	return _succeeded


func _show_key_above(target: BattleActor, key_label: String) -> void:
	_clear_prompt()
	_prompt_label = Label.new()
	_prompt_label.name = "DodgeKeyPrompt"
	_prompt_label.text = key_label
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	BraveryUITypography.apply_name_label(_prompt_label, BraveryUITypography.DESCRIPTION_FONT_SIZE)
	_prompt_label.modulate = PULSE_YELLOW
	_prompt_label.z_index = 2
	if target != null and is_instance_valid(target):
		target.add_child(_prompt_label)
		_prompt_host = target
		_prompt_label.position = Vector2(-8.0, -_head_offset(target))
	else:
		add_child(_prompt_label)
		_prompt_host = self
		_prompt_label.position = Vector2(468.0, 180.0)


func _head_offset(actor: BattleActor) -> float:
	var sprite: AnimatedSprite2D = actor.get_sprite() if actor != null else null
	if sprite == null:
		return 52.0
	var frame_height: float = 64.0
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(sprite.animation):
		var frame: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, 0)
		if frame != null:
			frame_height = float(frame.get_height())
	var drawn: float = frame_height * absf(sprite.scale.y)
	return absf(sprite.position.y) + drawn * 0.5 + 10.0


func _is_dodge_key(event: InputEvent) -> bool:
	for action in ACTIONS:
		if event.is_action_pressed(action):
			return true
	return false


func _close_window() -> void:
	_window_active = false
	visible = false
	set_process(false)
	_clear_prompt()
	if camera_pan != null:
		camera_pan.set_dodge_blocking(false)


func _clear_prompt() -> void:
	if _prompt_label != null and is_instance_valid(_prompt_label):
		_prompt_label.queue_free()
	_prompt_label = null
	_prompt_host = null
