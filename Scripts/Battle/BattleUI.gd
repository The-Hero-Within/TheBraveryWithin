extends CanvasLayer
class_name BattleUI

signal attack_pressed
signal item_pressed
signal flee_pressed
signal move_chosen(move: BattleMoveData)

@export_group("Damage Indicators")
@export var damage_float_distance: float = 12.0
@export var damage_float_duration: float = 0.45
@export var damage_font_size: int = 10
@export var crit_color: Color = Color(1.0, 0.85, 0.1, 1.0)
@export var weak_color: Color = Color(0.5, 0.6, 1.0, 1.0)
@export var miss_color: Color = Color(0.7, 0.7, 0.7, 1.0)
@export var normal_color: Color = Color(1.0, 1.0, 1.0, 1.0)

@export_group("Turn Order")
@export var turn_order_visible_slots: int = 3
@export var current_turn_color: Color = Color(1.0, 1.0, 0.3, 1.0)
@export var ally_turn_color: Color = Color(0.55, 0.95, 0.6, 1.0)
@export var enemy_turn_color: Color = Color(1.0, 0.55, 0.5, 1.0)

@export_group("Timing")
@export var enemy_turn_pause_seconds: float = 0.5

@onready var _hud_root: Control = %HudRoot
@onready var _action_panel: Control = %ActionVBox
@onready var _attack_button: BaseButton = %AttackButton
@onready var _item_button: BaseButton = %ItemButton
@onready var _flee_button: BaseButton = %FleeButton
@onready var _info_panel: PanelContainer = %InfoPanel
@onready var _info_label: Label = %InfoLabel
@onready var _turn_order_strip: VBoxContainer = %TurnOrderStrip
@onready var _turn_holster_decor: PanelContainer = %TurnHolsterDecor
@onready var _bottom_bar_decor: PanelContainer = %BottomBarDecor
@onready var _bottom_bar_controls: Control = %BottomBarControls
@onready var _portrait: TextureRect = %Portrait
@onready var _hp_bar: ProgressBar = %HpBar
@onready var _bp_bar: ProgressBar = %BpBar
@onready var _name_label: Label = %NameLabel
@onready var _settings_button: BaseButton = %SettingsButton

var _hud_visible: bool = false

var _current_moves: Array[BattleMoveData] = []
var _display_mode: String = "main"
var _selected_move_button: BaseButton = null
var _flee_enabled: bool = true
var _status_actor: BattleActor = null
var _border_texture: Texture2D = preload("res://Assets/UI/Source/borders_1 - 9slice.png")


func _ready() -> void:
	_apply_mockup_layout()
	_apply_input_layers()
	_item_button.disabled = true
	set_battle_hud_visible(false)
	_action_panel.visible = false
	_info_panel.visible = false
	_attack_button.pressed.connect(_on_button_pressed.bind(0))
	_item_button.pressed.connect(_on_button_pressed.bind(1))
	_flee_button.pressed.connect(_on_button_pressed.bind(2))
	if _attack_button.has_signal("mouse_entered"):
		_attack_button.mouse_entered.connect(_on_button_hovered.bind(0))
		_item_button.mouse_entered.connect(_on_button_hovered.bind(1))
		_flee_button.mouse_entered.connect(_on_button_hovered.bind(2))
		_attack_button.mouse_exited.connect(_on_button_unhovered.bind(0))
		_item_button.mouse_exited.connect(_on_button_unhovered.bind(1))
		_flee_button.mouse_exited.connect(_on_button_unhovered.bind(2))
	_settings_button.pressed.connect(func() -> void:
		push_warning("BattleUI: Settings / pause not implemented yet.")
	)


