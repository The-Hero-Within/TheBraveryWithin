extends SceneTree

## Headless UI smoke test — run:
## Godot --path . --headless -s res://Scripts/Dev/ui_smoke_test.gd

const _LAYOUT = preload("res://Scripts/UI/UILayoutConstants.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []

	if _LAYOUT.DESIGN_SIZE != Vector2(960, 540):
		errors.append("UILayoutConstants DESIGN_SIZE not 960x540")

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
		else:
			if game.get_node_or_null("BattleCameraRig") == null:
				errors.append("game.tscn missing BattleCameraRig")
			if game.get_node_or_null("BattleCameraPan") == null:
				errors.append("game.tscn missing BattleCameraPan")
			if game.get_node_or_null("BattleUiCombatToggle") == null:
				errors.append("game.tscn missing BattleUiCombatToggle")
			if game.get_node_or_null("BattleTargetingFade") == null:
				errors.append("game.tscn missing BattleTargetingFade")
			for marker_name in ["BattleCameraW", "BattleCameraA", "BattleCameraS", "BattleCameraD", "BattleArenaMin", "BattleArenaMax"]:
				if game.get_node_or_null("BattleCameraMarkers/" + marker_name) == null:
					errors.append("game.tscn missing camera marker " + marker_name)
			var camera: Camera2D = game.get_node_or_null("Camera2D") as Camera2D
			var marker_w: Node2D = game.get_node_or_null("BattleCameraMarkers/BattleCameraW") as Node2D
			var marker_a: Node2D = game.get_node_or_null("BattleCameraMarkers/BattleCameraA") as Node2D
			var marker_s: Node2D = game.get_node_or_null("BattleCameraMarkers/BattleCameraS") as Node2D
			var marker_d: Node2D = game.get_node_or_null("BattleCameraMarkers/BattleCameraD") as Node2D
			if camera == null or camera.position.distance_to(Vector2(292, 228)) > 0.5:
				errors.append("Default battle camera must sit on BattleCameraD (292, 228)")
			if marker_d == null or marker_d.position.distance_to(Vector2(292, 228)) > 0.5:
				errors.append("BattleCameraD must stay at (292, 228)")
			if marker_w == null or marker_w.position.distance_to(Vector2(292, 202)) > 0.5:
				errors.append("BattleCameraW must stay at shifted (292, 202)")
			if marker_a == null or marker_a.position.distance_to(Vector2(184, 242)) > 0.5:
				errors.append("BattleCameraA must stay at shifted (184, 242)")
			if marker_s == null or marker_s.position.distance_to(Vector2(292, 324)) > 0.5:
				errors.append("BattleCameraS must stay at shifted (292, 324)")
			var sheriff: Node2D = game.get_node_or_null("Sheriff") as Node2D
			var deputy: Node2D = game.get_node_or_null("Deputy") as Node2D
			var snake: Node2D = game.get_node_or_null("Snake") as Node2D
			if sheriff == null or sheriff.position.distance_to(Vector2(32, 229)) > 0.5:
				errors.append("Sheriff position must stay at saved (32, 229)")
			if deputy == null or deputy.position.distance_to(Vector2(-26, 279)) > 0.5:
				errors.append("Deputy position must stay at saved (-26, 279)")
			if snake == null or snake.position.distance_to(Vector2(234, 241)) > 0.5:
				errors.append("Snake position must stay at saved (234, 241)")
			var expected_points := {
				"PlayerPoint1": Vector2(32, 229),
				"PlayerPoint2": Vector2(-26, 279),
				"PlayerPoint3": Vector2(32, 279),
				"EnemyPoint1": Vector2(234, 241),
				"EnemyPoint2": Vector2(286, 229),
				"EnemyPoint3": Vector2(286, 265),
				"EnemyPoint4": Vector2(338, 241),
				"EnemyPoint5": Vector2(338, 277),
			}
			for point_name in expected_points.keys():
				var point: Node2D = game.get_node_or_null("BattleSpawnPoints/" + str(point_name)) as Node2D
				if point == null:
					errors.append("game.tscn missing spawn point " + str(point_name))
				elif point.position.distance_to(expected_points[point_name]) > 0.5:
					errors.append(str(point_name) + " must stay at " + str(expected_points[point_name]))
			if sheriff != null and sheriff.position.distance_to(Vector2(32, 229)) > 0.5:
				errors.append("Sheriff must stand on PlayerPoint1")
			if deputy != null and deputy.position.distance_to(Vector2(-26, 279)) > 0.5:
				errors.append("Deputy must stand on PlayerPoint2")
			if snake != null and snake.position.distance_to(Vector2(234, 241)) > 0.5:
				errors.append("Snake must stand on EnemyPoint1")
			bc.battle_ui.set_battle_hud_visible(true)
			bc.battle_ui.show_main_menu()
			bc.battle_ui.set_combat_chrome_visible(false)
			var settings_btn: CanvasItem = bc.battle_ui.get_node("%SettingsButton") as CanvasItem
			var attack_btn_game: CanvasItem = bc.battle_ui.get_node("%AttackButton") as CanvasItem
			if settings_btn == null or not settings_btn.visible:
				errors.append("Q hide must keep Settings visible")
			if attack_btn_game != null and attack_btn_game.visible:
				errors.append("Q hide must hide Attack")
			bc.battle_ui.set_combat_chrome_visible(true)
			bc.battle_ui.set_hud_modulate(Color(0.82, 0.82, 0.82, 0.4))
			var faded: Color = bc.battle_ui.get_hud_modulate()
			if absf(faded.a - 0.4) > 0.01:
				errors.append("Targeting fade alpha must be about 0.4")
			bc.battle_ui.set_hud_modulate(Color.WHITE)
			var arena: Rect2 = BattleArenaBounds.rect_from_scene(game)
			var clamped: Vector2 = BattleArenaBounds.clamp_camera_position(Vector2(-9999, -9999), arena)
			if clamped.x < arena.position.x - 0.01 or clamped.y < arena.position.y - 0.01:
				errors.append("Camera clamp must stay inside arena min")
			bc.start_battle()
			await process_frame
			if sheriff != null and sheriff.position.distance_to(Vector2(32, 229)) > 0.5:
				errors.append("Runtime must keep Sheriff on PlayerPoint1")
			if deputy != null and deputy.position.distance_to(Vector2(-26, 279)) > 0.5:
				errors.append("Runtime must keep Deputy on PlayerPoint2")
			if snake != null and snake.position.distance_to(Vector2(234, 241)) > 0.5:
				errors.append("Runtime must keep wave 1 Snake on EnemyPoint1")
			bc.wave_manager.current_wave_number = 4
			bc.wave_manager.spawn_current_wave(bc)
			await process_frame
			bc.collect_battle_actors()
			bc._place_enemies_on_spawn_points()
			if bc.enemy_actors.size() < 2:
				errors.append("Wave 4 should spawn at least 2 enemies onto enemy points")
			else:
				var ordered: Array[BattleActor] = bc.enemy_actors.duplicate()
				ordered.sort_custom(func(a: BattleActor, b: BattleActor) -> bool:
					return String(a.name) < String(b.name)
				)
				if ordered[0].position.distance_to(Vector2(234, 241)) > 0.5:
					errors.append("First wave enemy must spawn on EnemyPoint1")
				if ordered[1].position.distance_to(Vector2(286, 229)) > 0.5:
					errors.append("Second wave enemy must spawn on EnemyPoint2")
		game.queue_free()

	if errors.is_empty():
		print("UI_SMOKE_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("UI_SMOKE_TEST: " + e)
		quit(1)