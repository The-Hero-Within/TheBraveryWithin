extends CanvasLayer
class_name MiniGame

signal completed(result: Dictionary)  # { "success": bool, "quality": float }

const BAR_WIDTH: float = 200.0
const BAR_HEIGHT: float = 20.0
const CURSOR_WIDTH: float = 6.0
const SWEET_SPOT_MIN_WIDTH: float = 40.0
const SWEET_SPOT_MAX_WIDTH: float = 70.0
const CURSOR_SPEED: float = 160.0

var _panel: PanelContainer
var _bar_bg: ColorRect
var _sweet_spot: ColorRect
var _cursor: ColorRect
var _prompt_label: Label
var _result_label: Label

var _running: bool = false
var _cursor_pos: float = 0.0
var _cursor_dir: float = 1.0
var _sweet_start: float = 0.0
var _sweet_width: float = 0.0
var _elapsed: float = 0.0


func _ready() -> void:
	layer = 200
	visible = false
	_build_ui()


func _build_ui() -> void:
	_panel = PanelContainer.new()
	add_child(_panel)

	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -(BAR_WIDTH * 0.5 + 16)
	_panel.offset_right = BAR_WIDTH * 0.5 + 16
	_panel.offset_top = -60
	_panel.offset_bottom = 60

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_panel.add_child(vbox)

	_prompt_label = Label.new()
	_prompt_label.text = "Press [Space]!"
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_prompt_label)

	var bar_container := Control.new()
	bar_container.custom_minimum_size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	vbox.add_child(bar_container)

	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(0.2, 0.2, 0.2)
	_bar_bg.size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	bar_container.add_child(_bar_bg)

	_sweet_spot = ColorRect.new()
	_sweet_spot.color = Color(0.2, 0.8, 0.2)
	_sweet_spot.position = Vector2(0, 0)
	_sweet_spot.size = Vector2(60, BAR_HEIGHT)
	bar_container.add_child(_sweet_spot)

	_cursor = ColorRect.new()
	_cursor.color = Color(1.0, 0.9, 0.1)
	_cursor.size = Vector2(CURSOR_WIDTH, BAR_HEIGHT)
	bar_container.add_child(_cursor)

	_result_label = Label.new()
	_result_label.text = ""
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_result_label)


func run(minigame_type: String) -> void:
	match minigame_type:
		"timing_bar":
			_run_timing_bar()
		_:
			_run_timing_bar()


func _run_timing_bar() -> void:
	_sweet_width = randf_range(SWEET_SPOT_MIN_WIDTH, SWEET_SPOT_MAX_WIDTH)
	_sweet_start = randf_range(0.0, BAR_WIDTH - _sweet_width)
	_sweet_spot.position.x = _sweet_start
	_sweet_spot.size.x = _sweet_width

	_cursor_pos = 0.0
	_cursor_dir = 1.0
	_cursor.position.x = 0.0
	_elapsed = 0.0

	_prompt_label.text = "Press [Space] at the right time!"
	_result_label.text = ""
	_running = true
	visible = true


func complete_perfect() -> void:
	if not _running:
		return
	_cursor_pos = _sweet_start + _sweet_width * 0.5 - CURSOR_WIDTH * 0.5
	_resolve(false)


func _process(delta: float) -> void:
	if not _running:
		return

	_elapsed += delta
	if _elapsed >= BattleMinigameTiming.COMPLETE_SECONDS:
		_resolve(true)
		return

	_cursor_pos += CURSOR_SPEED * _cursor_dir * delta

	if _cursor_pos >= BAR_WIDTH - CURSOR_WIDTH:
		_cursor_pos = BAR_WIDTH - CURSOR_WIDTH
		_cursor_dir = -1.0
	elif _cursor_pos <= 0.0:
		_cursor_pos = 0.0
		_cursor_dir = 1.0

	_cursor.position.x = _cursor_pos


func _input(event: InputEvent) -> void:
	if not _running:
		return
	if not event.is_action_pressed("ui_accept"):
		return
	get_viewport().set_input_as_handled()
	_resolve(false)


func _resolve(timed_out: bool) -> void:
	_running = false

	var cursor_center: float = _cursor_pos + CURSOR_WIDTH * 0.5
	var quality: float = 0.0

	if not timed_out and cursor_center >= _sweet_start and cursor_center <= _sweet_start + _sweet_width:
		var center_of_sweet: float = _sweet_start + _sweet_width * 0.5
		var half: float = _sweet_width * 0.5
		quality = 1.0 - absf(cursor_center - center_of_sweet) / half
		quality = clampf(quality, 0.1, 1.0)

	var success: bool = quality > 0.0
	var grade: String = "bad"
	if quality >= 0.99:
		grade = "perfect"
	elif success:
		grade = "other"

	if timed_out:
		_result_label.text = "Miss!"
		_cursor.color = Color(1.0, 0.2, 0.2)
	elif grade == "perfect":
		_result_label.text = "Perfect!"
		_cursor.color = Color(0.2, 1.0, 0.2)
	elif success:
		_result_label.text = "Nice!" if quality >= 0.6 else "OK"
		_cursor.color = Color(0.2, 1.0, 0.2)
	else:
		_result_label.text = "Miss!"
		_cursor.color = Color(1.0, 0.2, 0.2)

	completed.emit({
		"success": success,
		"quality": quality,
		"grade": grade,
		"timed_out": timed_out,
	})
	await get_tree().create_timer(0.4, false).timeout
	visible = false
	_cursor.color = Color(1.0, 0.9, 0.1)
