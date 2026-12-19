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
@export var turn_order_visible_slots: int = 7
@export var current_turn_color: Color = Color(1.0, 1.0, 0.3, 1.0)
@export var ally_turn_color: Color = Color(0.55, 0.95, 0.6, 1.0)
@export var enemy_turn_color: Color = Color(1.0, 0.55, 0.5, 1.0)

@export_group("Timing")
@export var enemy_turn_pause_seconds: float = 0.5

@onready var _menu_panel: PanelContainer = $ActionPanel
@onready var _attack_button: Button = $ActionPanel/ActionBox/AttackButton
@onready var _item_button: Button = $ActionPanel/ActionBox/ItemButton
@onready var _flee_button: Button = $ActionPanel/ActionBox/FleeButton
@onready var _info_panel: PanelContainer = $InfoPanel
@onready var _info_label: Label = $InfoPanel/InfoBox/InfoLabel
@onready var _turn_order_strip: HBoxContainer = $TurnOrderStrip

var _current_moves: Array[BattleMoveData] = []
var _display_mode: String = "main"
var _selected_move_button: Button = null
var _flee_enabled: bool = true


func _ready() -> void:
	_menu_panel.visible = false
	_info_panel.visible = false
	_attack_button.pressed.connect(_on_button_pressed.bind(0))
	_item_button.pressed.connect(_on_button_pressed.bind(1))
	_flee_button.pressed.connect(_on_button_pressed.bind(2))
	_attack_button.mouse_entered.connect(_on_button_hovered.bind(0))
	_item_button.mouse_entered.connect(_on_button_hovered.bind(1))
	_flee_button.mouse_entered.connect(_on_button_hovered.bind(2))
	_attack_button.mouse_exited.connect(_on_button_unhovered.bind(0))
	_item_button.mouse_exited.connect(_on_button_unhovered.bind(1))
	_flee_button.mouse_exited.connect(_on_button_unhovered.bind(2))


func is_flee_enabled() -> bool:
	return _flee_enabled


func set_flee_enabled(enabled: bool) -> void:
	_flee_enabled = enabled
	_flee_button.visible = enabled
	if not enabled:
		_flee_button.disabled = true


func show_main_menu() -> void:
	_display_mode = "main"
	_selected_move_button = null
	_reset_highlights()
	_attack_button.text = "Attack"
	_attack_button.disabled = false
	_item_button.text = "Item"
	_item_button.disabled = false
	_flee_button.visible = _flee_enabled
	if _flee_enabled:
		_flee_button.text = "Flee"
		_flee_button.disabled = false
	else:
		_flee_button.disabled = true
	_info_label.text = "Choose an action."
	_menu_panel.visible = true
	_info_panel.visible = true


func show_move_buttons(moves: Array[BattleMoveData], attacker: BattleActor = null) -> void:
	_current_moves = moves
	_display_mode = "moves"
	_selected_move_button = null
	_reset_highlights()
	var btns := _get_buttons()
	for i in range(btns.size()):
		if i < moves.size() and moves[i] != null:
			var move: BattleMoveData = moves[i]
			var on_cd: bool = attacker != null and attacker.is_move_on_cooldown(move)
			btns[i].text = move.display_name + (" (CD)" if on_cd else "")
			btns[i].disabled = on_cd
			btns[i].modulate = Color(0.55, 0.55, 0.55) if on_cd else Color(1, 1, 1)
		else:
			btns[i].text = "---"
			btns[i].disabled = true
			btns[i].modulate = Color(1, 1, 1)
	_info_label.text = "Choose an attack."


func enter_targeting_mode(_move: BattleMoveData) -> void:
	_info_label.text = "Select a target."
	if _selected_move_button != null:
		_selected_move_button.modulate = Color(1.2, 1.2, 0.55, 1.0)


func hide_ui() -> void:
	_menu_panel.visible = false
	_info_panel.visible = false


func show_message(text: String) -> void:
	_menu_panel.visible = false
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
	_info_label.text = "Choose an attack." if _selected_move_button == null else "Select a target."


func _show_move_stats(move: BattleMoveData) -> void:
	_info_label.text = (
		move.display_name
		+ " | Dmg x" + str(move.damage_multiplier)
		+ " | +Rand " + str(move.random_damage_min) + "-" + str(move.random_damage_max)
		+ " | Acc " + str(roundi(move.accuracy * 100)) + "%"
		+ " | Crit +" + str(roundi(move.crit_chance_bonus * 100)) + "%"
		+ " | Weak " + str(roundi(move.weak_hit_chance * 100)) + "%"
	)


func _get_buttons() -> Array[Button]:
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


# Renders the CTB timeline: the exact order the next turns will resolve in.
# The first entry is the unit acting right now; allies and enemies get
# distinct colors so the queue reads at a glance.
func refresh_turn_order(upcoming: Array[BattleActor], player_actors: Array[BattleActor] = []) -> void:
	for child in _turn_order_strip.get_children():
		child.queue_free()
	for i in range(upcoming.size()):
		var actor: BattleActor = upcoming[i]
		var is_player: bool = player_actors.has(actor) or actor.is_in_group("battle_players")

		var lbl := Label.new()
		lbl.text = ("▶ " if i == 0 else "") + actor.get_display_name()
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.custom_minimum_size = Vector2(40, 12)

		if i == 0:
			lbl.modulate = current_turn_color
		elif is_player:
			lbl.modulate = ally_turn_color
		else:
			lbl.modulate = enemy_turn_color
		_turn_order_strip.add_child(lbl)
