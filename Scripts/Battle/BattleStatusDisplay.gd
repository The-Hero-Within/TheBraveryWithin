extends Node2D
class_name BattleStatusDisplay

## Shows active status names under a battlefield unit.

var _label: Label


func _ready() -> void:
	_ensure_label()
	refresh(null)


func refresh(actor: BattleActor) -> void:
	_ensure_label()
	if actor == null:
		_label.text = ""
		visible = false
		return
	var names: PackedStringArray = actor.status_display_names()
	_label.text = " ".join(names)
	visible = not names.is_empty()


func shown_text() -> String:
	_ensure_label()
	return _label.text


func _ensure_label() -> void:
	if _label != null:
		return
	_label = Label.new()
	_label.name = "StatusLabel"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.position = Vector2(-40.0, 14.0)
	_label.size = Vector2(80.0, 12.0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.theme = Theme.new()
	var settings := LabelSettings.new()
	settings.font = ThemeDB.fallback_font
	settings.font_size = BraveryUITypography.PLACEHOLDER_FONT_SIZE
	settings.font_color = BraveryUITypography.FILL
	settings.shadow_color = Color("#594235")
	settings.shadow_offset = Vector2(1, 1)
	settings.outline_size = 0
	_label.label_settings = settings
	add_child(_label)