func _apply_mockup_layout() -> void:
	_place_rect(_settings_button, UILayoutConstants.HUD_SETTINGS_RECT)
	_place_rect(_turn_holster_decor, UILayoutConstants.HUD_TURN_COLUMN_RECT)
	_place_rect(_bottom_bar_decor, UILayoutConstants.HUD_BOTTOM_BAR_RECT)
	_place_rect(_bottom_bar_controls, UILayoutConstants.HUD_BOTTOM_BAR_RECT)
	_info_panel.custom_minimum_size.x = UILayoutConstants.HUD_BAR_LOG_MIN_WIDTH
	_action_panel.custom_minimum_size = Vector2(
		UILayoutConstants.HUD_BAR_ACTIONS_WIDTH,
		UILayoutConstants.HUD_ACTIONS_COLUMN_SIZE.y
	)
	var player_status: Control = _bottom_bar_controls.get_node_or_null(
		"BottomBarMargin/BottomBarHBox/PlayerStatus"
	) as Control
	if player_status != null:
		player_status.custom_minimum_size.x = UILayoutConstants.HUD_BAR_STATUS_WIDTH
	var bar_margin: MarginContainer = _bottom_bar_controls.get_node("BottomBarMargin") as MarginContainer
	if bar_margin != null:
		bar_margin.add_theme_constant_override("margin_left", UILayoutConstants.BOTTOM_BAR_MARGIN_LEFT)
		bar_margin.add_theme_constant_override("margin_top", UILayoutConstants.BOTTOM_BAR_MARGIN_TOP)
		bar_margin.add_theme_constant_override("margin_right", UILayoutConstants.BOTTOM_BAR_MARGIN_RIGHT)
		bar_margin.add_theme_constant_override("margin_bottom", UILayoutConstants.BOTTOM_BAR_MARGIN_BOTTOM)
	_attack_button.custom_minimum_size = UILayoutConstants.ACTION_BUTTON_HIT_SIZE
	_item_button.custom_minimum_size = UILayoutConstants.ACTION_BUTTON_HIT_SIZE
	var portrait_frame: Control = _portrait.get_parent() as Control
	if portrait_frame != null:
		portrait_frame.custom_minimum_size = Vector2(
			UILayoutConstants.HUD_PORTRAIT_SIZE,
			UILayoutConstants.HUD_PORTRAIT_SIZE
		)


func _apply_input_layers() -> void:
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_bar_decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_holster_decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_bar_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_ignore_recursive(_bottom_bar_controls, [_attack_button, _item_button, _flee_button, _settings_button])
	_attack_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_item_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_flee_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_button.mouse_filter = Control.MOUSE_FILTER_STOP


func _set_ignore_recursive(root: Control, except: Array[Control]) -> void:
	if root in except:
		return
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in root.get_children():
		if child is Control:
			_set_ignore_recursive(child as Control, except)


static func _place_rect(control: Control, rect: Rect2) -> void:
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.position = rect.position
	control.size = rect.size


func set_battle_hud_visible(visible: bool) -> void:
	_hud_visible = visible
	_hud_root.visible = visible
	if not visible:
		_action_panel.visible = false
		_info_panel.visible = false
		for child in _turn_order_strip.get_children():
			child.queue_free()


func is_battle_hud_visible() -> bool:
	return _hud_visible


func is_flee_enabled() -> bool:
	return _flee_enabled


func set_flee_enabled(enabled: bool) -> void:
	_flee_enabled = enabled
	_flee_button.visible = enabled
	if not enabled:
		_flee_button.disabled = true


func set_active_actor(actor: BattleActor) -> void:
	_status_actor = actor
	_apply_actor_status(actor)


func refresh_actor_status(actor: BattleActor) -> void:
	if actor == null:
		return
	if _status_actor == actor:
		_apply_actor_status(actor)


func _apply_actor_status(actor: BattleActor) -> void:
	if actor == null or actor.unit_data == null:
		return
	_name_label.text = actor.get_display_name().to_upper()
	_hp_bar.max_value = actor.unit_data.max_hp
	_hp_bar.value = actor.current_hp
	_bp_bar.max_value = actor.unit_data.max_hp
	_bp_bar.value = actor.unit_data.max_hp

	var sprite: AnimatedSprite2D = actor.get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return
	var idle: StringName = actor.get_idle_animation_name()
	if idle != StringName("") and sprite.sprite_frames.has_animation(idle):
		_portrait.texture = sprite.sprite_frames.get_frame_texture(idle, 0)


func show_main_menu() -> void:
	if not _hud_visible:
		return
	_display_mode = "main"
	_selected_move_button = null
	_reset_highlights()
	_item_button.disabled = true
	_attack_button.disabled = false
	_flee_button.visible = _flee_enabled
	if _flee_enabled:
		_flee_button.disabled = false
	else:
		_flee_button.disabled = true
	_info_label.text = "Choose an action."
	_action_panel.visible = true
	_info_panel.visible = true


func show_move_buttons(moves: Array[BattleMoveData], attacker: BattleActor = null) -> void:
	_current_moves = moves
	_display_mode = "moves"
	_selected_move_button = null
	_reset_highlights()
	var btns := _get_buttons()
	var move_summary: PackedStringArray = []
	for i in range(btns.size()):
		if i < moves.size() and moves[i] != null:
			var move: BattleMoveData = moves[i]
			var on_cd: bool = attacker != null and attacker.is_move_on_cooldown(move)
			btns[i].disabled = on_cd
			btns[i].modulate = Color(0.55, 0.55, 0.55) if on_cd else Color(1, 1, 1)
			move_summary.append(str(i + 1) + ". " + move.display_name + (" (CD)" if on_cd else ""))
		else:
			btns[i].disabled = true
			btns[i].modulate = Color(1, 1, 1)
	_info_label.text = "Choose an attack.\n" + "\n".join(move_summary)


