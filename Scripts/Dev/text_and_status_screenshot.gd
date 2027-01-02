extends SceneTree

## Windowed screenshots for default text and status popups — run:
## Godot --path . -s res://Scripts/Dev/text_and_status_screenshot.gd

const MEDIA := "/Users/l3x.music.standard/Library/Application Support/Cursor/AgentStores/cursor_agent_stores/bc-f8c55e3c-10a8-4fd2-bfaf-a99796b6fbef/files/media"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(MEDIA)
	await _shot_main_menu()
	await _shot_battle_shop_and_status()
	print("TEXT_AND_STATUS_SCREENSHOT: OK")
	quit()


func _shot_main_menu() -> void:
	var menu_scene: PackedScene = load("res://Scenes/MainMenu.tscn")
	var menu: Node = menu_scene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame
	var play: BaseButton = menu.get_node_or_null("%PlayButton") as BaseButton
	if play != null:
		play.pressed.emit()
	await process_frame
	await process_frame
	_save_view(MEDIA + "/text-dark-main-menu.png")
	menu.queue_free()
	await process_frame


func _shot_battle_shop_and_status() -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var battle: BattleController = game as BattleController
	battle.start_battle()
	await process_frame
	await process_frame
	var wait_player_turn: int = 0
	while battle.battle_active and battle.current_actor != null and not battle.player_actors.has(battle.current_actor) and wait_player_turn < 90:
		await create_timer(0.15).timeout
		wait_player_turn += 1
	if battle.current_actor != null and battle.current_actor.unit_data != null:
		battle.battle_ui.show_move_buttons(battle.current_actor.unit_data.moves, battle.current_actor)
	await process_frame
	await process_frame
	_save_view(MEDIA + "/text-dark-battle.png")

	var enemy: BattleActor = battle.enemy_actors[0] if battle.enemy_actors.size() > 0 else null
	if enemy != null:
		BattleStatusApply.apply(enemy, "bleeding", 4)
		BattleStatusApply.apply(enemy, "dazed", 4)
		enemy.refresh_status_display()
		await create_timer(0.18).timeout
		_save_view(MEDIA + "/status-popup.png")

	var shop: BattleShopEncounter = game.get_node_or_null("BattleShopEncounter") as BattleShopEncounter
	if shop != null:
		shop.open_shop()
		shop.open_shop_panel()
		await process_frame
		await process_frame
		_save_view(MEDIA + "/text-dark-shop.png")
	game.queue_free()


func _save_view(path: String) -> void:
	var image: Image = root.get_viewport().get_texture().get_image()
	if image == null:
		push_error("Could not capture " + path)
		return
	image.save_png(path)
