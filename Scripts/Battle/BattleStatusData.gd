extends Resource
class_name BattleStatusData

## Authored status data. Runtime timers live on the actor, not here.

@export var id: String = ""
@export var display_name: String = ""
## "buff" or "debuff"
@export var kind: String = "debuff"
## What the status does, shown when its icon is hovered.
@export var description: String = ""
@export var default_turns: int = 1
@export var tick_damage_min: int = 0
@export var tick_damage_max: int = 0
## Status ids this status prevents from being applied.
@export var blocks: PackedStringArray = []


func is_debuff() -> bool:
	return kind.strip_edges() == "debuff"


func is_buff() -> bool:
	return kind.strip_edges() == "buff"


func has_tick_damage() -> bool:
	return tick_damage_max > 0 or tick_damage_min > 0


func shown_name() -> String:
	if display_name.strip_edges() != "":
		return display_name
	if id.is_empty():
		return ""
	return id.substr(0, 1).to_upper() + id.substr(1)
