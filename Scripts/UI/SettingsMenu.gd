extends CanvasLayer
class_name SettingsMenu

## Settings overlay opened from the home screen and battle Settings buttons.

@onready var _close_button: BaseButton = %CloseButton


func _ready() -> void:
	layer = 180
	visible = false
	if _close_button != null and not _close_button.pressed.is_connected(hide_menu):
		_close_button.pressed.connect(hide_menu)


func show_menu() -> void:
	visible = true
	if _close_button != null:
		_close_button.grab_focus()


func hide_menu() -> void:
	visible = false


func is_menu_visible() -> bool:
	return visible
