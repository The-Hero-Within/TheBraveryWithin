extends Control
class_name BattleMoveList

## Clickable numbered move names shown inside the battle description box.
## Moves on cooldown stay visible, show the remaining turns, and cannot be chosen.

signal move_clicked(move: BattleMoveData)

const LINE_HEIGHT: float = 16.0
const LINE_SEPARATION: int = 2
## Old cooldown look: default cream fill with this grey modulate on the whole line.
const READY_MODULATE := Color(0.62, 0.62, 0.62, 1.0)

var _listed_moves: Array[BattleMoveData] = []
var _attacker: BattleActor
var _lines: VBoxContainer


func setup() -> void:
	name = "MoveList"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_ensure_lines()
	visible = false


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
	visible = not _listed_moves.is_empty()


func hide_moves() -> void:
	_clear_lines()
	_listed_moves.clear()
	_attacker = null
	visible = false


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
	_lines = VBoxContainer.new()
	_lines.name = "MoveLines"
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines.add_theme_constant_override("separation", LINE_SEPARATION)
	add_child(_lines)


func _make_line(number: int, move: BattleMoveData) -> Label:
	var label := Label.new()
	label.name = "MoveLine%d" % number
	var remaining: int = 0
	if _attacker != null:
		remaining = _attacker.move_cooldown_remaining(move)
	if remaining > 0:
		label.text = "%d. %s  CD %d" % [number, move.display_name, remaining]
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.mouse_default_cursor_shape = Control.CURSOR_ARROW
	else:
		label.text = "%d. %s" % [number, move.display_name]
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		label.gui_input.connect(_on_line_gui_input.bind(move))
	label.custom_minimum_size = Vector2(0.0, LINE_HEIGHT)
	BraveryUITypography.apply_description_label(label)
	if label.label_settings != null:
		label.label_settings.font_color = BraveryUITypography.COOLDOWN_FILL
	if remaining > 0:
		label.modulate = Color.WHITE
	else:
		label.modulate = READY_MODULATE
	return label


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
