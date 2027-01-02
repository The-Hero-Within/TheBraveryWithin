extends Control
class_name MoreToCome

## "More to Come..." on a black screen, shown after the last finished part of the story,
## so reaching the main menu reads as the end of the build and not a crash.
## Point the newest final scene's way out at res://Scenes/MoreToCome.tscn.

const TEXT := "More to Come..."
const PIXEL_SCALE := 4.0
const FADE_SECONDS := 0.8
const HOLD_SECONDS := 3.0

@export_file("*.tscn") var next_scene_path: String = "res://Scenes/MainMenu.tscn"

var _leaving: bool = false
var _label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	_label = Label.new()
	_label.name = "Message"
	_label.text = TEXT
	BraveryUITypography.apply_menu_label(_label)
	_label.scale = Vector2.ONE * PIXEL_SCALE
	_label.modulate.a = 0.0
	add_child(_label)
	_label.position = ((get_viewport_rect().size - _label.get_minimum_size() * PIXEL_SCALE) / 2.0).round()
	var tween: Tween = create_tween()
	tween.tween_property(_label, "modulate:a", 1.0, FADE_SECONDS)
	tween.tween_interval(HOLD_SECONDS)
	tween.tween_property(_label, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(leave)


func message_text() -> String:
	return _label.text if _label != null else ""


func _unhandled_input(event: InputEvent) -> void:
	# Any key or click skips ahead once the message has had a moment to be read.
	if _label == null or _label.modulate.a < 1.0:
		return
	var pressed_key: bool = event is InputEventKey and event.pressed and not event.echo
	var pressed_mouse: bool = event is InputEventMouseButton and event.pressed
	if pressed_key or pressed_mouse:
		leave()


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	get_tree().change_scene_to_file(next_scene_path)
