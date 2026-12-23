extends CanvasLayer
class_name GameOverUI

signal retry_pressed
signal main_menu_pressed

@onready var _panel: PanelContainer = $CenterContainer/Panel
@onready var _title_label: Label = $CenterContainer/Panel/Margin/VBox/TitleLabel
@onready var _waves_label: Label = $CenterContainer/Panel/Margin/VBox/WavesLabel
@onready var _retry_button: Button = $CenterContainer/Panel/Margin/VBox/ButtonRow/RetryButton
@onready var _main_menu_button: Button = $CenterContainer/Panel/Margin/VBox/ButtonRow/MainMenuButton


func _ready() -> void:
	layer = 200
	visible = false
	_apply_white_text()
	_retry_button.pressed.connect(_on_retry_pressed)
	_main_menu_button.pressed.connect(_on_main_menu_pressed)


func show_game_over(waves_survived: int) -> void:
	_title_label.text = "Game Over"
	_waves_label.text = "Waves cleared: " + str(waves_survived)
	visible = true
	_retry_button.grab_focus()


func hide_game_over() -> void:
	visible = false


func _on_retry_pressed() -> void:
	retry_pressed.emit()


func _on_main_menu_pressed() -> void:
	main_menu_pressed.emit()


func _apply_white_text() -> void:
	BraveryUITypography.apply_white_label(_title_label, BraveryUITypography.DESCRIPTION_FONT_SIZE)
	BraveryUITypography.apply_white_label(_waves_label)
	BraveryUITypography.apply_white_button(_retry_button)
	BraveryUITypography.apply_white_button(_main_menu_button)