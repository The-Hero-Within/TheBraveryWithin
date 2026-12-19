class_name BattleHudLayout
extends RefCounted

## Locked geometry from `Scenes/BattleUI.tscn` on disk (640×360 design coords).
## Update these constants when the scene file changes, then re-run ui_smoke_test.

const TURN_ORDER_PORTRAIT_SIZE: int = 22
const TURN_ORDER_ROW_HEIGHT: float = 30.0

const TURN_HOLSTER_DECOR: Rect2 = Rect2(4, 212, 69, 144)
const TURN_ORDER_STRIP: Rect2 = Rect2(14, 222, 49, 124)
const BOTTOM_BAR_DECOR: Rect2 = Rect2(73, 280, 480, 76)
const PORTRAIT_FRAME: Rect2 = Rect2(85, 288, 48, 48)
const PORTRAIT: Rect2 = Rect2(89, 292, 40, 40)
const HP_BAR: Rect2 = Rect2(85, 338, 104, 9)
const BP_BAR: Rect2 = Rect2(85, 349, 104, 9)
const NAME_LABEL: Rect2 = Rect2(85, 358, 104, 14)
const ITEM_BUTTON: Rect2 = Rect2(197, 288, 120, 40)
const ATTACK_BUTTON: Rect2 = Rect2(197, 330, 120, 40)
const FLEE_BUTTON: Rect2 = Rect2(197, 330, 120, 20)
const INFO_PANEL: Rect2 = Rect2(273, 286, 272, 64)
const INFO_LABEL: Rect2 = Rect2(8, 4, 256, 56)
const SETTINGS_BUTTON: Rect2 = Rect2(620, 4, 16, 16)


static func apply(hud_root: Control) -> void:
	_lock_top_left(hud_root.get_node("TurnHolsterDecor") as Control, TURN_HOLSTER_DECOR)
	_lock_top_left(hud_root.get_node("TurnOrderStrip") as Control, TURN_ORDER_STRIP)
	_lock_top_left(hud_root.get_node("BottomBarDecor") as Control, BOTTOM_BAR_DECOR)
	_lock_top_left(hud_root.get_node("PortraitFrame") as Control, PORTRAIT_FRAME)
	_lock_top_left(hud_root.get_node("Portrait") as Control, PORTRAIT)
	_lock_top_left(hud_root.get_node("HpBar") as Control, HP_BAR)
	_lock_top_left(hud_root.get_node("BpBar") as Control, BP_BAR)
	_lock_top_left(hud_root.get_node("NameLabel") as Control, NAME_LABEL)
	_lock_top_left(hud_root.get_node("ItemButton") as Control, ITEM_BUTTON)
	_lock_top_left(hud_root.get_node("AttackButton") as Control, ATTACK_BUTTON)
	var flee: Control = hud_root.get_node("FleeButton") as Control
	if flee != null:
		_lock_top_left(flee, FLEE_BUTTON)
	var info_panel: Control = hud_root.get_node("InfoPanel") as Control
	_lock_top_left(info_panel, INFO_PANEL)
	_lock_top_left(info_panel.get_node("InfoLabel") as Control, INFO_LABEL)
	_lock_top_left(hud_root.get_node("SettingsButton") as Control, SETTINGS_BUTTON)
	_apply_input_filters(hud_root)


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
		"PortraitFrame",
		"Portrait",
		"HpBar",
		"BpBar",
		"NameLabel",
		"InfoPanel",
		"InfoPanel/InfoLabel",
	])
	for path in ignore_paths:
		var node: Control = hud_root.get_node_or_null(path) as Control
		if node != null:
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for path in ["ItemButton", "AttackButton", "FleeButton", "SettingsButton"]:
		var btn: Control = hud_root.get_node_or_null(path) as Control
		if btn != null:
			btn.mouse_filter = Control.MOUSE_FILTER_STOP