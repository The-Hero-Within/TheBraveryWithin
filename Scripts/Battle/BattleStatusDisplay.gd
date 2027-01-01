extends Node2D
class_name BattleStatusDisplay

## Periodic status words that pop out of a battlefield unit.
## The static label on the character is gone; inspect still lists statuses.

const POP_INTERVAL_MIN := 2.0
const POP_INTERVAL_MAX := 2.25
const POP_Z_INDEX := 24
const FLOAT_FONT_SIZE := 10
const STATUS_COLOR := Color(0.75, 0.9, 1.0, 1.0)

var _actor: BattleActor
var _names: PackedStringArray = PackedStringArray()
var _next_index: int = 0
var _wait_left: float = 0.0
var _popup: Label


func _ready() -> void:
	z_index = POP_Z_INDEX
	z_as_relative = true
	set_process(false)
	refresh(null)


func refresh(actor: BattleActor) -> void:
	_actor = actor
	if actor == null or actor.is_defeated():
		_stop()
		return
	var names: PackedStringArray = actor.status_display_names()
	if names.is_empty():
		_stop()
		return
	var was_idle: bool = _names.is_empty()
	_names = names
	if _next_index >= _names.size():
		_next_index = 0
	visible = true
	if was_idle:
		_wait_left = _next_interval()
	set_process(true)


func shown_text() -> String:
	return " ".join(_names)


func has_static_label() -> bool:
	return get_node_or_null("StatusLabel") != null


func active_popup_text() -> String:
	if _popup == null or not is_instance_valid(_popup):
		return ""
	return _popup.text


func pop_now() -> void:
	_spawn_popup()
	_wait_left = _next_interval()


func _process(delta: float) -> void:
	if _actor == null or not is_instance_valid(_actor) or _actor.is_defeated() or _names.is_empty():
		_stop()
		return
	_wait_left -= delta
	if _wait_left > 0.0:
		return
	_spawn_popup()
	_wait_left = _next_interval()


func _spawn_popup() -> void:
	if _actor == null or not is_instance_valid(_actor) or _actor.is_defeated() or _names.is_empty():
		return
	if _next_index >= _names.size():
		_next_index = 0
	var word: String = _names[_next_index]
	_next_index = (_next_index + 1) % _names.size()
	_clear_popup()
	var label := Label.new()
	label.name = "StatusPopup"
	label.text = word
	label.modulate = STATUS_COLOR
	label.add_theme_font_size_override("font_size", FLOAT_FONT_SIZE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = POP_Z_INDEX
	label.z_as_relative = false
	label.position = Vector2(-10, -_head_offset(_actor))
	_actor.add_child(label)
	_popup = label

	var tween := label.create_tween()
	tween.tween_property(label, "position", label.position + Vector2(0, -14), 0.16)
	tween.tween_property(label, "position", label.position + Vector2(0, -8), 0.12)
	tween.tween_property(label, "position", label.position + Vector2(0, -16), 0.28)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.28)
	tween.tween_callback(_on_popup_finished.bind(label))


func _on_popup_finished(label: Label) -> void:
	if _popup == label:
		_popup = null
	if label != null and is_instance_valid(label):
		label.queue_free()


func _clear_popup() -> void:
	if _popup != null and is_instance_valid(_popup):
		_popup.queue_free()
	_popup = null


func _stop() -> void:
	_names = PackedStringArray()
	_next_index = 0
	_wait_left = 0.0
	_clear_popup()
	visible = false
	set_process(false)


func _head_offset(actor: BattleActor) -> float:
	var sprite: AnimatedSprite2D = actor.get_sprite() if actor != null else null
	if sprite == null:
		return 36.0
	var frame_height: float = 32.0
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(sprite.animation):
		var frame: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, 0)
		if frame != null:
			frame_height = float(frame.get_height())
	return maxf(28.0, frame_height * absf(sprite.scale.y) * 0.5 + 10.0)


func _next_interval() -> float:
	return randf_range(POP_INTERVAL_MIN, POP_INTERVAL_MAX)
