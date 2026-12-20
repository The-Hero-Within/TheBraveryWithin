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
@onready var _attack_button: BaseButton = %AttackButton
@onready var _item_button: BaseButton = %ItemButton
@onready var _flee_button: BaseButton = %FleeButton
@onready var _turn_order_strip: Control = %TurnOrderStrip
@onready var _turn_holster_decor: Panel = %TurnHolsterDecor
@onready var _bottom_bar_decor: Panel = %BottomBarDecor
@onready var _hp_bar: SegmentedHudBar = %HpBar
@onready var _hp_value_label: Label = %HpValueLabel
@onready var _bp_bar: SegmentedHudBar = %BpBar
var _bp_value_label: Label
@onready var _name_label: Label = %NameLabel
var _type_label: Label
@onready var _description_label: Label = %DescriptionLabel
@onready var _portrait: TextureRect = %Portrait
@onready var _settings_button: BaseButton = %SettingsButton

var _hud_visible: bool = false
var _combat_chrome_visible: bool = true
var _chrome_slide: BattleUiSlide
var _chrome_sliding: bool = false

var _current_moves: Array[BattleMoveData] = []
var _display_mode: String = "main"
var _selected_move_button: BaseButton = null
var _flee_enabled: bool = true
var _status_actor: BattleActor = null


func _ready() -> void:
	_ensure_type_label()
	_ensure_bp_value_label()
	BattleHudLayout.apply(_hud_root)
	_chrome_slide = BattleUiSlide.new()
	_chrome_slide.name = "BattleUiSlide"
	add_child(_chrome_slide)
	_chrome_slide.setup(_hud_root)
	_apply_placeholder_typography()
	call_deferred("_apply_placeholder_typography")
	_seed_chrome_intended_visibility()
	_set_chrome_visible(_description_label, false)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item_button.disabled = true
	set_battle_hud_visible(false)
	_set_action_buttons_visible(false)
	_set_info_panel_visible(false)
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


func _apply_placeholder_typography() -> void:
	BraveryUITypography.apply_hp_value_label(_hp_value_label)
	if _bp_value_label != null:
		BraveryUITypography.apply_hp_value_label(_bp_value_label)
	BraveryUITypography.apply_name_label(_name_label, BattleHudLayout.NAME_LABEL_FONT_SIZE)
	BraveryUITypography.apply_description_label(_description_label)
	if _type_label != null:
		BraveryUITypography.apply_name_label(_type_label, BraveryUITypography.PLACEHOLDER_FONT_SIZE)


func _set_action_buttons_visible(visible: bool) -> void:
	_set_chrome_visible(_attack_button, visible)
	_set_chrome_visible(_item_button, visible)
	if _flee_enabled:
		_set_chrome_visible(_flee_button, visible)


func set_battle_hud_visible(visible: bool) -> void:
	_hud_visible = visible
	_hud_root.visible = visible
	if not visible:
		_combat_chrome_visible = true
		_chrome_sliding = false
		if _chrome_slide != null:
			_chrome_slide.snap_home()
		_hud_root.modulate = Color.WHITE
		_set_action_buttons_visible(false)
		_set_info_panel_visible(false)
		_clear_turn_order_slot_content()
	_apply_combat_chrome_visibility()


func is_battle_hud_visible() -> bool:
	return _hud_visible


func set_combat_chrome_visible(visible: bool, animate: bool = false) -> void:
	if animate and _hud_visible and _chrome_slide != null:
		_animate_combat_chrome(visible)
		return
	_combat_chrome_visible = visible
	_chrome_sliding = false
	if _chrome_slide != null:
		if visible:
			_chrome_slide.snap_home()
		else:
			_chrome_slide.snap_away()
	_apply_combat_chrome_visibility()


func _animate_combat_chrome(visible: bool) -> void:
	if visible:
		if _combat_chrome_visible and not _chrome_sliding and (_chrome_slide == null or not _chrome_slide.is_away()):
			_apply_combat_chrome_visibility()
			return
		_combat_chrome_visible = true
		_chrome_sliding = true
		_apply_combat_chrome_visibility()
		_chrome_slide.slide_in(_on_chrome_slide_finished)
		return
	if not _combat_chrome_visible and not _chrome_sliding and _chrome_slide != null and _chrome_slide.is_away():
		_apply_combat_chrome_visibility()
		return
	_combat_chrome_visible = false
	_chrome_sliding = true
	_apply_combat_chrome_visibility()
	_chrome_slide.slide_out(_on_chrome_slide_finished)


func _on_chrome_slide_finished() -> void:
	_chrome_sliding = false
	_apply_combat_chrome_visibility()


func is_combat_chrome_visible() -> bool:
	return _combat_chrome_visible


func set_hud_modulate(color: Color) -> void:
	if _hud_root != null:
		_hud_root.modulate = color


func get_hud_modulate() -> Color:
	if _hud_root == null:
		return Color.WHITE
	return _hud_root.modulate


