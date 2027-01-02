extends Control
class_name BattleMoveList

## The attack list that slides out beside the corner HUD: one plaque per move, top to bottom.
## Moves on cooldown stay visible, show the remaining turns, and cannot be chosen.
## Each move has an "i" that opens the character's move sheet.

signal move_clicked(move: BattleMoveData)
signal info_pressed
signal close_pressed

const LINE_SIZE := Vector2(118, DustyUi.PLAQUE_HEIGHT)
const LINE_SEPARATION: int = 2
const INFO_SIZE := Vector2(15, DustyUi.PLAQUE_HEIGHT)
const PADDING := Vector2(8, 8)
const HEADER_HEIGHT := 13.0
const SLIDE_DISTANCE := 40.0
const SLIDE_SECONDS := 0.16
## How long the cursor rests on a move before its description appears.
const HOVER_SECONDS := 2.0
const NO_DESCRIPTION := "No description yet."

var _listed_moves: Array[BattleMoveData] = []
var _attacker: BattleActor
var _panel: NinePatchRect
var _lines: VBoxContainer
var _hovered: BattleMoveData
var _hover_time: float = 0.0


func setup() -> void:
	name = "MoveList"
	scale = DustyUi.PIXEL_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_lines()
	visible = false


func _process(delta: float) -> void:
	if _hovered != null:
		_hover_time += delta


func show_moves(moves: Array[BattleMoveData], attacker: BattleActor = null) -> void:
	_ensure_lines()
	_clear_lines()
	_listed_moves.clear()
	_attacker = attacker
	for move in moves:
		if move == null:
			continue
		_listed_moves.append(move)
		_lines.add_child(_make_line(_listed_moves.size(), move))
	var was_open: bool = visible
	visible = not _listed_moves.is_empty()
	_layout()
	if visible and not was_open:
		_slide_in()


func hide_moves() -> void:
	_clear_lines()
	_listed_moves.clear()
	_attacker = null
	_hovered = null
	visible = false


## The description of the move the cursor has rested on, or "" while there is nothing to show.
func hover_text() -> String:
	if not visible or _hovered == null or _hover_time < HOVER_SECONDS:
		return ""
	return describe(_hovered)


static func describe(move: BattleMoveData) -> String:
	return move.description if not move.description.is_empty() else NO_DESCRIPTION


func listed_texts() -> PackedStringArray:
	var texts: PackedStringArray = []
	if _lines == null:
		return texts
	for child in _lines.get_children():
		var label := child as Label
		if label != null:
			texts.append(label.text)
	return texts


func listed_moves() -> Array[BattleMoveData]:
	return _listed_moves.duplicate()


func click_listed(index: int) -> void:
	if index < 0 or index >= _listed_moves.size():
		return
	_try_choose(_listed_moves[index])


func _ensure_lines() -> void:
	if _lines != null:
		return
	_panel = DustyUi.panel(Rect2())
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	var title: Label = DustyUi.label("ATTACKS", DustyUi.GOLD)
	title.position = PADDING
	_panel.add_child(title)
	var close: Button = DustyUi.plaque("x", Vector2(13, 11))
	close.name = "CloseButton"
	close.pressed.connect(func() -> void: close_pressed.emit())
	_panel.add_child(close)
	_lines = VBoxContainer.new()
	_lines.name = "MoveLines"
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_theme_constant_override("separation", LINE_SEPARATION)
	add_child(_lines)


## The panel grows with the number of moves and sits on the bottom of the list's box.
func _layout() -> void:
	var count: int = _listed_moves.size()
	var lines_size := Vector2(LINE_SIZE.x + 2.0 + INFO_SIZE.x, count * LINE_SIZE.y + maxi(count - 1, 0) * LINE_SEPARATION)
	_panel.size = lines_size + PADDING * 2.0 + Vector2(0, HEADER_HEIGHT)
	_panel.position = Vector2(0, size.y - _panel.size.y)
	_lines.position = _panel.position + PADDING + Vector2(0, HEADER_HEIGHT)
	_lines.size = lines_size
	var close: Control = _panel.get_node("CloseButton")
	close.position = Vector2(_panel.size.x - PADDING.x - close.size.x, PADDING.y - 2.0)


func _slide_in() -> void:
	var home: float = position.x
	position.x = home - SLIDE_DISTANCE
	modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "position:x", home, SLIDE_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, SLIDE_SECONDS)


func _make_line(number: int, move: BattleMoveData) -> Label:
	var label := Label.new()
	label.name = "MoveLine%d" % number
	var remaining: int = 0
	if _attacker != null:
		remaining = _attacker.move_cooldown_remaining(move)
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.custom_minimum_size = LINE_SIZE
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	BraveryUITypography.apply_menu_label(label)
	label.mouse_entered.connect(_on_line_hovered.bind(label, move, remaining <= 0))
	label.mouse_exited.connect(_on_line_unhovered.bind(label, move, remaining <= 0))
	if remaining > 0:
		label.text = "%d. %s  CD %d" % [number, move.display_name, remaining]
		label.add_theme_stylebox_override("normal", DustyUi.box("plaque_disabled", 8, Vector2(7, 0)))
		label.modulate = BraveryUITypography.COOLDOWN_MODULATE
	else:
		label.text = "%d. %s" % [number, move.display_name]
		label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		label.add_theme_stylebox_override("normal", DustyUi.box("plaque", 8, Vector2(7, 0)))
		label.gui_input.connect(_on_line_gui_input.bind(move))
	var info: Button = DustyUi.plaque("i", INFO_SIZE)
	info.name = "InfoButton"
	info.position = Vector2(LINE_SIZE.x + 2.0, 0)
	info.pressed.connect(func() -> void: info_pressed.emit())
	label.add_child(info)
	return label


func _on_line_hovered(label: Label, move: BattleMoveData, ready: bool) -> void:
	_hovered = move
	_hover_time = 0.0
	if ready:
		label.add_theme_stylebox_override("normal", DustyUi.box("plaque_hover", 8, Vector2(7, 0)))


func _on_line_unhovered(label: Label, move: BattleMoveData, ready: bool) -> void:
	if _hovered == move:
		_hovered = null
	if ready:
		label.add_theme_stylebox_override("normal", DustyUi.box("plaque", 8, Vector2(7, 0)))


func _on_line_gui_input(event: InputEvent, move: BattleMoveData) -> void:
	if not (event is InputEventMouseButton):
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return
	_try_choose(move)
	accept_event()


func _try_choose(move: BattleMoveData) -> void:
	if move == null:
		return
	if _attacker != null and _attacker.is_move_on_cooldown(move):
		return
	move_clicked.emit(move)


func _clear_lines() -> void:
	if _lines == null:
		return
	for child in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
