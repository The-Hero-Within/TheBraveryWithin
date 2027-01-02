extends CanvasLayer
class_name BattleTutorialHint

## One tutorial line at the top of the screen, with arrows on whatever it is about.
## Targets are battle actors or UI controls. Controls also get a pulsing outline.

signal _advanced

const BOX_TEXTURE := preload("res://Assets/UI/dialogue_box.png")
## Fits between the turn order and the settings button.
const BOX_WIDTH := 370.0
const BOX_POSITION := Vector2(148, 8)
const PIXEL_SCALE := 2.0
const MARGIN := 12.0
const CONTINUE_TEXT := "Click to continue"
const TEXT_COLOR := Color("#f3e3cf")
const POINT_COLOR := Color("#e8b65a")
const ARROW: Texture2D = preload("res://Assets/UI/Dusty/turn_arrow.png")
const OUTLINE_GROW := 3.0

var _text: String = ""
var _targets: Array = []
var _reading: bool = false
var _box: NinePatchRect
var _label: Label
var _continue: Label
var _marks: Control


func _ready() -> void:
	_box = NinePatchRect.new()
	_box.texture = BOX_TEXTURE
	_box.position = BOX_POSITION
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.scale = Vector2.ONE * PIXEL_SCALE
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_box.set_patch_margin(side, 8)
	add_child(_box)
	_label = _add_label(TEXT_COLOR)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_continue = _add_label(POINT_COLOR)
	_continue.text = CONTINUE_TEXT
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	visible = false


## Stays up until replaced or cleared, and leaves the battle clickable.
func point(text: String, targets: Array) -> void:
	_targets = targets
	if visible and text == _text:
		return
	_text = text
	_label.text = text
	_continue.visible = _reading
	var width: float = BOX_WIDTH - MARGIN * 2.0
	_label.position = Vector2(MARGIN, MARGIN - 2.0)
	_label.size = Vector2(width, 0)
	var text_height: float = _label.get_line_count() * (_label.get_line_height() + _label.label_settings.line_spacing)
	_continue.position = Vector2(BOX_WIDTH - MARGIN - _continue.get_minimum_size().x, _label.position.y + text_height + 2.0)
	_box.size = Vector2(BOX_WIDTH, text_height + MARGIN * 2.0 + (10.0 if _reading else 0.0))
	visible = true


## Shows a line and waits for a click or Enter. Nothing else can be clicked meanwhile.
func read(text: String, targets: Array = []) -> void:
	_reading = true
	point(text, targets)
	await _advanced
	_reading = false
	clear()


func is_reading() -> bool:
	return _reading


func clear() -> void:
	visible = false
	_targets = []


func _input(event: InputEvent) -> void:
	if not _reading or get_tree().paused:
		return
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventMouseButton or event is InputEventKey:
		get_viewport().set_input_as_handled()
	if clicked or event.is_action_pressed("ui_accept"):
		_advanced.emit()


func _process(_delta: float) -> void:
	_marks.queue_redraw()


func _draw_marks() -> void:
	var beat: float = sin(Time.get_ticks_msec() / 160.0)
	for target in _targets:
		if not is_instance_valid(target):
			continue
		if target is BattleActor:
			_draw_arrow(_head(target), Vector2.UP, beat)
			continue
		if target is ArcHudBar:
			_draw_arrow(target.mid_point(), Vector2(1, -1).normalized(), beat)
			continue
		var rect: Rect2 = _control_rect(target).grow(OUTLINE_GROW)
		_marks.draw_rect(rect, Color(POINT_COLOR, 0.75 + 0.25 * beat), false, 2.0)
		# Beside the control, so it doesn't cover the text above, unless there is no room.
		if rect.end.x + 40.0 < _marks.get_viewport_rect().size.x:
			_draw_arrow(Vector2(rect.end.x, rect.get_center().y), Vector2.RIGHT, beat)
		else:
			_draw_arrow(Vector2(rect.get_center().x, rect.position.y), Vector2.UP, beat)


## `side` is the side of the target the arrow sits on. The arrow art points down.
func _draw_arrow(target: Vector2, side: Vector2, beat: float) -> void:
	var tip: Vector2 = target + side * (7.0 + 3.0 * beat)
	_marks.draw_set_transform(tip, (-side).angle() - PI / 2.0, Vector2.ONE * PIXEL_SCALE)
	_marks.draw_texture(ARROW, Vector2(-ARROW.get_width() / 2.0, -ARROW.get_height()))
	_marks.draw_set_transform(Vector2.ZERO)


## The top of what is drawn in the actor's first idle frame.
func _head(actor: BattleActor) -> Vector2:
	var sprite: AnimatedSprite2D = actor.get_sprite()
	var frame: Texture2D = sprite.sprite_frames.get_frame_texture(actor.get_idle_animation_name(), 0)
	var top: float = frame.get_image().get_used_rect().position.y - frame.get_height() / 2.0
	return sprite.get_global_transform_with_canvas() * Vector2(0, top)


## Lines of text are as wide as their box, so they are measured by their words.
## Picture buttons, like Attack and Items on the corner ring, are measured by what they draw.
func _control_rect(control: Control) -> Rect2:
	var local := Rect2(Vector2.ZERO, control.size)
	if control is TextureButton:
		local = Rect2(control.texture_normal.get_image().get_used_rect())
	var rect: Rect2 = control.get_global_transform_with_canvas() * local
	if control is Label and control.get_theme_stylebox("normal") is StyleBoxEmpty:
		rect.size.x = control.get_minimum_size().x
	return rect


func _add_label(color: Color) -> Label:
	var label := Label.new()
	BraveryUITypography.apply_menu_label(label)
	label.label_settings.font_color = color
	_box.add_child(label)
	return label