func _seed_chrome_intended_visibility() -> void:
	if _hud_root == null:
		return
	for child in _hud_root.get_children():
		if child is CanvasItem:
			var item := child as CanvasItem
			item.set_meta("chrome_intended_visible", item.visible)


func _set_chrome_visible(node: CanvasItem, intended_visible: bool) -> void:
	if node == null:
		return
	node.set_meta("chrome_intended_visible", intended_visible)
	if node == _settings_button:
		node.visible = intended_visible
		return
	node.visible = intended_visible and _chrome_nodes_shown()


func _apply_combat_chrome_visibility() -> void:
	if _hud_root == null:
		return
	for child in _hud_root.get_children():
		if not child is CanvasItem:
			continue
		var item := child as CanvasItem
		if item == _settings_button:
			item.visible = true
			continue
		var intended: bool = true
		if item.has_meta("chrome_intended_visible"):
			intended = bool(item.get_meta("chrome_intended_visible"))
		else:
			intended = item.visible
			item.set_meta("chrome_intended_visible", intended)
		item.visible = intended and _chrome_nodes_shown()
	if _settings_button != null:
		_settings_button.visible = true


func _chrome_nodes_shown() -> bool:
	return _combat_chrome_visible or _chrome_sliding


func is_flee_enabled() -> bool:
	return _flee_enabled


func set_flee_enabled(enabled: bool) -> void:
	_flee_enabled = enabled
	_set_chrome_visible(_flee_button, enabled)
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


func get_status_actor() -> BattleActor:
	return _status_actor


func _apply_actor_status(actor: BattleActor) -> void:
	if actor == null or actor.unit_data == null:
		_portrait.texture = null
		_set_chrome_visible(_portrait, false)
		return
	_name_label.text = actor.get_display_name().to_upper()
	_hp_bar.max_value = actor.unit_data.max_hp
	_hp_bar.value = actor.current_hp
	_hp_value_label.text = "%d/%d" % [actor.current_hp, actor.unit_data.max_hp]
	BraveryUITypography.apply_hp_value_label(_hp_value_label)
	_apply_bravery_or_type(actor)
	var portrait_tex: Texture2D = _idle_portrait_texture(actor)
	_portrait.texture = portrait_tex
	_set_chrome_visible(_portrait, portrait_tex != null)
	_portrait.modulate = Color.WHITE


func show_inspect(actor: BattleActor) -> void:
	if not _hud_visible or actor == null:
		return
	_display_mode = "inspect"
	_selected_move_button = null
	set_active_actor(actor)
	_set_chrome_visible(_attack_button, false)
	_set_chrome_visible(_item_button, false)
	_set_info_text(_inspect_text(actor))
	_set_info_panel_visible(true)


func show_main_menu() -> void:
	if not _hud_visible:
		return
	_display_mode = "main"
	_selected_move_button = null
	_reset_highlights()
	_item_button.disabled = true
	_attack_button.disabled = false
	_set_chrome_visible(_flee_button, _flee_enabled)
	if _flee_enabled:
		_flee_button.disabled = false
	else:
		_flee_button.disabled = true
	_set_info_text("Choose an action.")
	_set_action_buttons_visible(true)
	_set_info_panel_visible(true)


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
	_set_info_text("Choose an attack.\n" + "\n".join(move_summary))
	_set_info_panel_visible(true)


func enter_targeting_mode(_move: BattleMoveData) -> void:
	_set_info_text("Select a target.")
	_set_info_panel_visible(true)
	if _selected_move_button != null:
		_selected_move_button.modulate = Color(1.2, 1.2, 0.55, 1.0)


func hide_ui() -> void:
	_set_action_buttons_visible(false)
	_set_info_panel_visible(false)


func show_message(text: String) -> void:
	if not _hud_visible:
		return
	_set_action_buttons_visible(false)
	_set_info_panel_visible(true)
	_set_info_text(text)


func show_info(text: String) -> void:
	_set_info_text(text)
	if _hud_visible:
		_set_info_panel_visible(true)


func _set_info_panel_visible(visible: bool) -> void:
	_set_chrome_visible(_description_label, visible)


func _set_info_text(text: String) -> void:
	if _description_label != null:
		_description_label.text = text


func turn_info_text(actor: BattleActor) -> String:
	if actor == null:
		return "Choose an action."
	var type_text: String = BattleUnitTypes.type_display(actor)
	if type_text.is_empty():
		return "It's " + actor.get_display_name() + "'s turn. Choose an action."
	return "It's " + actor.get_display_name() + "'s turn. " + type_text + ". Choose an action."


func _ensure_bp_value_label() -> void:
	if _hud_root == null:
		return
	_bp_value_label = _hud_root.get_node_or_null("BpValueLabel") as Label
	if _bp_value_label != null:
		return
	_bp_value_label = Label.new()
	_bp_value_label.name = "BpValueLabel"
	_bp_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bp_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bp_value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bp_value_label.z_index = 100
	_hud_root.add_child(_bp_value_label)


