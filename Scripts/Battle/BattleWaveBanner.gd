extends CanvasLayer
class_name BattleWaveBanner

## Wave banner: slides in from the right, slows through center, exits left.

const VIEWPORT_WIDTH := 960.0
const BANNER_SIZE := Vector2(280, 48)
const DURATION_SECONDS := 5.2
const MIN_SPEED := 180.0
const EXTRA_SPEED := 520.0

var _label: Label
var _panel: ColorRect
var _playing: bool = false
var _elapsed: float = 0.0
var _x: float = VIEWPORT_WIDTH
var _finished: bool = false


func _ready() -> void:
	layer = 160
	_panel = ColorRect.new()
	_panel.name = "BannerPanel"
	_panel.color = Color("#6e5442")
	_panel.size = BANNER_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_label = Label.new()
	_label.name = "BannerLabel"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.size = BANNER_SIZE
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	BraveryUITypography.apply_name_label(_label, BraveryUITypography.DESCRIPTION_FONT_SIZE)
	_panel.add_child(_label)
	visible = false
	set_process(false)


func play(wave_number: int) -> void:
	await play_text("Wave " + str(wave_number))


func play_text(text: String) -> void:
	_label.text = text
	_x = VIEWPORT_WIDTH
	_elapsed = 0.0
	_playing = true
	_finished = false
	visible = true
	_apply_position()
	set_process(true)
	while not _finished:
		await get_tree().process_frame


func is_playing() -> bool:
	return _playing


func banner_text() -> String:
	if _label == null:
		return ""
	return _label.text


func banner_x() -> float:
	return _x


func banner_center_x() -> float:
	return _x + BANNER_SIZE.x * 0.5


func _process(delta: float) -> void:
	if not _playing:
		return
	_elapsed += delta
	var t: float = clampf(_elapsed / DURATION_SECONDS, 0.0, 1.0)
	_x -= _speed_at(t) * delta
	_apply_position()
	if t >= 1.0 or _x + BANNER_SIZE.x < 0.0:
		_playing = false
		_finished = true
		visible = false
		set_process(false)


func _speed_at(t: float) -> float:
	## Fast at the edges, slower through the center, never fully stopped.
	var from_center: float = absf(t - 0.5) * 2.0
	return MIN_SPEED + EXTRA_SPEED * from_center


func _apply_position() -> void:
	var y: float = 246.0
	if _panel != null:
		_panel.position = Vector2(_x, y)
