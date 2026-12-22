extends SceneTree

## Headless combat Type visibility test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_combat_type_hidden_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		_finish(errors)
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	var bc: BattleController = game as BattleController
	if bc == null or bc.battle_ui == null:
		errors.append("game.tscn root must stay BattleController with BattleUI")
		_finish(errors)
		return

	bc.start_battle()
	var started: int = Time.get_ticks_msec()
	while bc.battle_active and float(Time.get_ticks_msec() - started) / 1000.0 < 15.0:
		if bc.current_actor != null and bc.player_actors.has(bc.current_actor) and bc.menu_mode != "busy":
			break
		await process_frame
	if bc.current_actor == null or not bc.player_actors.has(bc.current_actor):
		errors.append("Type visibility test must reach a player turn")
		_finish(errors)
		return

	var desc_label: Label = bc.battle_ui.get_node("%DescriptionLabel") as Label
	var combat_text: String = desc_label.text if desc_label != null else ""
	if desc_label == null or combat_text.contains("Type:"):
		errors.append("Combat description must hide Type during normal combat")
	if bc.current_actor != null and not combat_text.contains(bc.current_actor.get_display_name()):
		errors.append("Combat description must still name the current unit")
	if not combat_text.contains("Choose an action."):
		errors.append("Combat description must still ask to choose an action")

	var enemy: BattleActor = bc.enemy_actors[0] if bc.enemy_actors.size() > 0 else null
	if enemy == null:
		errors.append("Type visibility test must have an enemy to inspect")
		_finish(errors)
		return
	bc.battle_ui.show_inspect(enemy)
	var inspect_text: String = desc_label.text if desc_label != null else ""
	if desc_label == null or not inspect_text.contains(BattleUnitTypes.type_display(enemy)):
		errors.append("Clicked unit description must still show Type")
	if not inspect_text.contains("Fear: ---"):
		errors.append("Clicked unit description must keep the other stat fields")

	bc.battle_ui.show_inspect(bc.current_actor)
	inspect_text = desc_label.text if desc_label != null else ""
	if desc_label == null or not inspect_text.contains(BattleUnitTypes.type_display(bc.current_actor)):
		errors.append("Clicked friendly description must still show Type")

	game.queue_free()
	_finish(errors)


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_COMBAT_TYPE_HIDDEN_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_COMBAT_TYPE_HIDDEN_TEST: " + e)
		quit(1)
