extends SceneTree

## Headless UI smoke test — run:
## Godot --path . --headless -s res://Scripts/Dev/ui_smoke_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []

	var menu_scene: PackedScene = load("res://Scenes/MainMenu.tscn")
	if menu_scene == null:
		errors.append("Failed to load MainMenu.tscn")
	else:
		var menu: Node = menu_scene.instantiate()
		root.add_child(menu)
		if menu.get_node_or_null("%PlayButton") == null:
			errors.append("MainMenu missing %PlayButton")
		if menu.get_node_or_null("%ArcadeButton") != null:
			errors.append("MainMenu should not expose %ArcadeButton")
		menu.queue_free()

	var battle_ui_scene: PackedScene = load("res://Scenes/BattleUI.tscn")
	if battle_ui_scene == null:
		errors.append("Failed to load BattleUI.tscn")
	else:
		var ui: BattleUI = battle_ui_scene.instantiate() as BattleUI
		root.add_child(ui)
		await process_frame
		ui.show_main_menu()
		if not ui.get_node("HudRoot/BottomHud/ActionPanel").visible:
			errors.append("BattleUI action panel not visible after show_main_menu")
		var item_btn: TextureButton = ui.get_node(
			"HudRoot/BottomHud/ActionPanel/ActionBox/ItemButton"
		) as TextureButton
		if item_btn.custom_minimum_size.y < 1.0:
			errors.append("BattleUI ItemButton has no minimum size")
		ui.queue_free()

	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
	else:
		var game: Node = game_scene.instantiate()
		root.add_child(game)
		await process_frame
		var bc: BattleController = game as BattleController
		if bc == null:
			errors.append("game.tscn root is not BattleController")
		elif bc.battle_ui == null:
			errors.append("BattleController missing battle_ui")
		game.queue_free()

	if errors.is_empty():
		print("UI_SMOKE_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("UI_SMOKE_TEST: " + e)
		quit(1)