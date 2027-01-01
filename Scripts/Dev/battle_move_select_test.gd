extends SceneTree

## Headless move-selection test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_move_select_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_description_list(errors)
	await _check_battle_selection(errors)
	if errors.is_empty():
		print("battle_move_select_test: PASS")
		quit(0)
		return
	for error in errors:
		push_error(error)
	print("battle_move_select_test: FAIL")
	quit(1)


func _check_description_list(errors: PackedStringArray) -> void:
	var battle_ui_scene: PackedScene = load("res://Scenes/BattleUI.tscn")
	if battle_ui_scene == null:
		errors.append("Failed to load BattleUI.tscn")
		return
	var ui: BattleUI = battle_ui_scene.instantiate() as BattleUI
	root.add_child(ui)
	await process_frame
	ui.set_battle_hud_visible(true)
	ui.show_main_menu()
	var attack_btn: TextureButton = ui.get_node("%AttackButton") as TextureButton
	var item_btn: TextureButton = ui.get_node("%ItemButton") as TextureButton
	var desc_label: Label = ui.get_node("%DescriptionLabel") as Label
	var move_list: Control = ui.get_node_or_null("HudRoot/MoveList") as Control
	if attack_btn == null or item_btn == null or desc_label == null:
		errors.append("BattleUI must keep Attack, Items, and the description box")
		ui.queue_free()
		return
	if attack_btn.position.distance_to(BattleHudLayout.ATTACK_BUTTON.position) > 0.5:
		errors.append("Attack must stay at its saved HUD position")
	if item_btn.position.distance_to(BattleHudLayout.ITEM_BUTTON.position) > 0.5:
		errors.append("Items must stay at its saved HUD position")
	if desc_label.position.distance_to(BattleHudLayout.DESCRIPTION_LABEL.position) > 0.5:
		errors.append("Description box must stay at its saved HUD position")
	if move_list == null:
		errors.append("BattleUI must create a description-box move list")
		ui.queue_free()
		return
	if move_list.position.distance_to(BattleHudLayout.DESCRIPTION_LABEL.position) > 0.5:
		errors.append("Move list must sit inside the saved description box")
	var shoot := BattleMoveData.new()
	shoot.display_name = "Shoot"
	var quickdraw := BattleMoveData.new()
	quickdraw.display_name = "Quick Draw"
	var chosen: Array[BattleMoveData] = []
	ui.move_chosen.connect(func(move: BattleMoveData) -> void:
		chosen.append(move)
	)
	var moves: Array[BattleMoveData] = [shoot, quickdraw]
	ui.show_move_buttons(moves)
	await process_frame
	if not attack_btn.visible or attack_btn.disabled:
		errors.append("Attack must stay available after opening moves")
	if not item_btn.visible:
		errors.append("Items must stay visible after opening moves")
	if item_btn.disabled:
		errors.append("Items must stay available after opening moves")
	var listed: PackedStringArray = ui.listed_move_texts()
	if listed.size() != 2 or listed[0] != "1. Shoot" or listed[1] != "2. Quick Draw":
		errors.append("Attack must list available moves as numbered names only")
	if desc_label.text.contains("Dmg") or desc_label.text.contains("CD") or desc_label.text.contains("Choose an attack"):
		errors.append("Ready moves must show names only")
	var second_line: Label = ui.get_node_or_null("HudRoot/MoveList/MoveLines/MoveLine2") as Label
	if second_line == null:
		errors.append("Listed moves must be clickable description-box lines")
	else:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		second_line.gui_input.emit(click)
		await process_frame
	if chosen.size() != 1 or chosen[0] != quickdraw:
		errors.append("Clicking a listed move must select that move")
	var cooled := BattleMoveData.new()
	cooled.display_name = "From The Hip"
	cooled.cooldown = 1
	var holder := BattleActor.new()
	holder.start_move_cooldown(cooled, true)
	holder.tick_cooldowns()
	ui.show_move_buttons([shoot, cooled], holder)
	await process_frame
	var cooled_listed: PackedStringArray = ui.listed_move_texts()
	if cooled_listed.size() != 2 or cooled_listed[1] != "2. From The Hip  CD 1":
		errors.append("A move on cooldown must stay listed with its remaining turns")
	var ready_line: Label = ui.get_node_or_null("HudRoot/MoveList/MoveLines/MoveLine1") as Label
	var cooled_line: Label = ui.get_node_or_null("HudRoot/MoveList/MoveLines/MoveLine2") as Label
	if ready_line == null or ready_line.label_settings == null or not ready_line.label_settings.font_color.is_equal_approx(Color("#b4947d")):
		errors.append("A ready move must use fill #b4947d")
	elif not ready_line.modulate.is_equal_approx(Color(0.62, 0.62, 0.62, 1.0)):
		errors.append("A ready move must use the old cooldown grey modulate 0.62")
	elif desc_label.label_settings == null or not desc_label.label_settings.font_color.is_equal_approx(Color("#b4947d")):
		errors.append("The description box must use the same fill as ready moves")
	elif not desc_label.modulate.is_equal_approx(Color(0.62, 0.62, 0.62, 1.0)):
		errors.append("The description box must use the same grey modulate as ready moves")
	elif ready_line.label_settings.shadow_color != Color("#594235") or ready_line.label_settings.outline_size != 0:
		errors.append("A ready move must keep shadow #594235 and outline 0")
	if cooled_line == null or cooled_line.label_settings == null or not cooled_line.label_settings.font_color.is_equal_approx(Color("#b4947d")):
		errors.append("A move on cooldown must use fill #b4947d")
	elif not cooled_line.modulate.is_equal_approx(Color.WHITE):
		errors.append("A move on cooldown must not keep the grey modulate")
	elif cooled_line.label_settings.shadow_color != Color("#594235") or cooled_line.label_settings.outline_size != 0:
		errors.append("A cooldown move must keep shadow #594235 and outline 0")
	chosen.clear()
	ui.click_listed_move(1)
	await process_frame
	if not chosen.is_empty():
		errors.append("A move on cooldown must not be chosen")
	holder.free()
	ui.queue_free()