func _ensure_type_label() -> void:
	if _hud_root == null:
		return
	_type_label = _hud_root.get_node_or_null("TypeLabel") as Label
	if _type_label != null:
		return
	_type_label = Label.new()
	_type_label.name = "TypeLabel"
	_type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_type_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_type_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_type_label.visible = false
	_hud_root.add_child(_type_label)


func _apply_bravery_or_type(actor: BattleActor) -> void:
	var show_bp: bool = BattleUnitTypes.shows_bravery_points(actor)
	_set_chrome_visible(_bp_bar, show_bp)
	if show_bp and actor != null and actor.unit_data != null:
		_bp_bar.max_value = actor.unit_data.max_bp
		_bp_bar.value = actor.current_bp
	if _bp_value_label != null:
		if show_bp and actor != null and actor.unit_data != null:
			_bp_value_label.text = "%d/%d" % [actor.current_bp, actor.unit_data.max_bp]
			BraveryUITypography.apply_hp_value_label(_bp_value_label)
		_set_chrome_visible(_bp_value_label, show_bp)
	var type_text: String = BattleUnitTypes.type_display(actor)
	if _type_label != null:
		_type_label.text = type_text
		_set_chrome_visible(_type_label, not show_bp and not type_text.is_empty())


func _inspect_text(actor: BattleActor) -> String:
	if actor == null or actor.unit_data == null:
		return ""
	var data: BattleUnitData = actor.unit_data
	var lines: PackedStringArray = []
	lines.append(actor.get_display_name())
	if BattleUnitTypes.shows_bravery_points(actor):
		lines.append("HP %d/%d   BP %d/%d" % [actor.current_hp, data.max_hp, actor.current_bp, data.max_bp])
	else:
		lines.append("HP %d/%d" % [actor.current_hp, data.max_hp])
	var type_text: String = BattleUnitTypes.type_display(actor)
	if not type_text.is_empty():
		lines.append(type_text)
	lines.append("Fear: ---")
	lines.append("SPD %d  ATK %d  DEF %d" % [data.speed, data.base_damage, data.defense])
	var move_names: PackedStringArray = []
	for move in data.moves:
		if move != null:
			move_names.append(move.display_name)
	if not move_names.is_empty():
		lines.append("Moves: " + ", ".join(move_names))
	return "\n".join(lines)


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
		_set_info_text("Choose an attack.")


func _show_move_stats(move: BattleMoveData) -> void:
	_set_info_text(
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
	_clear_turn_order_slot_content()

	if turn_order_visible_slots <= 0 or not _hud_visible:
		_set_chrome_visible(_turn_holster_decor, false)
		_set_chrome_visible(_turn_order_strip, false)
		_set_turn_slot_markers_visible(false)
		return

	_set_chrome_visible(_turn_holster_decor, true)
	_set_chrome_visible(_turn_order_strip, true)
	_set_turn_slot_markers_visible(true)

	var slots_to_fill: int = mini(
		upcoming.size(),
		mini(turn_order_visible_slots, BattleHudLayout.TURN_SLOT_MARKER_NAMES.size())
	)
	for i in range(slots_to_fill):
		var marker_name: String = BattleHudLayout.turn_slot_marker_name(i)
		var marker: Control = _turn_order_strip.get_node_or_null(marker_name) as Control
		if marker == null:
			continue

		var actor: BattleActor = upcoming[i]
		var is_player: bool = player_actors.has(actor) or actor.is_in_group("battle_players")
		_populate_turn_slot_marker(marker, actor, is_player, i == 0)


func _clear_turn_order_slot_content() -> void:
	for marker_name in BattleHudLayout.TURN_SLOT_MARKER_NAMES:
		var marker: Control = _turn_order_strip.get_node_or_null(marker_name) as Control
		if marker == null:
			continue
		for child in marker.get_children():
			child.queue_free()


func _set_turn_slot_markers_visible(visible: bool) -> void:
	for marker_name in BattleHudLayout.TURN_SLOT_MARKER_NAMES:
		var marker: Control = _turn_order_strip.get_node_or_null(marker_name) as Control
		if marker != null:
			marker.visible = visible


func _populate_turn_slot_marker(
	marker: Control,
	actor: BattleActor,
	is_player: bool,
	is_current: bool
) -> void:
	var portrait := TextureRect.new()
	portrait.name = "TurnPortrait"
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait.offset_left = 0
	portrait.offset_top = 0
	portrait.offset_right = 0
	portrait.offset_bottom = 0
	portrait.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = _idle_portrait_texture(actor)
	if is_current:
		portrait.modulate = current_turn_color
	elif is_player:
		portrait.modulate = ally_turn_color
	else:
		portrait.modulate = enemy_turn_color
	marker.add_child(portrait)


func _idle_portrait_texture(actor: BattleActor) -> Texture2D:
	if actor == null:
		return null
	var sprite: AnimatedSprite2D = actor.get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return null
	var idle: StringName = actor.get_idle_animation_name()
	if idle == StringName("") or not sprite.sprite_frames.has_animation(idle):
		return null
	return sprite.sprite_frames.get_frame_texture(idle, 0)