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
		if item_btn.disabled:
			errors.append("BattleUI ITEMS must be available on the main menu")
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
			for marker_name in ["BattleCameraDefault", "BattleCameraW", "BattleCameraA", "BattleCameraS", "BattleCameraD", "BattleArenaMin", "BattleArenaMax"]:
				if game.get_node_or_null("BattleCameraMarkers/" + marker_name) == null:
					errors.append("game.tscn missing camera marker " + marker_name)
			var camera: Camera2D = game.get_node_or_null("Camera2D") as Camera2D
			var marker_default: Node2D = game.get_node_or_null("BattleCameraMarkers/BattleCameraDefault") as Node2D
			var marker_w: Node2D = game.get_node_or_null("BattleCameraMarkers/BattleCameraW") as Node2D
			var marker_a: Node2D = game.get_node_or_null("BattleCameraMarkers/BattleCameraA") as Node2D
			var marker_s: Node2D = game.get_node_or_null("BattleCameraMarkers/BattleCameraS") as Node2D
			var marker_d: Node2D = game.get_node_or_null("BattleCameraMarkers/BattleCameraD") as Node2D
			if camera == null or camera.position.distance_to(Vector2(292, 228)) > 0.5:
				errors.append("Default battle camera must sit on BattleCameraDefault (292, 228)")
			if camera != null and camera.zoom.distance_to(Vector2(2, 2)) > 0.01:
				errors.append("Battle camera zoom must stay at 2x")
			if marker_default == null or marker_default.position.distance_to(Vector2(292, 228)) > 0.5:
				errors.append("BattleCameraDefault must stay at (292, 228)")
			if marker_d == null or marker_d.position.distance_to(Vector2(409, 247)) > 0.5:
				errors.append("BattleCameraD must stay at saved (409, 247)")
			if marker_w == null or marker_w.position.distance_to(Vector2(292, 186)) > 0.5:
				errors.append("BattleCameraW must stay at saved (292, 186)")
			if marker_a == null or marker_a.position.distance_to(Vector2(172, 251)) > 0.5:
				errors.append("BattleCameraA must stay at saved (172, 251)")
			if marker_s == null or marker_s.position.distance_to(Vector2(292, 303)) > 0.5:
				errors.append("BattleCameraS must stay at saved (292, 303)")
			var sheriff: Node2D = game.get_node_or_null("Sheriff") as Node2D
			var deputy: Node2D = game.get_node_or_null("Deputy") as Node2D
			var missy: Node2D = game.get_node_or_null("Missy") as Node2D
			var snake: Node2D = game.get_node_or_null("Snake") as Node2D
			if snake == null or snake.position.distance_to(Vector2(-40, 334)) > 0.5:
				errors.append("Snake position must stay at saved (-40, 334)")
			var expected_points := {
				"PlayerPoint1": Vector2(184, 205),
				"PlayerPoint2": Vector2(238, 252),
				"PlayerPoint3": Vector2(182, 296),
				"EnemyPoint1": Vector2(377, 229),
				"EnemyPoint2": Vector2(426, 199),
				"EnemyPoint3": Vector2(427, 247),
				"EnemyPoint4": Vector2(385, 277),
				"EnemyPoint5": Vector2(444, 296),
			}
			for point_name in expected_points.keys():
				var point: Node2D = game.get_node_or_null("BattleSpawnPoints/" + str(point_name)) as Node2D
				if point == null:
					errors.append("game.tscn missing spawn point " + str(point_name))
				elif point.position.distance_to(expected_points[point_name]) > 0.5:
					errors.append(str(point_name) + " must stay at " + str(expected_points[point_name]))
			if sheriff != null and sheriff.position.distance_to(Vector2(184, 205)) > 0.5:
				errors.append("Sheriff must stand on PlayerPoint1")
			if deputy != null and deputy.position.distance_to(Vector2(238, 252)) > 0.5:
				errors.append("Deputy must stand on PlayerPoint2")
			if missy != null and missy.position.distance_to(Vector2(182, 296)) > 0.5:
				errors.append("Missy must stand on PlayerPoint3")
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
			if bc.camera_rig != null and bc.camera_rig.camera_home.distance_to(Vector2(292, 228)) > 0.5:
				errors.append("Battle must start on BattleCameraDefault (292, 228)")
			if sheriff != null and sheriff.position.distance_to(Vector2(184, 205)) > 0.5:
				errors.append("Runtime must keep Sheriff on PlayerPoint1")
			if deputy != null and deputy.position.distance_to(Vector2(238, 252)) > 0.5:
				errors.append("Runtime must keep Deputy on PlayerPoint2")
			if missy != null and missy.position.distance_to(Vector2(182, 296)) > 0.5:
				errors.append("Runtime must keep Missy on PlayerPoint3")
			if bc.enemy_actors.size() < 2:
				errors.append("Desert wave 1 must spawn a tier 1 template with at least 2 enemies")
			elif bc.enemy_actors[0].position.distance_to(Vector2(377, 229)) > 0.5:
				errors.append("Runtime must keep the first wave enemy on EnemyPoint1")
			if bc.current_actor == null or bc.turn_order.is_empty() or bc.current_actor != bc.turn_order[0]:
				errors.append("Opening turn must start with the first unit in speed order")
			var opening: Array[BattleActor] = BattleTurnOrder.forecast(bc.turn_order, bc.turn_index, 3)
			if opening.size() < 3 or opening[0] != bc.current_actor:
				errors.append("Opening turn order must follow the current speed cycle")
			var snake_data: BattleUnitData = load("res://Resources/BattleUnits/Snake.tres") as BattleUnitData
			if snake_data == null or snake_data.hidden_role != "Burst":
				errors.append("Snake hidden role must be Burst")
			if deputy != null and (deputy as BattleActor).unit_data.moves.size() > 0 and not is_equal_approx((deputy as BattleActor).unit_data.moves[0].accuracy, 0.9):
				errors.append("Deputy Quick Draw accuracy must be the 90% move default")
			if snake_data == null or snake_data.moves.is_empty() or not is_equal_approx(snake_data.moves[0].accuracy, 0.9):
				errors.append("Snake Bite accuracy must be the 90% move default")
			if sheriff != null:
				var sheriff_data: BattleUnitData = (sheriff as BattleActor).unit_data
				if sheriff_data.max_hp != 80 or sheriff_data.defense != 2 or sheriff_data.speed != 6 or sheriff_data.base_damage != 15 or sheriff_data.max_bp != 100:
					errors.append("Sheriff must use HP 80 and base damage 15")
			if deputy != null:
				var deputy_data: BattleUnitData = (deputy as BattleActor).unit_data
				if deputy_data.max_hp != 100 or deputy_data.defense != 2 or deputy_data.speed != 6 or deputy_data.base_damage != 12 or deputy_data.max_bp != 100:
					errors.append("Deputy must use base damage 12 and the other player default stats")
			if missy != null:
				var missy_data: BattleUnitData = (missy as BattleActor).unit_data
				if missy_data.max_hp != 75 or missy_data.defense != 1 or missy_data.speed != 8 or missy_data.base_damage != 8 or missy_data.max_bp != 100:
					errors.append("Missy must use HP 75, Defense 1, Speed 8, and base damage 8")
				if not is_equal_approx(missy_data.crit_chance, 0.05):
					errors.append("Missy must use 5% crit chance")
			if snake_data == null or snake_data.max_hp != 40 or snake_data.defense != 0 or snake_data.speed != 4 or snake_data.base_damage != 9:
				errors.append("Snake must use the enemy default stats")
			if sheriff != null and (not is_equal_approx((sheriff as BattleActor).unit_data.save, 20.0) or not is_equal_approx((sheriff as BattleActor).unit_data.luck, 0.0)):
				errors.append("Sheriff must use hidden Save 20 and Luck 0")
			if deputy != null and (not is_equal_approx((deputy as BattleActor).unit_data.save, 20.0) or not is_equal_approx((deputy as BattleActor).unit_data.luck, 0.0)):
				errors.append("Deputy must use hidden Save 20 and Luck 0")
			if missy != null and (not is_equal_approx((missy as BattleActor).unit_data.save, 20.0) or not is_equal_approx((missy as BattleActor).unit_data.luck, 0.0)):
				errors.append("Missy must use hidden Save 20 and Luck 0")
			if snake_data == null or not is_equal_approx(snake_data.save, 0.0) or not is_equal_approx(snake_data.luck, 0.0):
				errors.append("Snake must use hidden Save 0 and Luck 0")
			if sheriff != null and not is_equal_approx((sheriff as BattleActor).unit_data.dodge_chance, 25.0):
				errors.append("Sheriff must use temporary Dodge 25")
			if deputy != null and not is_equal_approx((deputy as BattleActor).unit_data.dodge_chance, 50.0):
				errors.append("Deputy must use temporary Dodge 50")
			if snake_data == null or not is_equal_approx(snake_data.dodge_chance, 25.0):
				errors.append("Snake must use temporary Dodge 25")
			var first_enemy: BattleActor = bc.enemy_actors[0] if bc.enemy_actors.size() > 0 else null
			var sheriff_name: Label = _world_name_label(sheriff)
			var enemy_name: Label = _world_name_label(first_enemy)
			if sheriff_name == null or sheriff_name.text != "SHERIFF":
				errors.append("Battlefield Sheriff label must show the name, not HP")
			if first_enemy == null or enemy_name == null or enemy_name.text != first_enemy.get_display_name().to_upper():
				errors.append("Battlefield enemy label must show the name, not HP")
			if not _label_is_white(sheriff_name):
				errors.append("Battlefield names must be pure white")
			if first_enemy != null and not first_enemy.unit_data.is_terror and not _label_is_white(enemy_name):
				errors.append("Non-elite enemy names must stay pure white")
			if first_enemy != null and first_enemy.unit_data.is_terror:
				var elite_color: Color = BattleTerrorApply.name_color(first_enemy)
				if enemy_name == null or not _label_color_is(enemy_name, elite_color):
					errors.append("Elite enemy names must use the modifier color")
			var hud_hp: Label = bc.battle_ui.get_node("%HpValueLabel") as Label
			if hud_hp == null or not hud_hp.text.contains("/"):
				errors.append("HUD HP number must stay a current/max value")
			var hud_name: Label = bc.battle_ui.get_node("%NameLabel") as Label
			if hud_name != null and hud_name.label_settings != null and hud_name.label_settings.font_color.is_equal_approx(Color("#ffffff")):
				errors.append("HUD name label must stay the existing HUD color")
			var fill: Polygon2D = null
			if sheriff != null:
				fill = sheriff.get_node_or_null("HealthBar/Fill") as Polygon2D
			if fill == null or fill.color.r < 0.7 or fill.color.g > 0.2:
				errors.append("Red health bar indicator must stay unchanged")
			var sheriff_bp: Polygon2D = sheriff.get_node_or_null("HealthBar/BpFill") as Polygon2D if sheriff != null else null
			var deputy_bp: Polygon2D = deputy.get_node_or_null("HealthBar/BpFill") as Polygon2D if deputy != null else null
			var missy_bp: Polygon2D = missy.get_node_or_null("HealthBar/BpFill") as Polygon2D if missy != null else null
			var enemy_bp: Polygon2D = first_enemy.get_node_or_null("HealthBar/BpFill") as Polygon2D if first_enemy != null else null
			if sheriff_bp == null or not sheriff_bp.visible or sheriff_bp.color.b < 0.7:
				errors.append("Friendly Sheriff must show a blue BP bar under the red health bar")
			if deputy_bp == null or not deputy_bp.visible or deputy_bp.color.b < 0.7:
				errors.append("Friendly Deputy must show a blue BP bar under the red health bar")
			if missy_bp == null or not missy_bp.visible or missy_bp.color.b < 0.7:
				errors.append("Friendly Missy must show a blue BP bar under the red health bar")
			if enemy_bp != null and enemy_bp.visible:
				errors.append("Enemy units must not show a world BP bar")
			var wait_player_turn: int = 0
			while bc.battle_active and bc.current_actor != null and not bc.player_actors.has(bc.current_actor) and wait_player_turn < 90:
				await create_timer(0.15).timeout
				wait_player_turn += 1
			if bc.current_actor == null or not bc.player_actors.has(bc.current_actor):
				errors.append("Smoke must reach a player turn after faster Desert enemies act")
			bc.menu_mode = "inspect"
			bc.battle_ui.show_inspect(first_enemy)
			var name_label: Label = bc.battle_ui.get_node("%NameLabel") as Label
			var desc_label: Label = bc.battle_ui.get_node("%DescriptionLabel") as Label
			var item_btn_game: CanvasItem = bc.battle_ui.get_node("%ItemButton") as CanvasItem
			if first_enemy == null or name_label == null or name_label.text != first_enemy.get_display_name().to_upper():
				errors.append("Inspect must show the clicked unit name")
			var expected_hp := "%d/%d" % [first_enemy.current_hp, first_enemy.unit_data.max_hp] if first_enemy != null else ""
			if hud_hp == null or hud_hp.text != expected_hp:
				errors.append("Inspect must show the clicked unit HUD HP")
			if desc_label == null or not desc_label.text.contains("HP " + expected_hp):
				errors.append("Inspect must show the clicked unit description")
			if first_enemy == null or desc_label == null or not desc_label.text.contains(BattleUnitTypes.type_display(first_enemy)):
				errors.append("Enemy inspect must show the enemy Type")
			if desc_label != null and desc_label.text.contains("BP"):
				errors.append("Enemy inspect must not show BP")
			if snake_data == null or snake_data.unit_type != "Reptile" or snake_data.is_terror:
				errors.append("Snake must stay Reptile, not Terror")
			if desc_label == null or not desc_label.text.contains("Fear: ---"):
				errors.append("Enemy character page must show Fear: ---")
			var bp_bar: CanvasItem = bc.battle_ui.get_node("%BpBar") as CanvasItem
			var type_label: Label = bc.battle_ui.get_node_or_null("HudRoot/TypeLabel") as Label
			if bp_bar != null and bp_bar.visible:
				errors.append("Enemy inspect must hide the BP bar")
			var bp_value: Label = bc.battle_ui.get_node_or_null("HudRoot/BpValueLabel") as Label
			if bp_value != null and bp_value.visible:
				errors.append("Enemy inspect must hide the Bravery number")
			if first_enemy == null or type_label == null or type_label.text != BattleUnitTypes.type_display(first_enemy) or not type_label.visible:
				errors.append("Enemy HUD must show Type instead of BP")
			if attack_btn_game != null and attack_btn_game.visible:
				errors.append("Inspect must hide Attack")
			if item_btn_game != null and item_btn_game.visible:
				errors.append("Inspect must hide Items")
			bc._return_from_inspect()
			if attack_btn_game != null and not attack_btn_game.visible:
				errors.append("Leaving inspect must restore Attack")
			if name_label != null and bc.current_actor != null and name_label.text != bc.current_actor.get_display_name().to_upper():
				errors.append("Leaving inspect must restore the current turn unit")
			if bp_bar != null and not bp_bar.visible:
				errors.append("Friendly HUD must keep the BP bar")
			if bp_value == null or not bp_value.visible or not bp_value.text.contains("/"):
				errors.append("Friendly HUD must show a Bravery current/max number")
			if desc_label != null and (desc_label.text.contains("Type:") or (bc.current_actor != null and desc_label.text.contains(BattleUnitTypes.type_display(bc.current_actor)))):
				errors.append("Combat description must hide Type during normal combat")
			if sheriff != null and BattleUnitTypes.type_display(sheriff as BattleActor) != "Type: Deadeye":
				errors.append("Sheriff must display Type: Deadeye")
			if deputy != null and BattleUnitTypes.type_display(deputy as BattleActor) != "Type: Gunslinger":
				errors.append("Deputy must display Type: Gunslinger")
			if missy != null and BattleUnitTypes.type_display(missy as BattleActor) != "Type: Support":
				errors.append("Missy must display Type: Support")
			if snake_data == null or snake_data.unit_type != "Reptile":
				errors.append("Snake must display Type: Reptile")
			bc.menu_mode = "inspect"
			bc.battle_ui.show_inspect(sheriff as BattleActor)
			if desc_label == null or not desc_label.text.contains("Type: Deadeye"):
				errors.append("Friendly inspect must show Type: Deadeye")
			if desc_label == null or not desc_label.text.contains("Fear: ---"):
				errors.append("Friendly character page must show Fear: ---")
			if bp_bar != null and not bp_bar.visible:
				errors.append("Friendly inspect must keep the BP bar")
			if sheriff == null or bp_value == null or not bp_value.visible or bp_value.text != "%d/%d" % [(sheriff as BattleActor).current_bp, (sheriff as BattleActor).unit_data.max_bp]:
				errors.append("Friendly inspect must show the Bravery number")
			bc._return_from_inspect()
			_press_q(bc)
			await create_timer(0.35).timeout
			if settings_btn != null and not settings_btn.visible:
				errors.append("First Q hide must keep Settings visible")
			if attack_btn_game != null and attack_btn_game.visible:
				errors.append("First Q hide must hide Attack")
			if absf(bc.battle_ui.get_hud_modulate().a - 1.0) > 0.01:
				errors.append("First Q must hide battle UI without a 40% fade step")
			var turn_strip: Control = bc.battle_ui.get_node("%TurnOrderStrip") as Control
			var bottom_bar: Control = bc.battle_ui.get_node("%BottomBarDecor") as Control
			if turn_strip != null and turn_strip.position.x >= 0.0:
				errors.append("First Q must slide the turn-order strip off the left")
			if bottom_bar != null and bottom_bar.position.y < 540.0:
				errors.append("First Q must slide the bottom HUD off the bottom")
			_press_q(bc)
			await create_timer(0.35).timeout
			if attack_btn_game != null and not attack_btn_game.visible:
				errors.append("Second Q must restore Attack")
			if absf(bc.battle_ui.get_hud_modulate().a - 1.0) > 0.01:
				errors.append("Second Q must restore normal UI visibility")
			if turn_strip != null and turn_strip.position.distance_to(Vector2(0, 10)) > 0.5:
				errors.append("Second Q must slide the turn-order strip back to its saved position")
			if bottom_bar != null and bottom_bar.position.distance_to(Vector2(0, 388)) > 0.5:
				errors.append("Second Q must slide the bottom HUD back to its saved position")
			if attack_btn_game != null and attack_btn_game.position.distance_to(Vector2(156, 440)) > 0.5:
				errors.append("Second Q must restore Attack to its saved position")
			bc._set_targeting_fade(true)
			if absf(bc.battle_ui.get_hud_modulate().a - 0.4) > 0.01:
				errors.append("Attack targeting must still fade battle UI")
			_press_q(bc)
			if absf(bc.battle_ui.get_hud_modulate().a - 0.4) > 0.01:
				errors.append("Q during targeting must keep the targeting fade")
			bc._set_targeting_fade(false)
			await create_timer(0.35).timeout
			if attack_btn_game != null and attack_btn_game.visible:
				errors.append("Ending targeting must restore the current Q hide state")
			_press_q(bc)
			await create_timer(0.35).timeout
			var intro: Node = game.get_node_or_null("IntroSnakeCutscene")
			if intro != null and intro.has_method("start_intro"):
				intro.call("start_intro")
			await process_frame
			await process_frame
			Input.action_press("move_right")
			await process_frame
			await process_frame
			await create_timer(0.4).timeout
			if camera != null and camera.position.distance_to(Vector2(409, 247)) > 1.0:
				errors.append("Holding D must ease the camera to BattleCameraD")
			Input.action_press("move_left")
			await process_frame
			await process_frame
			await create_timer(0.4).timeout
			if camera != null and camera.position.distance_to(Vector2(172, 251)) > 1.0:
				errors.append("Holding A while D is held must pan to BattleCameraA")
			Input.action_release("move_left")
			await process_frame
			await process_frame
			await create_timer(0.4).timeout
			if camera != null and camera.position.distance_to(Vector2(409, 247)) > 1.0:
				errors.append("Releasing A while D is still held must return to BattleCameraD")
			Input.action_release("move_right")
			await process_frame
			await process_frame
			await create_timer(0.4).timeout
			if camera != null and camera.position.distance_to(Vector2(292, 228)) > 1.0:
				errors.append("Releasing the last pan key must ease back to BattleCameraDefault")
			Input.action_release("move_left")
			Input.action_release("move_right")
			Input.action_press("move_up")
			Input.action_press("move_left")
			await process_frame
			await process_frame
			await create_timer(0.4).timeout
			if camera != null and camera.position.distance_to(Vector2(172, 186)) > 1.0:
				errors.append("Holding WA must ease the camera to the W/A corner")
			Input.action_release("move_left")
			await process_frame
			await process_frame
			await create_timer(0.4).timeout
			if camera != null and camera.position.distance_to(Vector2(292, 186)) > 1.0:
				errors.append("Releasing A while W is still held must pan to BattleCameraW")
			Input.action_release("move_up")
			await process_frame
			await process_frame
			await create_timer(0.4).timeout
			if camera != null and camera.position.distance_to(Vector2(292, 228)) > 1.0:
				errors.append("Releasing W after WA must ease back to BattleCameraDefault")
			Input.action_press("move_up")
			Input.action_press("move_right")
			await process_frame
			await process_frame
			await create_timer(0.4).timeout
			if camera != null and camera.position.distance_to(Vector2(409, 186)) > 1.0:
				errors.append("Holding WD must ease the camera to the W/D corner")
			Input.action_release("move_up")
			Input.action_release("move_right")
			Input.action_press("move_left")
			Input.action_press("move_down")
			await process_frame
			await process_frame
			await create_timer(0.4).timeout
			if camera != null and camera.position.distance_to(Vector2(172, 303)) > 1.0:
				errors.append("Holding AS must ease the camera to the A/S corner")
			Input.action_release("move_left")
			Input.action_release("move_down")
			Input.action_press("move_down")
			Input.action_press("move_right")
			await process_frame
			await process_frame
			await create_timer(0.4).timeout
			if camera != null and camera.position.distance_to(Vector2(409, 303)) > 1.0:
				errors.append("Holding SD must ease the camera to the S/D corner")
			Input.action_release("move_down")
			Input.action_release("move_right")
			await process_frame
			await process_frame
			await create_timer(0.4).timeout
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
				if ordered[0].position.distance_to(Vector2(377, 229)) > 0.5:
					errors.append("First wave enemy must spawn on EnemyPoint1")
				if ordered[1].position.distance_to(Vector2(426, 199)) > 0.5:
					errors.append("Second wave enemy must spawn on EnemyPoint2")
		game.queue_free()

	if errors.is_empty():
		print("UI_SMOKE_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("UI_SMOKE_TEST: " + e)
		quit(1)


func _world_name_label(actor: Node) -> Label:
	if actor == null:
		return null
	var hp_text: Node = actor.get_node_or_null("HealthBar/HpText")
	if hp_text == null:
		return null
	for child in hp_text.get_children():
		if child is Label:
			return child as Label
	return null


func _label_is_white(label: Label) -> bool:
	return _label_color_is(label, Color("#ffffff"))


func _label_color_is(label: Label, expected: Color) -> bool:
	if label == null:
		return false
	var color: Color = label.get_theme_color(&"font_color")
	if label.label_settings != null:
		color = label.label_settings.font_color
	return color.is_equal_approx(expected)


func _press_q(bc: BattleController) -> void:
	if bc == null or bc.ui_combat_toggle == null:
		return
	var event := InputEventKey.new()
	event.keycode = KEY_Q
	event.physical_keycode = KEY_Q
	event.pressed = true
	bc.ui_combat_toggle._unhandled_input(event)