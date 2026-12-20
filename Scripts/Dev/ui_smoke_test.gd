extends SceneTree

## Headless UI smoke test — run:
## Godot --path . --headless -s res://Scripts/Dev/ui_smoke_test.gd

const _LAYOUT = preload("res://Scripts/UI/UILayoutConstants.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []

	if _LAYOUT.DESIGN_SIZE != Vector2(640, 360):
		errors.append("UILayoutConstants DESIGN_SIZE not 640x360")

	var menu_scene: PackedScene = load("res://Scenes/MainMenu.tscn")
	if menu_scene == null:
		errors.append("Failed to load MainMenu.tscn")
	else:
		var menu: Node = menu_scene.instantiate()
		root.add_child(menu)
		await process_frame
		var play_btn: BaseButton = menu.get_node("%PlayButton") as BaseButton
		var arcade_btn: BaseButton = menu.get_node("%ArcadeButton") as BaseButton
		if play_btn == null or arcade_btn == null:
			errors.append("MainMenu missing Play or Arcade button")
		elif not play_btn.disabled:
			errors.append("MainMenu PLAY must be disabled (campaign stub)")
		menu.queue_free()

	var battle_ui_scene: PackedScene = load("res://Scenes/BattleUI.tscn")
	if battle_ui_scene == null:
		errors.append("Failed to load BattleUI.tscn")
	else:
		var ui: BattleUI = battle_ui_scene.instantiate() as BattleUI
		root.add_child(ui)
		await process_frame
		if ui.is_battle_hud_visible():
			errors.append("BattleUI must start with HUD hidden (intro/cutscene)")
		ui.set_battle_hud_visible(true)
		ui.show_main_menu()
		var attack_btn: TextureButton = ui.get_node("%AttackButton") as TextureButton
		var item_btn: TextureButton = ui.get_node("%ItemButton") as TextureButton
		if not attack_btn.visible:
			errors.append("BattleUI AttackButton not visible after show_main_menu")
		var locked: Rect2 = BattleHudLayout.ATTACK_BUTTON
		var attack_size: Vector2 = attack_btn.get_rect().size
		if attack_size.x < locked.size.x - 1.0 or attack_size.y < locked.size.y - 1.0:
			errors.append("BattleUI AttackButton size must match BattleHudLayout lock")
		if attack_btn.position.distance_to(locked.position) > 0.5:
			errors.append("BattleUI AttackButton position must match BattleHudLayout lock")
		if item_btn.disabled != true:
			errors.append("BattleUI ITEMS must stay disabled stub")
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