extends Node
class_name BattleTargetingFade

## Dims the whole battle HUD, including Settings, while choosing an attack target.
## `BattleUiCombatToggle` restores the current Q show/hide state when targeting ends.

const TARGETING_MODULATE := Color(0.82, 0.82, 0.82, 0.4)

@export var battle_ui_path: NodePath = NodePath("../BattleUI")

var targeting_active: bool = false

var _battle_ui: BattleUI


func _ready() -> void:
	_battle_ui = get_node_or_null(battle_ui_path) as BattleUI


func set_targeting_active(active: bool) -> void:
	targeting_active = active
	_apply()


func _apply() -> void:
	if _battle_ui == null:
		return
	if targeting_active:
		_battle_ui.set_hud_modulate(TARGETING_MODULATE)
	else:
		_battle_ui.set_hud_modulate(Color.WHITE)
