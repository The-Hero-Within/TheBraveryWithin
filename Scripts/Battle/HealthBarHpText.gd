extends Node2D

## Name under the battlefield health bar. The red bar itself is unchanged.

var unit_name: String = ""

var _label: Label


func _ready() -> void:
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.position = Vector2(-40.0, 2.0)
	_label.size = Vector2(80.0, 12.0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	BraveryUITypography.apply_name_label(_label, BraveryUITypography.PLACEHOLDER_FONT_SIZE)
	_apply_text()


func set_unit_name(value: String) -> void:
	if unit_name == value:
		return
	unit_name = value
	_apply_text()


func _apply_text() -> void:
	if _label == null:
		return
	_label.text = unit_name.to_upper()
