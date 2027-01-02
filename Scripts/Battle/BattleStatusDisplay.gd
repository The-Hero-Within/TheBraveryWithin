extends Node2D
class_name BattleStatusDisplay

## Small squares under a battlefield unit, one per kind of effect it has.
## Hovering one shows what the unit is under.

## In the order they are drawn, left to right.
enum Icon { STATUS, INABILITY, BUFF, IMMUNITY, PASSIVE }

const GROUP := &"battle_status_icons"
const ICON_SIZE := 6.0
const ICON_GAP := 2.0
const EDGE_COLOR := Color("#241611")
const COLORS := {
	Icon.STATUS: Color("#a8382a"),
	Icon.INABILITY: Color("#70458a"),
	Icon.BUFF: Color("#3f6f9c"),
	Icon.IMMUNITY: Color("#5f8a3c"),
	Icon.PASSIVE: Color("#d9a02c"),
}
## Below the Health and Bravery bars.
const BELOW_BARS := 5.0
const UNTIL_REMOVED_TURNS := 99

var _names: PackedStringArray = []
## Icon -> the lines its description box shows. Only icons with something to show are in here.
var _lines: Dictionary = {}


func _ready() -> void:
	add_to_group(GROUP)


func refresh(actor: BattleActor) -> void:
	_names.clear()
	_lines.clear()
	if actor != null and not actor.is_defeated():
		for status in actor.active_statuses:
			var data: BattleStatusData = BattleStatusCatalog.get_status(status)
			if data != null:
				_add(_icon_for(data), data.shown_name(), data.description, actor.status_remaining(status))
		if BattleZeroBravery.is_blocked(actor):
			_add(Icon.INABILITY, BattleZeroBravery.DISPLAY_NAME, BattleZeroBravery.DESCRIPTION, UNTIL_REMOVED_TURNS)
		if actor.speed_bonus_turns > 0:
			_add(Icon.BUFF, BattleItemUse.SUGAR_BUFF_NAME, "Speed is %d higher." % actor.speed_bonus, actor.speed_bonus_turns)
		if actor.unit_data != null:
			for move in actor.unit_data.moves:
				if BattlePassive.is_passive_move(move):
					_add(Icon.PASSIVE, move.display_name, BattlePassive.description_for(move), UNTIL_REMOVED_TURNS)
		if actor.health_bar != null:
			position = actor.health_bar.position + Vector2(0, BELOW_BARS)
	visible = not _lines.is_empty()
	queue_redraw()


func shown_text() -> String:
	return " ".join(_names)


## Empty when that icon is not showing.
func icon_rect(icon: Icon) -> Rect2:
	if not _lines.has(icon):
		return Rect2()
	var shown: Array = Icon.values().filter(func(each: Icon) -> bool: return _lines.has(each))
	var step: float = ICON_SIZE + ICON_GAP
	var left: float = -(shown.size() * step - ICON_GAP) * 0.5
	return Rect2(left + shown.find(icon) * step, 0, ICON_SIZE, ICON_SIZE)


## What is behind the icon at this spot, or nothing.
func hover_text(spot: Vector2) -> String:
	if not is_visible_in_tree():
		return ""
	for icon: Icon in _lines:
		if icon_rect(icon).has_point(spot):
			return "\n".join(_lines[icon])
	return ""


func _icon_for(data: BattleStatusData) -> Icon:
	if not data.blocks.is_empty():
		return Icon.IMMUNITY
	return Icon.BUFF if data.is_buff() else Icon.STATUS


func _add(icon: Icon, title: String, description: String, turns: int) -> void:
	_names.append(title)
	var line: String = title
	if turns < UNTIL_REMOVED_TURNS:
		line += " (%d %s)" % [turns, "turn" if turns == 1 else "turns"]
	if description != "":
		line += ": " + description
	_lines.get_or_add(icon, []).append(line)


func _draw() -> void:
	for icon: Icon in _lines:
		var rect: Rect2 = icon_rect(icon)
		var color: Color = COLORS[icon]
		draw_rect(rect, EDGE_COLOR)
		draw_rect(rect.grow(-1), color)
		draw_rect(Rect2(rect.position + Vector2.ONE, Vector2(2, 1)), color.lightened(0.35))
