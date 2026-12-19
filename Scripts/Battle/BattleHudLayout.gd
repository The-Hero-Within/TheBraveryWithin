class_name BattleHudLayout
extends RefCounted

## Locked geometry from `Scenes/BattleUI.tscn` on disk (960×540 viewport).
## Margins preserved from Bryson's 640×360 layout: top-left / top-right / bottom anchors.

const TURN_SLOT_MARKER_NAMES: Array[String] = ["TurnPlayer", "NextTurn", "LastTurn"]

const TURN_HOLSTER_DECOR: Rect2 = Rect2(0, 0, 69, 144)
const TURN_ORDER_STRIP: Rect2 = Rect2(0, 10, 49, 124)
const TURN_PLAYER: Rect2 = Rect2(23, 13, 22, 21)
const NEXT_TURN: Rect2 = Rect2(15, 57, 15, 15)
const LAST_TURN: Rect2 = Rect2(5, 93, 15, 15)
const BOTTOM_BAR_DECOR: Rect2 = Rect2(-1, 433, 961, 107)
const HP_BAR: Rect2 = Rect2(4, 489, 94, 9)
const BP_BAR: Rect2 = Rect2(4, 502, 94, 9)
const NAME_LABEL: Rect2 = Rect2(0, 520, 104, 14)
const ITEM_BUTTON: Rect2 = Rect2(103, 502, 79, 34)
const ATTACK_BUTTON: Rect2 = Rect2(103, 473, 78, 31)
const FLEE_BUTTON: Rect2 = Rect2(197, 510, 120, 20)
const SETTINGS_BUTTON: Rect2 = Rect2(928, 13, 16, 16)


static func apply(hud_root: Control) -> void:
	_lock_if_present(hud_root, "TurnHolsterDecor", TURN_HOLSTER_DECOR)
	_lock_if_present(hud_root, "TurnOrderStrip", TURN_ORDER_STRIP)
	var strip: Control = hud_root.get_node_or_null("TurnOrderStrip") as Control
	if strip != null:
		_lock_if_present(strip, "TurnPlayer", TURN_PLAYER)
		_lock_if_present(strip, "NextTurn", NEXT_TURN)
		_lock_if_present(strip, "LastTurn", LAST_TURN)
	_lock_if_present(hud_root, "BottomBarDecor", BOTTOM_BAR_DECOR)
	_lock_if_present(hud_root, "HpBar", HP_BAR)
	_lock_if_present(hud_root, "BpBar", BP_BAR)
	_lock_if_present(hud_root, "NameLabel", NAME_LABEL)
	_lock_if_present(hud_root, "ItemButton", ITEM_BUTTON)
	_lock_if_present(hud_root, "AttackButton", ATTACK_BUTTON)
	_lock_if_present(hud_root, "FleeButton", FLEE_BUTTON)
	_lock_if_present(hud_root, "SettingsButton", SETTINGS_BUTTON)
	_apply_input_filters(hud_root)


static func turn_slot_marker_name(slot_index: int) -> String:
	if slot_index < 0 or slot_index >= TURN_SLOT_MARKER_NAMES.size():
		return ""
	return TURN_SLOT_MARKER_NAMES[slot_index]


static func _lock_if_present(parent: Node, node_name: String, rect: Rect2) -> void:
	var control: Control = parent.get_node_or_null(node_name) as Control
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
		"TurnOrderStrip/TurnPlayer",
		"TurnOrderStrip/NextTurn",
		"TurnOrderStrip/LastTurn",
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