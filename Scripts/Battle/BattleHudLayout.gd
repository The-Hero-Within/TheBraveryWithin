class_name BattleHudLayout
extends RefCounted

## Locked geometry for `Scenes/BattleUI.tscn` (960×540 viewport).
## Node scale stays from the scene; locks set position + size only.

const TURN_SLOT_MARKER_NAMES: Array[String] = ["TurnPlayer", "NextTurn", "LastTurn"]

## Every piece sits on the 480x270 art grid at 2x scale. Position is in screen pixels, size in art pixels.
const TURN_HOLSTER_DECOR: Rect2 = Rect2(6, 6, 30, 90)
const TURN_ORDER_STRIP: Rect2 = Rect2(6, 6, 30, 90)
const TURN_PLAYER: Rect2 = Rect2(5, 7, 20, 20)
const NEXT_TURN: Rect2 = Rect2(5, 35, 20, 20)
const LAST_TURN: Rect2 = Rect2(5, 63, 20, 20)
## The quarter-circle corner: base art, both arc bars and both ring buttons share this rect.
const CORNER: Rect2 = Rect2(0, 324, 108, 108)
## Attack and Items scale about the screen's bottom-left corner when they tuck away, so they pivot there.
const ATTACK_BUTTON: Rect2 = Rect2(0, 432, 108, 108)
const ITEM_BUTTON: Rect2 = Rect2(0, 432, 108, 108)
const PORTRAIT_CLIP: Rect2 = Rect2(10, 436, 28, 28)
const PORTRAIT_DIAMETER: float = 28.0
## Arc radii in art pixels from the screen's bottom-left corner.
const BP_ARC: Vector2 = Vector2(62, 68)
const HP_ARC: Vector2 = Vector2(70, 78)
const DESCRIPTION_LABEL: Rect2 = Rect2(240, 10, 240, 24)
const MOVE_LIST: Rect2 = Rect2(188, 318, 170, 107)
## The shop list keeps 1x text, so its size is in screen pixels.
const SHOP_LIST: Rect2 = Rect2(260, 412, 440, 112)
## Two lines, so a long name like FARMER'S BOY fits inside the corner.
const NAME_LABEL: Rect2 = Rect2(2, 500, 57, 20)
const NAME_LABEL_FONT_SIZE: int = 8
const FLEE_BUTTON: Rect2 = Rect2(224, 498, 58, 17)
const SETTINGS_BUTTON: Rect2 = Rect2(909, 14, 16, 16)


static func apply(hud_root: Control) -> void:
	_lock_if_present(hud_root, "TurnHolsterDecor", TURN_HOLSTER_DECOR)
	_lock_if_present(hud_root, "TurnOrderStrip", TURN_ORDER_STRIP)
	var strip: Control = hud_root.get_node_or_null("TurnOrderStrip") as Control
	if strip != null:
		_lock_if_present(strip, "TurnPlayer", TURN_PLAYER)
		_lock_if_present(strip, "NextTurn", NEXT_TURN)
		_lock_if_present(strip, "LastTurn", LAST_TURN)
	_lock_if_present(hud_root, "PortraitClip", PORTRAIT_CLIP)
	_lock_if_present(hud_root, "DescriptionLabel", DESCRIPTION_LABEL)
	_lock_if_present(hud_root, "MoveList", MOVE_LIST)
	_lock_if_present(hud_root, "ShopList", SHOP_LIST)
	for corner_piece in ["BottomBarDecor", "HpBar", "BpBar"]:
		_lock_if_present(hud_root, corner_piece, CORNER)
	_lock_if_present(hud_root, "AttackButton", ATTACK_BUTTON)
	_lock_if_present(hud_root, "ItemButton", ITEM_BUTTON)
	_lock_if_present(hud_root, "NameLabel", NAME_LABEL)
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
		"PortraitClip",
		"PortraitClip/Portrait",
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