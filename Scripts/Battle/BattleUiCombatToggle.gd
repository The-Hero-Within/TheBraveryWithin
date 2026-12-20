extends Node
class_name BattleUiCombatToggle

## Combat Q cycles battle UI: normal → targeting fade → hide except Settings → normal.
## Attack targeting still fades the HUD. While targeting, that fade is shown;
## when targeting ends, the current Q state is restored.

enum QState { NORMAL, FADED, HIDDEN }

const FADE_MODULATE := Color(0.82, 0.82, 0.82, 0.4)

@export var battle_ui_path: NodePath = NodePath("../BattleUI")

var battle_active: bool = false
var q_state: int = QState.NORMAL
var targeting_active: bool = false

var _battle_ui: BattleUI


func _ready() -> void:
	_battle_ui = get_node_or_null(battle_ui_path) as BattleUI


func set_battle_active(active: bool) -> void:
	battle_active = active
	if not active:
		q_state = QState.NORMAL
		targeting_active = false
		_apply()


func set_targeting_active(active: bool) -> void:
	targeting_active = active
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if not battle_active:
		return
	if _battle_ui == null or not _battle_ui.is_battle_hud_visible():
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if (event as InputEventKey).keycode == KEY_Q or (event as InputEventKey).physical_keycode == KEY_Q:
			_advance_q_state()
			get_viewport().set_input_as_handled()


func _advance_q_state() -> void:
	match q_state:
		QState.NORMAL:
			q_state = QState.FADED
		QState.FADED:
			q_state = QState.HIDDEN
		_:
			q_state = QState.NORMAL
	_apply()


func _apply() -> void:
	if _battle_ui == null:
		return
	if targeting_active:
		_battle_ui.set_combat_chrome_visible(true, true)
		_battle_ui.set_hud_modulate(FADE_MODULATE)
		return
	match q_state:
		QState.FADED:
			_battle_ui.set_combat_chrome_visible(true, true)
			_battle_ui.set_hud_modulate(FADE_MODULATE)
		QState.HIDDEN:
			_battle_ui.set_combat_chrome_visible(false, true)
			_battle_ui.set_hud_modulate(Color.WHITE)
		_:
			_battle_ui.set_combat_chrome_visible(true, true)
			_battle_ui.set_hud_modulate(Color.WHITE)
