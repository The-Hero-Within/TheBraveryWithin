extends Node
class_name BattleCombatApply

## Applies one move as separate hits: accuracy, resistance, then damage.
## Dodge is decided before this, and only by a successful defense minigame.

var battle_logic: BattleLogic
var battle_ui: BattleUI


func setup(logic: BattleLogic, ui: BattleUI) -> void:
	battle_logic = logic
	battle_ui = ui


func apply_move(
	attacker: BattleActor,
	target: BattleActor,
	move: BattleMoveData,
	modifiers: Dictionary,
	inspecting: bool
) -> Dictionary:
	var landed_hit: bool = false
	if attacker == null or target == null or move == null or battle_logic == null:
		return {"landed_hit": false, "any_crit": false}

	var hit_count: int = max(move.hit_count, 1)
	var any_crit: bool = false
	for _hit_index in range(hit_count):
		if target.is_defeated():
			break
		var result: Dictionary = battle_logic.calculate_damage(attacker, target, move, modifiers)
		if result.get("missed", false):
			if battle_ui != null:
				battle_ui.show_damage(target, result)
			BattleBraveryCombat.after_hit(attacker, target, result, battle_ui, -1, move, modifiers)
			await get_tree().create_timer(0.25, false).timeout
			continue

		landed_hit = true
		if result.get("was_crit", false):
			any_crit = true
		var applied_status: bool = BattleStatusApply.try_apply_on_hit(
			target,
			move,
			bool(result.get("status_resisted", false)),
			float(modifiers.get("status_chance_roll", -1.0))
		)

		var damage: int = int(result.get("damage", 0))
		target.current_hp = max(target.current_hp - damage, 0)
		target.play_damage()
		target.refresh_health_bar()
		var combat_sounds: BattleCombatSounds = get_parent().get_node_or_null("BattleCombatSounds") as BattleCombatSounds
		if combat_sounds != null:
			combat_sounds.on_damage(target, damage)
		if battle_ui != null:
			battle_ui.refresh_actor_status(target)
			if inspecting and battle_ui.get_status_actor() == target:
				battle_ui.show_inspect(target)
			battle_ui.show_damage(target, result)
		target.refresh_status_display()
		if applied_status:
			await BattleCombatPopupQueue.show_status_words(
				battle_ui,
				target,
				BattleCombatPopupQueue.applied_status_words(move, result)
			)
			_refresh_speed_order_if_needed(target)
		var passive: Dictionary = BattlePassive.after_hit(
			attacker,
			target,
			result,
			float(modifiers.get("passive_chance_roll", -1.0))
		)
		if bool(passive.get("dazzle", false)):
			var dazzled: BattleActor = passive.get("status_target") as BattleActor
			if dazzled != null:
				await BattleCombatPopupQueue.show_status_words(
					battle_ui,
					dazzled,
					PackedStringArray([BattleStatusCatalog.display_name(BattleDazed.STATUS_ID)])
				)
		BattleBraveryCombat.after_hit(attacker, target, result, battle_ui, -1, move, modifiers)

	return {"landed_hit": landed_hit, "any_crit": any_crit}


func _refresh_speed_order_if_needed(target: BattleActor) -> void:
	if target == null or not target.has_status(BattleSlow.STATUS_ID):
		return
	var battle: BattleController = get_parent() as BattleController
	if battle != null and battle.has_method("refresh_turn_order_after_speed_change"):
		battle.refresh_turn_order_after_speed_change()
