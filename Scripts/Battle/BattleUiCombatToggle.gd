extends Node
class_name BattleUiCombatToggle

## Q hides the battle HUD except Settings, then Q restores it. Combat only.

@export var battle_ui_path: NodePath = NodePath("../BattleUI")

var battle_active: bool = false
var chrome_hidden: bool = false

var _battle_ui: BattleUI


func _ready() -> void:
	_battle_ui = get_node_or_null(battle_ui_path) as BattleUI


func set_battle_active(active: bool) -> void:
	battle_active = active
	if not active:
		chrome_hidden = false
		_apply()


func _unhandled_input(event: InputEvent) -> void:
	if not battle_active:
		return
	if _battle_ui == null or not _battle_ui.is_battle_hud_visible():
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if (event as InputEventKey).keycode == KEY_Q or (event as InputEventKey).physical_keycode == KEY_Q:
			chrome_hidden = not chrome_hidden
			_apply()
			get_viewport().set_input_as_handled()


func _apply() -> void:
	if _battle_ui == null:
		return
	_battle_ui.set_combat_chrome_visible(not chrome_hidden)
