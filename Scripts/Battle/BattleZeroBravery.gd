class_name BattleZeroBravery
extends RefCounted

## At 0 Bravery a friendly unit can only use items.

const DISPLAY_NAME := "Too Afraid"
const DESCRIPTION := "Can't use attacks or skills at 0 Bravery."
const LINES: PackedStringArray = ["Too afraid to move", "Scared still"]


static func is_blocked(actor: BattleActor) -> bool:
	return BattleBravery.is_friendly(actor) and actor.current_bp <= 0


static func refuse_line(forced_index: int = -1) -> String:
	var index: int = forced_index if forced_index >= 0 else randi() % LINES.size()
	return LINES[clampi(index, 0, LINES.size() - 1)]
