extends CanvasLayer
class_name SettingsMenu

## Settings overlay opened from the home screen and battle Settings buttons.
## Opening it anywhere except the home screen pauses the game until it closes.

const MAIN_MENU_SCENE := "res://Scenes/MainMenu.tscn"
## Above the timing bar (200), which stays on screen while paused.
const LAYER := 210
const PANEL_FILL := Color("#6e5442")
const PANEL_BORDER := Color("#361d19")

@onready var _mute_box: CheckBox = %MuteCheck
@onready var _music_slider: HSlider = %MusicSlider
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _ambiance_slider: HSlider = %AmbianceSlider
@onready var _close_button: BaseButton = %CloseButton
@onready var _main_menu_button: BaseButton = %MainMenuButton
@onready var _title_label: Label = %TitleLabel
@onready var _music_label: Label = %MusicLabel
@onready var _sfx_label: Label = %SfxLabel
@onready var _ambiance_label: Label = %AmbianceLabel
@onready var _panel: PanelContainer = %Panel

var _syncing: bool = false
var _paused_game: bool = false


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	GameAudioSettings.apply()
	_apply_placeholder_look()
	_mute_box.toggled.connect(_on_mute_toggled)
	_music_slider.value_changed.connect(_on_music_changed)
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	_ambiance_slider.value_changed.connect(_on_ambiance_changed)
	_close_button.pressed.connect(hide_menu)
	_configure_exit_button()
	_sync_from_settings()


func show_menu() -> void:
	_sync_from_settings()
	visible = true
	if not _is_home_screen():
		_set_game_paused(true)
	if _close_button != null:
		_close_button.grab_focus()


func hide_menu() -> void:
	visible = false
	_set_game_paused(false)


func _exit_tree() -> void:
	_set_game_paused(false)


func _set_game_paused(paused: bool) -> void:
	if paused == _paused_game:
		return
	_paused_game = paused
	get_tree().paused = paused


func is_menu_visible() -> bool:
	return visible


func _sync_from_settings() -> void:
	_syncing = true
	_mute_box.button_pressed = GameAudioSettings.muted
	_music_slider.value = GameAudioSettings.music_volume
	_sfx_slider.value = GameAudioSettings.sfx_volume
	_ambiance_slider.value = GameAudioSettings.ambiance_volume
	_syncing = false


func _on_mute_toggled(pressed: bool) -> void:
	if _syncing:
		return
	GameAudioSettings.set_muted(pressed)


func _on_music_changed(value: float) -> void:
	if _syncing:
		return
	GameAudioSettings.set_music_volume(value)


func _on_sfx_changed(value: float) -> void:
	if _syncing:
		return
	GameAudioSettings.set_sfx_volume(value)


func _on_ambiance_changed(value: float) -> void:
	if _syncing:
		return
	GameAudioSettings.set_ambiance_volume(value)


func uses_quit_button() -> bool:
	return _is_home_screen()


func exit_button_text() -> String:
	if _main_menu_button == null:
		return ""
	return _main_menu_button.text


func _configure_exit_button() -> void:
	if _main_menu_button == null:
		return
	if _is_home_screen():
		_main_menu_button.text = "Quit"
		_main_menu_button.pressed.connect(_on_quit_pressed)
		return
	_main_menu_button.text = "Main Menu"
	_main_menu_button.pressed.connect(_on_main_menu_pressed)


func _is_home_screen() -> bool:
	var host: Node = get_parent()
	return host != null and host.scene_file_path == MAIN_MENU_SCENE


func _on_quit_pressed() -> void:
	hide_menu()
	get_tree().quit()


func _on_main_menu_pressed() -> void:
	var scene: Node = get_tree().current_scene
	if scene != null and scene.scene_file_path == MAIN_MENU_SCENE:
		hide_menu()
		return
	# Stay paused until the scene is gone, so the battle cannot act on the way out.
	visible = false
	if get_tree().change_scene_to_file(MAIN_MENU_SCENE) != OK:
		_set_game_paused(false)


func _apply_placeholder_look() -> void:
	BraveryUITypography.apply_white_label(_title_label, BraveryUITypography.DESCRIPTION_FONT_SIZE)
	BraveryUITypography.apply_white_label(_music_label)
	BraveryUITypography.apply_white_label(_sfx_label)
	BraveryUITypography.apply_white_label(_ambiance_label)
	_apply_placeholder_button(_mute_box)
	_apply_placeholder_button(_close_button)
	_apply_placeholder_button(_main_menu_button)
	if _panel != null:
		var style := StyleBoxFlat.new()
		style.bg_color = PANEL_FILL
		style.border_color = PANEL_BORDER
		style.set_border_width_all(2)
		style.set_content_margin_all(8)
		_panel.add_theme_stylebox_override("panel", style)


func _apply_placeholder_button(button: BaseButton) -> void:
	if button == null:
		return
	BraveryUITypography.apply_white_button(button)
	var normal := StyleBoxFlat.new()
	normal.bg_color = PANEL_FILL
	normal.border_color = PANEL_BORDER
	normal.set_border_width_all(2)
	normal.set_content_margin_all(6)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#594235")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", normal)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", normal)
