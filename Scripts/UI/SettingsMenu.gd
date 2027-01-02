extends CanvasLayer
class_name SettingsMenu

## Settings overlay opened from the home screen and battle Settings buttons.
## Opening it anywhere except the home screen pauses the game until it closes.

const MAIN_MENU_SCENE := "res://Scenes/MainMenu.tscn"
## Above the timing bar (200), which stays on screen while paused.
const LAYER := 210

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


## Dusty wood panel, plaques, sliders and checkbox, drawn at 2x like the battle HUD. Text stays white.
func _apply_placeholder_look() -> void:
	BraveryUITypography.apply_white_label(_title_label, BraveryUITypography.DESCRIPTION_FONT_SIZE)
	BraveryUITypography.apply_white_label(_music_label)
	BraveryUITypography.apply_white_label(_sfx_label)
	BraveryUITypography.apply_white_label(_ambiance_label)
	_apply_placeholder_button(_close_button)
	_apply_placeholder_button(_main_menu_button)
	BraveryUITypography.apply_white_button(_mute_box)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		_mute_box.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for icon in ["checked", "unchecked"]:
		_mute_box.add_theme_icon_override(icon, DustyUi.tex("check_on_2x" if icon == "checked" else "check_off_2x"))
	_mute_box.add_theme_constant_override("h_separation", 8)
	for slider: HSlider in [_music_slider, _sfx_slider, _ambiance_slider]:
		slider.custom_minimum_size.y = 26
		slider.add_theme_stylebox_override("slider", DustyUi.box("slider_track_2x", 4, Vector2(0, 7)))
		slider.add_theme_stylebox_override("grabber_area", DustyUi.box("slider_fill_2x", 4, Vector2(0, 7)))
		slider.add_theme_stylebox_override("grabber_area_highlight", DustyUi.box("slider_fill_2x", 4, Vector2(0, 7)))
		for icon in ["grabber", "grabber_highlight", "grabber_disabled"]:
			slider.add_theme_icon_override(icon, DustyUi.tex("slider_grabber_2x"))
	if _panel != null:
		_panel.add_theme_stylebox_override("panel", DustyUi.box("panel_2x", 16, Vector2(12, 10)))


func _apply_placeholder_button(button: BaseButton) -> void:
	if button == null:
		return
	BraveryUITypography.apply_white_button(button)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", DustyUi.box("plaque_2x", 16, Vector2(14, 8)))
	button.add_theme_stylebox_override("hover", DustyUi.box("plaque_hover_2x", 16, Vector2(14, 8)))
	button.add_theme_stylebox_override("pressed", DustyUi.box("plaque_pressed_2x", 16, Vector2(14, 8)))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
