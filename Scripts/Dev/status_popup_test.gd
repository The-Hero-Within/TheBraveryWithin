extends SceneTree

## Headless status popup test — run:
## Godot --path . --headless -s res://Scripts/Dev/status_popup_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_status_popups(errors)
	_finish(errors)


func _check_status_popups(errors: PackedStringArray) -> void:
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
	if display.has_static_label() or display.get_node_or_null("StatusLabel") != null:
		errors.append("The static status label on the character must be gone")
	if not display.shown_text().contains("Bleeding") or not display.shown_text().contains("Dazed"):
		errors.append("Active statuses must stay listed for inspect and rotation")
	if display.active_popup_text() != "":
		errors.append("A status word must wait for the pop interval before the first popup")

	display.pop_now()
	await process_frame
	var first: String = display.active_popup_text()
	if first != "Bleeding" and first != "Dazed":
		errors.append("The first status popup must show one active status word")
	_check_popup_draw_order(game, battle, enemy, display, "enemy", errors)

	display.pop_now()
	await process_frame
	var second: String = display.active_popup_text()
	if second == first or (second != "Bleeding" and second != "Dazed"):
		errors.append("Several statuses must rotate one word per pop")

	var fade_started: int = Time.get_ticks_msec()
	while display.active_popup_text() != "" and float(Time.get_ticks_msec() - fade_started) / 1000.0 < 1.0:
		await process_frame
	var started: int = Time.get_ticks_msec()
	var saw_interval_pop: bool = false
	while float(Time.get_ticks_msec() - started) / 1000.0 < 2.4:
		if display.active_popup_text() != "":
			saw_interval_pop = true
			break
		await process_frame
	if not saw_interval_pop:
		errors.append("An active status must pop its word within 2.25 seconds")

	enemy.clear_all_statuses()
	await process_frame
	if display.shown_text() != "" or display.active_popup_text() != "":
		errors.append("Status popups must stop when the status ends")

	BattleStatusApply.apply(deputy, "feels_safe", 3)
	deputy.refresh_status_display()
	var deputy_display: BattleStatusDisplay = deputy.get_node_or_null("BattleStatusDisplay") as BattleStatusDisplay
	if deputy_display == null or not deputy_display.shown_text().contains("Feels Safe"):
		errors.append("Buffs such as Feels Safe must use the same status popups")
	else:
		deputy_display.pop_now()
		await process_frame
		if deputy_display.active_popup_text() != "Feels Safe":
			errors.append("Feels Safe must pop out of the character")
		_check_popup_draw_order(game, battle, deputy, deputy_display, "friendly", errors)

	BattleStatusApply.apply(enemy, "bleeding", 2)
	enemy.refresh_status_display()
	enemy.current_hp = 0
	enemy.refresh_health_bar()
	await process_frame
	display = enemy.get_node_or_null("BattleStatusDisplay") as BattleStatusDisplay
	if display != null and (display.shown_text() != "" or display.active_popup_text() != ""):
		errors.append("Status popups must stop when the unit dies")

	game.queue_free()


func _check_popup_draw_order(game: Node, battle: BattleController, actor: BattleActor, display: BattleStatusDisplay, title: String, errors: PackedStringArray) -> void:
	var popup: Label = display.active_popup()
	var layer: CanvasLayer = game.get_node_or_null("BattleStatusPopupLayer") as CanvasLayer
	var battle_ui: CanvasLayer = battle.battle_ui as CanvasLayer
	if popup == null:
		errors.append("The %s status word must pop out of the character" % title)
		return
	if layer == null or popup.get_parent() != layer:
		errors.append("The %s status popup must sit on the shared status popup layer" % title)
		return
	if battle_ui == null or layer.layer <= battle_ui.layer:
		errors.append("The %s status popup must draw in front of every character sprite and name" % title)
	if popup.z_index < 20:
		errors.append("The %s status popup must keep a front draw order through the pop" % title)
	if popup.label_settings == null or popup.label_settings.font_color != Color(0.75, 0.9, 1.0, 1.0):
		errors.append("The %s status popup must keep its status word color" % title)
	var start: Vector2 = actor.get_global_transform_with_canvas().origin
	if popup.position.distance_to(start) > 180.0:
		errors.append("The %s status popup must start at the character" % title)
	var start_y: float = popup.position.y
	var rise_started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - rise_started) / 1000.0 < 0.2:
		await process_frame
		if display.active_popup() == null:
			break
	var risen: Label = display.active_popup()
	if risen == null:
		errors.append("The %s status popup must stay visible while it rises" % title)
	elif risen.position.y >= start_y - 4.0:
		errors.append("The %s status popup must rise clear of the character" % title)
	elif risen.get_parent() != layer or layer.layer <= battle_ui.layer:
		errors.append("The %s status popup must stay in front through the rise" % title)


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("STATUS_POPUP_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("STATUS_POPUP_TEST: " + e)
		quit(1)
