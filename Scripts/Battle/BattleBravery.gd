class_name BattleBravery
extends RefCounted

## Friendly Bravery only. Values stay between 0 and 100.

const MAX_BRAVERY := 100
const MIN_BRAVERY := 0
const TERRIFIED_EXTRA_MIN := 1
const TERRIFIED_EXTRA_MAX := 3

## Set from the encounter when a battle starts.
static var loss_enabled: bool = true


static func is_friendly(actor: BattleActor) -> bool:
	return actor != null and actor.unit_data != null and not actor.is_in_group("battle_enemies")


static func cap_for(actor: BattleActor) -> int:
	if actor == null or actor.unit_data == null:
		return MAX_BRAVERY
	return clampi(actor.unit_data.max_bp, MIN_BRAVERY, MAX_BRAVERY)


static func fill(actor: BattleActor) -> void:
	if not is_friendly(actor):
		return
	actor.current_bp = cap_for(actor)
	_refresh(actor)


static func gain(actor: BattleActor, amount: int, battle_ui: BattleUI = null) -> int:
	if not is_friendly(actor) or amount == 0:
		return 0
	var before: int = actor.current_bp
	actor.current_bp = clampi(actor.current_bp + amount, MIN_BRAVERY, cap_for(actor))
	_refresh(actor, battle_ui)
	return actor.current_bp - before


static func lose(actor: BattleActor, amount: int, battle_ui: BattleUI = null, extra_roll: int = -1) -> int:
	if not loss_enabled or not is_friendly(actor) or amount <= 0:
		return 0
	var loss: int = amount
	if actor.has_status(BattleStatusCatalog.TERRIFIED):
		var extra: int = extra_roll if extra_roll >= 0 else randi_range(TERRIFIED_EXTRA_MIN, TERRIFIED_EXTRA_MAX)
		loss += extra
	var before: int = actor.current_bp
	actor.current_bp = clampi(actor.current_bp - loss, MIN_BRAVERY, cap_for(actor))
	_refresh(actor, battle_ui)
	return before - actor.current_bp


static func _refresh(actor: BattleActor, battle_ui: BattleUI = null) -> void:
	if actor == null:
		return
	actor.refresh_health_bar()
	actor.refresh_rest_pose()
	if battle_ui != null:
		battle_ui.refresh_actor_status(actor)
