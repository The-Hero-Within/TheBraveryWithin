class_name BattleStatusCatalog
extends RefCounted

## Loads authored status resources by id.

const BLEEDING := "bleeding"
const FEELS_SAFE := "feels_safe"
const AFRAID := "afraid"
const TERRIFIED := "terrified"
const BURNING := "burning"
const SLOW := "slow"
const DAZED := "dazed"

const PATHS := {
	BLEEDING: "res://Resources/BattleStatuses/Bleeding.tres",
	FEELS_SAFE: "res://Resources/BattleStatuses/FeelsSafe.tres",
	AFRAID: "res://Resources/BattleStatuses/Afraid.tres",
	TERRIFIED: "res://Resources/BattleStatuses/Terrified.tres",
	BURNING: "res://Resources/BattleStatuses/Burning.tres",
	SLOW: "res://Resources/BattleStatuses/Slow.tres",
	DAZED: "res://Resources/BattleStatuses/Dazed.tres",
}

## Set from the encounter when a battle starts.
static var effects_enabled: bool = true


## True for a status effect the current battle has switched off. Buffs are never blocked.
static func is_blocked(status_id: String) -> bool:
	if effects_enabled:
		return false
	var data: BattleStatusData = get_status(status_id)
	return data != null and data.is_debuff()


static func get_status(status_id: String) -> BattleStatusData:
	var key: String = status_id.strip_edges()
	if key.is_empty() or not PATHS.has(key):
		return null
	return load(str(PATHS[key])) as BattleStatusData


static func display_name(status_id: String) -> String:
	var data: BattleStatusData = get_status(status_id)
	if data != null:
		return data.shown_name()
	if status_id.is_empty():
		return ""
	return status_id.substr(0, 1).to_upper() + status_id.substr(1)
