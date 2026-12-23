class_name BattleHudLayout
extends RefCounted

## Locked geometry from `Scenes/BattleUI.tscn` on disk (960×540 viewport).
## Update when Bryson saves layout changes in the editor.
## Node scale (e.g. TurnHolsterDecor, AttackButton, ItemButton, SettingsButton 2×) stays from the scene; locks set position + size only.

const TURN_SLOT_MARKER_NAMES: Array[String] = ["TurnPlayer", "NextTurn", "LastTurn"]

const TURN_HOLSTER_DECOR: Rect2 = Rect2(0, 0, 69, 144)
const TURN_ORDER_STRIP: Rect2 = Rect2(0, 10, 70, 308)
const TURN_PLAYER: Rect2 = Rect2(46, 36, 44, 42)
const NEXT_TURN: Rect2 = Rect2(30, 124, 30, 30)
const LAST_TURN: Rect2 = Rect2(10, 196, 30, 30)
const PORTRAIT: Rect2 = Rect2(56, 409, 44, 42)
const DESCRIPTION_LABEL: Rect2 = Rect2(287, 418, 658, 109)
const HP_BAR: Rect2 = Rect2(8, 467, 140, 15)
const HP_VALUE_LABEL: Rect2 = Rect2(8, 468, 140, 13)
const BP_BAR: Rect2 = Rect2(8, 484, 140, 14)
const BP_VALUE_LABEL: Rect2 = Rect2(8, 484, 140, 14)
const TYPE_LABEL: Rect2 = Rect2(8, 484, 140, 14)
const BOTTOM_BAR_DECOR: Rect2 = Rect2(0, 388, 960, 152)
const NAME_LABEL: Rect2 = Rect2(8, 511, 142, 27)
const NAME_LABEL_FONT_SIZE: int = 12
const ITEM_BUTTON: Rect2 = Rect2(156, 485, 58, 23)
const ATTACK_BUTTON: Rect2 = Rect2(156, 440, 58, 23)
const FLEE_BUTTON: Rect2 = Rect2(197, 510, 120, 20)
const SETTINGS_BUTTON: Rect2 = Rect2(909, 14, 16, 16)


static func apply(hud_root: Control) -> void:
	_lock_if_present(hud_root, "TurnHolsterDecor", TURN_HOLSTER_DECOR)
	_lock_if_present(hud_root, "TurnOrderStrip", TURN_ORDER_STRIP)
	var strip: Control = hud_root.get_node_or_null("TurnOrderStrip") as Control
	if strip != null:
		_lock_if_present(strip, "TurnPlayer", TURN_PLAYER)
		_lock_if_present(strip, "NextTurn", NEXT_TURN)
		_lock_if_present(strip, "LastTurn", LAST_TURN)
	_lock_if_present(hud_root, "Portrait", PORTRAIT)
	_lock_if_present(hud_root, "DescriptionLabel", DESCRIPTION_LABEL)
	_lock_if_present(hud_root, "MoveList", DESCRIPTION_LABEL)
	_lock_if_present(hud_root, "ItemList", DESCRIPTION_LABEL)
	_lock_if_present(hud_root, "ShopList", DESCRIPTION_LABEL)
	_lock_if_present(hud_root, "BottomBarDecor", BOTTOM_BAR_DECOR)
	_lock_if_present(hud_root, "HpBar", HP_BAR)
	_lock_if_present(hud_root, "HpValueLabel", HP_VALUE_LABEL)
	_lock_if_present(hud_root, "BpBar", BP_BAR)
	_lock_if_present(hud_root, "BpValueLabel", BP_VALUE_LABEL)
	_lock_if_present(hud_root, "TypeLabel", TYPE_LABEL)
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
		"DescriptionLabel",
		"Portrait",
		"BottomBarDecor",
		"HpBar",
		"HpValueLabel",
		"BpBar",
		"BpValueLabel",
		"TypeLabel",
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