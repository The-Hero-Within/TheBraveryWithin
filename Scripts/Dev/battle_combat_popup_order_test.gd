extends SceneTree

## Headless combat popup order test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_combat_popup_order_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_gold_waits_after_damage(errors)
	_finish(errors)


func _check_gold_waits_after_damage(errors: PackedStringArray) -> void:
	var setup: Dictionary = await _start_battle()
	if setup.is_empty():
		errors.append("Popup order test must start a battle")
		return
	var battle: BattleController = setup["battle"]
	var enemy: BattleActor = setup["enemy"]
	var game: Node = setup["game"]
	battle.battle_ui.show_damage(enemy, {"damage": 4, "missed": false, "dodged": false, "was_crit": false, "was_weak": false})
	if _has_floater(enemy, "+2 Gold"):
		errors.append("Gold must not appear on top of damage")
	var started: int = Time.get_ticks_msec()
	await BattleCombatPopupQueue.show_gold_after_hit(battle.battle_ui, enemy, 2)
	var waited: float = float(Time.get_ticks_msec() - started) / 1000.0
	if waited < 0.18:
		errors.append("Gold must wait 0.2 seconds after damage when no status is applied")
	if not _has_floater(enemy, "4"):
		errors.append("Damage must show first")
	if not _has_floater(enemy, "+2 Gold"):
		errors.append("Gold must show after the damage wait")
	game.queue_free()


func _start_battle() -> Dictionary:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		return {}
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var battle: BattleController = game as BattleController
	if battle == null:
		game.queue_free()
		return {}
	battle.start_battle()
	await process_frame
	await process_frame
	var enemy: BattleActor = null
	for actor in battle.enemy_actors:
		if actor != null and not actor.is_defeated():
			enemy = actor
			break
	if enemy == null:
		game.queue_free()
		return {}
	return {"game": game, "battle": battle, "enemy": enemy}


func _has_floater(actor: BattleActor, text: String) -> bool:
	if actor == null:
		return false
	for child in actor.get_children():
		if child is Label and (child as Label).text == text:
			return true
	return false


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_COMBAT_POPUP_ORDER_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_COMBAT_POPUP_ORDER_TEST: " + e)
		quit(1)
