extends Control
class_name BattleMoveSheet

## A character's moves with their descriptions. The game is paused while it is open.

const PANEL_WIDTH := 260.0
const PADDING := Vector2(12, 10)

var _panel: NinePatchRect


func _ready() -> void:
	name = "MoveSheet"
	process_mode = Node.PROCESS_MODE_ALWAYS
	scale = DustyUi.PIXEL_SCALE
	size = DustyUi.ART_SIZE
	z_index = 80
	var dim := ColorRect.new()
	dim.color = DustyUi.DIM
	dim.size = size
	add_child(dim)
	visible = false


func open(actor: BattleActor) -> void:
	if actor == null or actor.unit_data == null:
		return
	if _panel != null:
		_panel.queue_free()
	_panel = DustyUi.panel(Rect2())
	add_child(_panel)
	var y: float = PADDING.y
	y = _add_text("%s'S MOVES" % actor.get_display_name().to_upper(), DustyUi.GOLD, y) + 4.0
	for move in actor.unit_data.moves:
		if move == null:
			continue
		var title: String = move.display_name
		if move.cooldown > 0:
			title += "   Cooldown %d" % move.cooldown
		y = _add_text(title, DustyUi.GOLD, y)
		y = _add_text(BattleMoveList.describe(move), BraveryUITypography.FILL, y) + 5.0
	var close: Button = DustyUi.plaque("Close")
	close.name = "CloseButton"
	close.position = Vector2((PANEL_WIDTH - close.size.x) / 2.0, y + 1.0)
	close.pressed.connect(close_sheet)
	_panel.add_child(close)
	_panel.size = Vector2(PANEL_WIDTH, close.position.y + close.size.y + PADDING.y)
	_panel.position = ((size - _panel.size) / 2.0).round()
	visible = true
	get_tree().paused = true


func close_sheet() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_sheet()


## Adds one wrapped block of text and returns where the next one starts.
func _add_text(words: String, color: Color, y: float) -> float:
	var label: Label = DustyUi.label(words, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.position = Vector2(PADDING.x, y)
	label.size = Vector2(PANEL_WIDTH - PADDING.x * 2.0, 0)
	_panel.add_child(label)
	label.size.y = label.get_minimum_size().y
	return y + label.size.y + 1.0