func enter_targeting_mode(_move: BattleMoveData) -> void:
	_info_label.text = "Select a target."
	if _selected_move_button != null:
		_selected_move_button.modulate = Color(1.2, 1.2, 0.55, 1.0)


func hide_ui() -> void:
	_action_panel.visible = false
	_info_panel.visible = false


func show_message(text: String) -> void:
	if not _hud_visible:
		return
	_action_panel.visible = false
	_info_panel.visible = true
	_info_label.text = text


func show_info(text: String) -> void:
	_info_label.text = text


func _on_button_pressed(index: int) -> void:
	if _display_mode == "main":
		match index:
			0: attack_pressed.emit()
			1: item_pressed.emit()
			2:
				if _flee_enabled:
					flee_pressed.emit()
		return
	if _display_mode == "moves":
		if index < _current_moves.size() and _current_moves[index] != null:
			_selected_move_button = _get_buttons()[index]
			move_chosen.emit(_current_moves[index])


func _on_button_hovered(index: int) -> void:
	if _display_mode != "moves" or _selected_move_button != null:
		return
	if index < _current_moves.size() and _current_moves[index] != null:
		_show_move_stats(_current_moves[index])


func _on_button_unhovered(_index: int) -> void:
	if _display_mode != "moves":
		return
	if _selected_move_button == null:
		_info_label.text = "Choose an attack."


func _show_move_stats(move: BattleMoveData) -> void:
	_info_label.text = (
		move.display_name
		+ " | Dmg x" + str(move.damage_multiplier)
		+ " | +Rand " + str(move.random_damage_min) + "-" + str(move.random_damage_max)
		+ " | Acc " + str(roundi(move.accuracy * 100)) + "%"
		+ " | Crit +" + str(roundi(move.crit_chance_bonus * 100)) + "%"
		+ " | Weak " + str(roundi(move.weak_hit_chance * 100)) + "%"
	)


func _get_buttons() -> Array[BaseButton]:
	return [_attack_button, _item_button, _flee_button]


func _reset_highlights() -> void:
	for btn in _get_buttons():
		btn.modulate = Color(1, 1, 1, 1)
		btn.disabled = false


func show_damage(target: BattleActor, result: Dictionary) -> void:
	if target == null:
		return

	var text: String
	var color: Color

	if result.get("missed", false):
		text = "MISS"
		color = miss_color
	elif result.get("was_crit", false):
		text = "CRIT! " + str(result.get("damage", 0))
		color = crit_color
	elif result.get("was_weak", false):
		text = str(result.get("damage", 0)) + " (WEAK)"
		color = weak_color
	else:
		text = str(result.get("damage", 0))
		color = normal_color

	var label := Label.new()
	label.text = text
	label.modulate = color
	label.add_theme_font_size_override("font_size", damage_font_size)
	label.position = Vector2(-10, -24)
	target.add_child(label)

	var tween := create_tween()
	tween.tween_property(label, "position", label.position + Vector2(0, -damage_float_distance), damage_float_duration)
	tween.parallel().tween_property(label, "modulate:a", 0.0, damage_float_duration)
	tween.tween_callback(label.queue_free)


func refresh_turn_order(upcoming: Array[BattleActor], player_actors: Array[BattleActor] = []) -> void:
	for child in _turn_order_strip.get_children():
		child.queue_free()

	if turn_order_visible_slots <= 0 or not _hud_visible:
		_turn_holster_decor.visible = false
		return

	_turn_holster_decor.visible = true

	for i in range(mini(upcoming.size(), turn_order_visible_slots)):
		var actor: BattleActor = upcoming[i]
		var is_player: bool = player_actors.has(actor) or actor.is_in_group("battle_players")

		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		_turn_order_strip.add_child(row)

		var frame := NinePatchRect.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.custom_minimum_size = Vector2(28, 28)
		frame.texture = _border_texture
		frame.patch_margin_left = 8
		frame.patch_margin_top = 8
		frame.patch_margin_right = 8
		frame.patch_margin_bottom = 8
		row.add_child(frame)

		var portrait := TextureRect.new()
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
		portrait.offset_left = 3
		portrait.offset_top = 3
		portrait.offset_right = -3
		portrait.offset_bottom = -3
		portrait.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var sprite: AnimatedSprite2D = actor.get_sprite()
		if sprite != null and sprite.sprite_frames != null:
			var idle: StringName = actor.get_idle_animation_name()
			if idle != StringName("") and sprite.sprite_frames.has_animation(idle):
				portrait.texture = sprite.sprite_frames.get_frame_texture(idle, 0)
		frame.add_child(portrait)

		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = ("▶ " if i == 0 else "") + actor.get_display_name().to_upper()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 6)
		if i == 0:
			lbl.modulate = current_turn_color
		elif is_player:
			lbl.modulate = ally_turn_color
		else:
			lbl.modulate = enemy_turn_color
		row.add_child(lbl)