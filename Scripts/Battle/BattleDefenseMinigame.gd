extends CanvasLayer
class_name BattleDefenseMinigame

## WASD defense prompt. Space is not part of this flow.
## Triggers only after the defending player's dodge chance succeeds.

signal finished(success: bool)

const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const LABELS: Array[String] = ["A", "D", "W", "S"]
const WINDOW_SECONDS := 1.5
const FAIL_DAMAGE_SCALE := 0.65

var camera_pan: BattleCameraPan

var _prompt_label: Label
var _window_active: bool = false
var _expected_action: StringName = &""
var _succeeded: bool = false


func _ready() -> void:
	layer = 150
	visible = false
	_build_prompt()


func setup(pan: BattleCameraPan) -> void:
	camera_pan = pan


func _build_prompt() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -90
	panel.offset_right = 90
	panel.offset_top = -28
	panel.offset_bottom = 28
	add_child(panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(_prompt_label)


func _input(event: InputEvent) -> void:
	if not _window_active or not (event is InputEventKey) or not (event as InputEventKey).pressed:
		return
	if event.is_action_pressed(_expected_action):
		_succeeded = true
		_close_window()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("move_left") or event.is_action_pressed("move_right") or event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
		get_viewport().set_input_as_handled()


func should_trigger(target: BattleActor, logic: BattleLogic, dodge_roll: float = -1.0) -> bool:
	if target == null or logic == null or not target.is_in_group("battle_players"):
		return false
	var roll: float = dodge_roll if dodge_roll >= 0.0 else randf()
	return roll < logic.dodge_trigger_chance(target)


func run() -> bool:
	var pick: int = randi() % ACTIONS.size()
	_expected_action = ACTIONS[pick]
	_succeeded = false
	_window_active = true
	if camera_pan != null:
		camera_pan.set_dodge_blocking(true)
	_prompt_label.text = "Press [" + LABELS[pick] + "] to dodge!"
	visible = true

	var elapsed: float = 0.0
	while elapsed < WINDOW_SECONDS and _window_active:
		await get_tree().process_frame
		elapsed += get_process_delta_time()

	_close_window()
	finished.emit(_succeeded)
	return _succeeded


func _close_window() -> void:
	_window_active = false
	visible = false
	if camera_pan != null:
		camera_pan.set_dodge_blocking(false)
