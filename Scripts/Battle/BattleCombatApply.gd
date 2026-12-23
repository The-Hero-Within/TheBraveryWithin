extends Node
class_name BattleCombatApply

## Applies one move as separate hits: accuracy/dodge, resistance, damage, then Save.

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
			await get_tree().create_timer(0.25).timeout
			continue

		if _save_dodges_killing_hit(target, int(result.get("damage", 0))):
			if battle_ui != null:
				battle_ui.show_message(target.get_display_name() + " dodged!")
				battle_ui.show_damage(target, {"missed": true, "dodged": true})
			await get_tree().create_timer(0.25).timeout
			continue

		landed_hit = true
		if result.get("was_crit", false):
			any_crit = true
		var applied_status: bool = false
		if move.on_hit_apply_status != "" and not result.get("status_resisted", false):
			target.apply_status(move.on_hit_apply_status)
			applied_status = true

		var damage: int = int(result.get("damage", 0))
		target.current_hp = max(target.current_hp - damage, 0)
		target.refresh_health_bar()
		var combat_sounds: BattleCombatSounds = get_parent().get_node_or_null("BattleCombatSounds") as BattleCombatSounds
		if combat_sounds != null:
			combat_sounds.on_damage(target, damage)
		if battle_ui != null:
			battle_ui.refresh_actor_status(target)
			if inspecting and battle_ui.get_status_actor() == target:
				battle_ui.show_inspect(target)
			battle_ui.show_damage(target, result)
		if applied_status:
			await BattleCombatPopupQueue.show_status_words(
				battle_ui,
				target,
				BattleCombatPopupQueue.applied_status_words(move, result)
			)

	return {"landed_hit": landed_hit, "any_crit": any_crit}


func _save_dodges_killing_hit(target: BattleActor, damage: int) -> bool:
	if target == null or battle_logic == null:
		return false
	if target.current_hp - damage > 0:
		return false
	return randf() < battle_logic.save_chance(target)