func _check_battle_selection(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	var bc: BattleController = game as BattleController
	if bc == null or bc.battle_ui == null:
		errors.append("game.tscn root must stay BattleController with BattleUI")
		game.queue_free()
		return
	bc.start_battle()
	var wait_player_turn: int = 0
	while bc.battle_active and bc.current_actor != null and not bc.player_actors.has(bc.current_actor) and wait_player_turn < 90:
		await create_timer(0.15).timeout
		wait_player_turn += 1
	if bc.current_actor == null or not bc.player_actors.has(bc.current_actor):
		errors.append("Move selection test must reach a player turn")
		game.queue_free()
		return
	var attack_btn: BaseButton = bc.battle_ui.get_node("%AttackButton") as BaseButton
	var item_btn: BaseButton = bc.battle_ui.get_node("%ItemButton") as BaseButton
	var desc_label: Label = bc.battle_ui.get_node("%DescriptionLabel") as Label
	if attack_btn == null or item_btn == null or desc_label == null:
		errors.append("Battle HUD must keep Attack, Items, and the description box")
		game.queue_free()
		return
	attack_btn.pressed.emit()
	await process_frame
	if bc.menu_mode != "moves":
		errors.append("Attack must open the current character's move list")
	if not attack_btn.visible or not item_btn.visible:
		errors.append("Attack and Items must stay visible while moves are listed")
	if attack_btn.position.distance_to(Vector2(156, 440)) > 0.5:
		errors.append("Attack must stay at saved (156, 440) after opening moves")
	if item_btn.position.distance_to(Vector2(156, 485)) > 0.5:
		errors.append("Items must stay at saved (156, 485) after opening moves")
	var expected_name: String = ""
	if bc.current_actor != null and bc.current_actor.unit_data != null and not bc.current_actor.unit_data.moves.is_empty():
		var first_move: BattleMoveData = bc.current_actor.unit_data.moves[0]
		if first_move != null:
			expected_name = first_move.display_name
	var listed: PackedStringArray = bc.battle_ui.listed_move_texts()
	if expected_name.is_empty() or listed.is_empty() or listed[0] != "1. " + expected_name:
		errors.append("Attack must list the current character's moves as numbered names")
	if desc_label.position.distance_to(Vector2(287, 418)) > 0.5:
		errors.append("Description box must stay at saved (287, 418)")
	item_btn.pressed.emit()
	await process_frame
	var listed_items: PackedStringArray = bc.battle_ui.listed_item_texts()
	if listed_items.size() != 1 or listed_items[0] != "No Items Available":
		errors.append("Items must open the items list in the description box")
	attack_btn.pressed.emit()
	await process_frame
	if bc.menu_mode != "moves":
		errors.append("Attack must reopen the move list after Items")
	bc.battle_ui.click_listed_move(0)
	await process_frame
	if bc.menu_mode != "targeting":
		errors.append("Clicking a listed move must continue into target selection")
	if bc.selected_move == null or bc.selected_move.display_name != expected_name:
		errors.append("Clicked listed move must become the selected move")
	if desc_label == null or desc_label.text != "Select a target.":
		errors.append("Target selection must still ask to select a target")
	game.queue_free()
