extends SceneTree

## Headless status icon test — run:
## Godot --path . --headless -s res://Scripts/Dev/status_popup_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_status_icons(errors)
	_finish(errors)


func _check_status_icons(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		_finish(errors)
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var battle: BattleController = game as BattleController
	if battle == null:
		errors.append("game.tscn root must stay BattleController")
		game.queue_free()
		return
	battle.start_battle()
	await process_frame
	await process_frame
	var enemy: BattleActor = battle.enemy_actors[0] if battle.enemy_actors.size() > 0 else null
	var deputy: BattleActor = game.get_node_or_null("Deputy") as BattleActor
	if enemy == null or deputy == null:
		errors.append("Status popup test must find an enemy and Deputy")
		game.queue_free()
		return

	BattleStatusApply.apply(enemy, "bleeding", 3)
	BattleStatusApply.apply(enemy, "dazed", 3)
	enemy.refresh_status_display()
	var display: BattleStatusDisplay = enemy.get_node_or_null("BattleStatusDisplay") as BattleStatusDisplay
	if display == null:
		errors.append("A unit with a status must keep BattleStatusDisplay")
		game.queue_free()
		return
	var red: Rect2 = display.icon_rect(BattleStatusDisplay.Icon.STATUS)
	if display.position.y <= enemy.health_bar.position.y:
		errors.append("Status icons must sit under the unit's bars")
	_expect_only(errors, display, BattleStatusDisplay.Icon.STATUS, "Bleeding (3 turns): Loses 3-7 Health each turn.\nDazed (3 turns): 15% less likely to hit.")
	if display.hover_text(Vector2(0, -30)) != "":
		errors.append("Nothing must show away from the icons")
	for child in enemy.get_children():
		if child is Label:
			errors.append("Status words must not float over the unit")

	enemy.clear_all_statuses()
	if display.visible or display.hover_text(red.get_center()) != "":
		errors.append("Icons must go when the status ends")

	BattleStatusApply.apply(deputy, "feels_safe", 3)
	var deputy_display: BattleStatusDisplay = deputy.get_node("BattleStatusDisplay")
	_expect_only(errors, deputy_display, BattleStatusDisplay.Icon.IMMUNITY, "Feels Safe (3 turns): Can't become Afraid.")
	deputy.clear_all_statuses()
	deputy.apply_speed_bonus(7, 3)
	_expect_only(errors, deputy_display, BattleStatusDisplay.Icon.BUFF, "Sugar Rush (3 turns): Speed is 7 higher.")
	for turn in 4:
		deputy.tick_speed_bonus()
		BattleStatusTick.start_of_turn(deputy)
	if deputy_display.visible:
		errors.append("The buff icon must go when the speed boost ends")

	BattleBravery.lose(deputy, 100)
	_expect_only(errors, deputy_display, BattleStatusDisplay.Icon.INABILITY, "Too Afraid: Can't use attacks or skills at 0 Bravery.")
	BattleBravery.gain(deputy, 1)
	if deputy_display.visible:
		errors.append("Too Afraid must end once the unit has Bravery")

	var missy: BattleActor = game.get_node("Missy")
	missy.refresh_status_display()
	_expect_only(errors, missy.get_node("BattleStatusDisplay"), BattleStatusDisplay.Icon.PASSIVE, "Dazzle (Passive): " + BattleDazzle.DESCRIPTION)
	BattleStatusApply.apply(missy, "bleeding", 2)
	BattleBravery.lose(missy, 100)
	BattleStatusApply.apply(missy, "feels_safe", 2)
	missy.apply_speed_bonus(7, 3)
	var right_edge: float = -INF
	for icon in BattleStatusDisplay.Icon.values():
		var rect: Rect2 = missy.get_node("BattleStatusDisplay").icon_rect(icon)
		if not rect.has_area() or rect.position.x < right_edge:
			errors.append("All five icons must sit side by side")
		right_edge = rect.end.x

	BattleStatusApply.apply(enemy, "bleeding", 2)
	enemy.current_hp = 0
	enemy.refresh_health_bar()
	if display.visible:
		errors.append("Icons must go when the unit dies")

	game.queue_free()


func _expect_only(errors: PackedStringArray, display: BattleStatusDisplay, wanted: BattleStatusDisplay.Icon, words: String) -> void:
	for icon in BattleStatusDisplay.Icon.values():
		if display.icon_rect(icon).has_area() != (icon == wanted):
			errors.append("Only the %s icon must show for: %s" % [BattleStatusDisplay.Icon.keys()[wanted], words])
	var shown: String = display.hover_text(display.icon_rect(wanted).get_center())
	if shown != words:
		errors.append("Expected \"%s\", got \"%s\"" % [words, shown])


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("STATUS_POPUP_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("STATUS_POPUP_TEST: " + e)
		quit(1)
