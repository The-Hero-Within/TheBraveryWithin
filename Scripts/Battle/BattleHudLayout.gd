class_name BattleHudLayout
extends RefCounted

## Locked geometry from `Scenes/BattleUI.tscn` (Bryson save — post 7b67975).
## Update when the scene file changes, then re-run ui_smoke_test.

const TURN_ORDER_PORTRAIT_SIZE: int = 22
const TURN_ORDER_ROW_HEIGHT: float = 30.0

const TURN_HOLSTER_DECOR: Rect2 = Rect2(0, 0, 69, 144)
const TURN_ORDER_STRIP: Rect2 = Rect2(0, 10, 49, 124)
const BOTTOM_BAR_DECOR: Rect2 = Rect2(-1, 253, 641, 107)
const HP_BAR: Rect2 = Rect2(4, 309, 94, 9)
const BP_BAR: Rect2 = Rect2(4, 322, 94, 9)
const NAME_LABEL: Rect2 = Rect2(0, 340, 104, 14)
const ITEM_BUTTON: Rect2 = Rect2(103, 322, 79, 34)
const ATTACK_BUTTON: Rect2 = Rect2(103, 293, 78, 31)
const FLEE_BUTTON: Rect2 = Rect2(197, 330, 120, 20)
const SETTINGS_BUTTON: Rect2 = Rect2(608, 13, 16, 16)


static func apply(hud_root: Control) -> void:
	_lock_if_present(hud_root, "TurnHolsterDecor", TURN_HOLSTER_DECOR)
	_lock_if_present(hud_root, "TurnOrderStrip", TURN_ORDER_STRIP)
	_lock_if_present(hud_root, "BottomBarDecor", BOTTOM_BAR_DECOR)
	_lock_if_present(hud_root, "HpBar", HP_BAR)
	_lock_if_present(hud_root, "BpBar", BP_BAR)
	_lock_if_present(hud_root, "NameLabel", NAME_LABEL)
	_lock_if_present(hud_root, "ItemButton", ITEM_BUTTON)
	_lock_if_present(hud_root, "AttackButton", ATTACK_BUTTON)
	_lock_if_present(hud_root, "FleeButton", FLEE_BUTTON)
	_lock_if_present(hud_root, "SettingsButton", SETTINGS_BUTTON)
	_apply_input_filters(hud_root)


static func _lock_if_present(hud_root: Control, node_name: String, rect: Rect2) -> void:
	var control: Control = hud_root.get_node_or_null(node_name) as Control
	_lock_top_left(control, rect)


static func _lock_top_left(control: Control, rect: Rect2) -> void:
	if control == null:
		return
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.position = rect.position
	control.size = rect.size


static func _apply_input_filters(hud_root: Control) -> void:
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ignore_paths: PackedStringArray = PackedStringArray([
		"TurnHolsterDecor",
		"TurnOrderStrip",
		"BottomBarDecor",
		"HpBar",
		"BpBar",
		"NameLabel",
	])
	for path in ignore_paths:
		var node: Control = hud_root.get_node_or_null(path) as Control
		if node != null:
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for path in ["ItemButton", "AttackButton", "FleeButton", "SettingsButton"]:
		var btn: Control = hud_root.get_node_or_null(path) as Control
		if btn != null:
			btn.mouse_filter = Control.MOUSE_FILTER_STOP