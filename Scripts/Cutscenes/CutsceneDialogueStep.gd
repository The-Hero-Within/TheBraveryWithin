extends CutsceneStep
class_name CutsceneDialogueStep

## Shows one line of dialogue at the top of the screen until the player taps or presses Enter.

const BOX_TEXTURE := preload("res://Assets/UI/dialogue_box.png")
const BOX_SIZE := Vector2(300, 44)
const BOX_TOP := 6.0
const PIXEL_SCALE := 3.0
const SPEAKER_COLOR := Color("#e8b65a")
const TEXT_COLOR := Color("#f3e3cf")

@export var speaker: String = ""
@export_multiline var text: String = ""

var _layer: CanvasLayer


func begin(stage: CutsceneStage) -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 200
	var box := NinePatchRect.new()
	box.texture = BOX_TEXTURE
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_patch_margin(side, 8)
	box.size = BOX_SIZE
	box.scale = Vector2.ONE * PIXEL_SCALE
	_layer.add_child(box)
	stage.add_overlay(_layer)
	box.position = Vector2((box.get_viewport_rect().size.x - BOX_SIZE.x * PIXEL_SCALE) / 2.0, BOX_TOP * PIXEL_SCALE)
	_add_label(box, speaker, Vector2(12, 8), SPEAKER_COLOR)
	# A line too long for the box wraps, and the box grows to hold it.
	var words: Label = _add_label(box, text, Vector2(12, 22), TEXT_COLOR)
	var line_height: float = words.get_line_height() + words.label_settings.line_spacing
	words.size.y = words.get_line_count() * line_height
	box.size.y += (words.get_line_count() - 1) * line_height


func tick(_delta: float) -> bool:
	return false


func finish() -> void:
	_layer.queue_free()


## A skipped line has nothing to leave behind.
func skip(_stage: CutsceneStage) -> void:
	pass


func _add_label(box: Control, line: String, at: Vector2, color: Color) -> Label:
	var label := Label.new()
	label.text = line
	# Before the size is set: a label without wrapping is never narrower than its text.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.position = at
	label.size = Vector2(BOX_SIZE.x - at.x * 2.0, 10)
	BraveryUITypography.apply_menu_label(label)
	label.label_settings.font_color = color
	box.add_child(label)
	return label
