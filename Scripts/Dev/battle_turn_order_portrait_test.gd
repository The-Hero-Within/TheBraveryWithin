extends SceneTree

## Headless turn-order portrait color test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_turn_order_portrait_test.gd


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
	await process_frame

	var battle: BattleController = game as BattleController
	if battle == null or battle.battle_ui == null:
		errors.append("Portrait test must keep battle UI")
		_finish(errors)
		return

	battle.start_battle()
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Portrait test must reach a player turn")
		game.queue_free()
		_finish(errors)
		return

	battle.battle_ui.refresh_turn_order(
		BattleTurnOrder.forecast(battle.turn_order, battle.turn_index, battle.battle_ui.turn_order_visible_slots),
		battle.player_actors
	)
	await process_frame

	var strip: Control = battle.battle_ui.get_node_or_null("%TurnOrderStrip") as Control
	if strip == null:
		errors.append("Turn order strip must stay on the battle HUD")
		game.queue_free()
		_finish(errors)
		return
	var saw_portrait: bool = false
	for marker_name in BattleHudLayout.TURN_SLOT_MARKER_NAMES:
		var marker: Control = strip.get_node_or_null(marker_name) as Control
		if marker == null:
			continue
		var portrait: TextureRect = _slot_portrait(marker)
		if portrait == null:
			continue
		saw_portrait = true
		if portrait.texture == null:
			errors.append(marker_name + " portrait must keep its texture")
		if not portrait.modulate.is_equal_approx(Color.WHITE):
			errors.append(marker_name + " portrait must show normal colors")
	if not saw_portrait:
		errors.append("Turn order slots must show portraits")

	var terror_enemy: BattleActor = null
	for enemy in battle.enemy_actors:
		if enemy != null and not enemy.is_defeated():
			terror_enemy = enemy
			break
	if terror_enemy != null:
		BattleTerrorApply.apply_elite(terror_enemy, BattleTerrorApply.QUICK)
		if not BattleTerrorApply.name_color(terror_enemy).is_equal_approx(BattleTerrorApply.MODIFIER_COLORS[BattleTerrorApply.QUICK]):
			errors.append("Terror name colors must stay on the world names")

	battle._set_targeting_fade(true)
	if absf(battle.battle_ui.get_hud_modulate().a - 0.4) > 0.01:
		errors.append("Targeting fade must still dim the battle UI")
	battle._set_targeting_fade(false)

	battle.battle_ui.set_combat_chrome_visible(false, false)
	var settings_btn: CanvasItem = battle.battle_ui.get_node_or_null("%SettingsButton") as CanvasItem
	if settings_btn == null or not settings_btn.visible:
		errors.append("Q hide must still leave Settings visible")
	if strip.visible:
		errors.append("Q hide must still hide turn order")
	battle.battle_ui.set_combat_chrome_visible(true, false)

	game.queue_free()
	_finish(errors)


func _slot_portrait(marker: Control) -> TextureRect:
	if marker == null:
		return null
	for child in marker.get_children():
		if child is TextureRect and not child.is_queued_for_deletion():
			return child as TextureRect
	return null


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor):
			return true
		await process_frame
	return false


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_TURN_ORDER_PORTRAIT_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_TURN_ORDER_PORTRAIT_TEST: " + e)
		quit(1)
