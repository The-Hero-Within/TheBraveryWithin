extends SceneTree

## Headless between-wave transition test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_wave_transition_test.gd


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
	var transition: BattleWaveTransition = game.get_node_or_null("BattleWaveTransition") as BattleWaveTransition
	if battle == null or transition == null:
		errors.append("game.tscn must keep BattleWaveTransition on the battle root")
		_finish(errors)
		return

	battle.start_battle()
	await process_frame
	await process_frame
	if battle.wave_manager == null or battle.wave_manager.current_wave_number != 1:
		errors.append("Transition test must start on wave 1")
		_finish(errors)
		return

	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var deputy: BattleActor = game.get_node_or_null("Deputy") as BattleActor
	var camera: Camera2D = game.get_node_or_null("Camera2D") as Camera2D
	if sheriff == null or deputy == null or camera == null:
		errors.append("Transition test must keep Sheriff, Deputy, and the battle camera")
		_finish(errors)
		return
	var arcade_camera: Vector2 = camera.position
	if sheriff.is_walking() or deputy.is_walking():
		errors.append("Arcade start must keep the party in the saved positions with no walk-in")

	for enemy in battle.enemy_actors:
		if enemy != null:
			enemy.current_hp = 0
			enemy.visible = false

	var sheriff_x: float = sheriff.global_position.x
	var deputy_x: float = deputy.global_position.x
	var sheriff_max_x: float = sheriff_x
	var deputy_max_x: float = deputy_x
	var start_gap_x: float = deputy.global_position.x - sheriff.global_position.x
	var start_gap_y: float = deputy.global_position.y - sheriff.global_position.y
	var formation_broke: bool = false
	var saw_offstage_enemy: bool = false
	var enemy_moved_toward_marker: bool = false
	var enemy_rushed: bool = false
	var party_left_markers: bool = false
	var party_jumped: bool = false
	var sheriff_walked: bool = false
	var deputy_walked: bool = false
	var last_sheriff_pos: Vector2 = sheriff.global_position
	var last_deputy_pos: Vector2 = deputy.global_position
	var combat_started_msec: int = 0
	var transition_seconds: float = 0.0
	var camera_at_combat: Vector2 = camera.position
	var first_enemy_x: float = 0.0
	var tracked_enemy: BattleActor = null
	var enemy_marker: Node2D = game.get_node_or_null("BattleSpawnPoints/EnemyPoint1") as Node2D
	var camera_start_x: float = camera.position.x
	var camera_max_x: float = camera_start_x
	var camera_moved_during_approach: bool = false
	var camera_stayed_right_after_settle: bool = false
	var camera_speed_samples: int = 0
	var camera_speed_ok: bool = true
	var last_camera_x: float = camera_start_x
	var last_party_front_x: float = deputy.global_position.x
	var last_sample_msec: int = Time.get_ticks_msec()
	var approach_camera: BattleWaveApproachCamera = transition.approach_camera()
	battle.handle_wave_won()
	await process_frame
	await process_frame

	if not transition.is_playing():
		errors.append("Clearing wave 1 must start the between-wave transition")
	var banner: BattleWaveBanner = transition.banner()
	var walk: BattleWaveWalk = transition.walk()
	if banner == null or walk == null:
		errors.append("Transition must keep the wave banner and walk")
		_finish(errors)
		return
	if banner.banner_text() != "Wave 2":
		errors.append("After wave 1 is cleared, the banner must say Wave 2")
	if banner.banner_x() < 900.0:
		errors.append("The wave banner must start off the right side of the screen")
	if sheriff.global_position.distance_to(Vector2(184, 205)) > 1.0 or deputy.global_position.distance_to(Vector2(238, 252)) > 1.0:
		errors.append("The party must already be on their battle spots when the next wave walk starts")
	if not sheriff.is_walking():
		errors.append("Sheriff must play the walk animation between waves")
	if not deputy.is_walking():
		errors.append("Deputy must walk with the party between waves")
	var sheriff_sprite: AnimatedSprite2D = sheriff.get_sprite()
	if sheriff_sprite == null:
		errors.append("Sheriff must keep a sprite between waves")
	elif sheriff_sprite.sprite_frames != null and sheriff_sprite.sprite_frames.has_animation("SheriffWalkRight"):
		if not _sheriff_walk_uses_right_sheet(sheriff_sprite):
			errors.append("Sheriff right walk must use sheriff walk right.png")
	for unused in [
		"res://Assets/Characters/Sheriff/Updated/sheriff walk left.png",
		"res://Assets/Characters/Sheriff/Updated/sheriff walk front.png",
		"res://Assets/Characters/Sheriff/Updated/sheriff walk back.png",
	]:
		if not FileAccess.file_exists(unused):
			errors.append("Unused Sheriff walk sheet must stay in the project: " + unused)

	var start_x: float = banner.banner_x()
	var entered_from_right: bool = false
	var slowed_in_center: bool = false
	var kept_moving: bool = true
	var left_off_left: bool = false
	var previous_x: float = start_x
	var previous_speed: float = 0.0
	var early_speed: float = 0.0
	var center_speed: float = 9999.0
	var saw_center: bool = false
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 14.0:
		await process_frame
		if is_instance_valid(sheriff):
			sheriff_max_x = maxf(sheriff_max_x, sheriff.global_position.x)
			if sheriff.global_position.distance_to(last_sheriff_pos) > 3.0:
				party_jumped = true
			last_sheriff_pos = sheriff.global_position
			if transition.is_playing() and sheriff.is_walking():
				sheriff_walked = true
		if is_instance_valid(deputy):
			deputy_max_x = maxf(deputy_max_x, deputy.global_position.x)
			if deputy.global_position.distance_to(last_deputy_pos) > 3.0:
				party_jumped = true
			last_deputy_pos = deputy.global_position
			if transition.is_playing() and deputy.is_walking():
				deputy_walked = true
		if is_instance_valid(camera) and transition.is_playing():
			camera_max_x = maxf(camera_max_x, camera.position.x)
			if approach_camera != null and approach_camera.is_following():
				var now_msec: int = Time.get_ticks_msec()
				var sample_dt: float = float(now_msec - last_sample_msec) / 1000.0
				var party_front_x: float = maxf(sheriff.global_position.x, deputy.global_position.x)
				if sample_dt >= 0.12:
					var camera_dx: float = camera.position.x - last_camera_x
					var party_dx: float = party_front_x - last_party_front_x
					if party_dx > 1.0:
						camera_moved_during_approach = camera_dx > 0.5
						var camera_speed: float = camera_dx / sample_dt
						var party_speed: float = party_dx / sample_dt
						if absf(camera_speed - party_speed) > 18.0 and absf(camera_speed - BattleWaveApproachCamera.SPEED) > 18.0:
							camera_speed_ok = false
						camera_speed_samples += 1
					last_camera_x = camera.position.x
					last_party_front_x = party_front_x
					last_sample_msec = now_msec
		if is_instance_valid(sheriff) and is_instance_valid(deputy) and transition.is_playing():
			var gap_x: float = deputy.global_position.x - sheriff.global_position.x
			var gap_y: float = deputy.global_position.y - sheriff.global_position.y
			if absf(gap_x - start_gap_x) > 2.0 or absf(gap_y - start_gap_y) > 2.0:
				formation_broke = true
			var party_on_markers: bool = (
				sheriff.global_position.distance_to(Vector2(184, 205)) <= 1.0
				and deputy.global_position.distance_to(Vector2(238, 252)) <= 1.0
			)
			if not party_on_markers:
				party_left_markers = true
			if camera.position.distance_to(Vector2(camera_start_x, camera.position.y)) > 8.0:
				camera_stayed_right_after_settle = true
		if tracked_enemy == null:
			for enemy in battle.enemy_actors:
				if enemy != null and is_instance_valid(enemy) and String(enemy.name).begins_with("Wave2"):
					tracked_enemy = enemy
					first_enemy_x = enemy.global_position.x
					if enemy_marker != null and enemy.global_position.x > enemy_marker.global_position.x + 40.0:
						saw_offstage_enemy = true
					break
		elif is_instance_valid(tracked_enemy):
			if tracked_enemy.global_position.x < first_enemy_x - 8.0:
				enemy_moved_toward_marker = true
			var elapsed: float = float(Time.get_ticks_msec() - started) / 1000.0
			if elapsed > 0.35 and elapsed < 1.2:
				var traveled: float = first_enemy_x - tracked_enemy.global_position.x
				if traveled > 70.0:
					enemy_rushed = true
		if banner.is_playing() or banner.visible:
			var current_x: float = banner.banner_x()
			var dx: float = previous_x - current_x
			if current_x < start_x - 8.0:
				entered_from_right = true
			if dx < -0.01:
				kept_moving = false
			if banner.visible and current_x > -200.0 and current_x < 960.0 and dx <= 0.01 and previous_x < 959.0:
				kept_moving = false
			var center_x: float = banner.banner_center_x()
			if center_x < 560.0 and center_x > 400.0:
				saw_center = true
				if dx > 0.0:
					center_speed = minf(center_speed, dx)
			elif dx > 0.0 and current_x > 700.0:
				early_speed = maxf(early_speed, dx)
			previous_speed = dx
			previous_x = current_x
			if current_x + 280.0 < 0.0:
				left_off_left = true
		if not transition.is_playing() and battle.wave_manager.current_wave_number >= 2:
			combat_started_msec = Time.get_ticks_msec()
			transition_seconds = float(combat_started_msec - started) / 1000.0
			camera_at_combat = camera.position
			break

	var banner_wait_started: int = Time.get_ticks_msec()
	while banner.is_playing() or banner.visible:
		await process_frame
		if banner.is_playing() or banner.visible:
			var current_x: float = banner.banner_x()
			var dx: float = previous_x - current_x
			if current_x < start_x - 8.0:
				entered_from_right = true
			if dx < -0.01:
				kept_moving = false
			if banner.visible and current_x > -200.0 and current_x < 960.0 and dx <= 0.01 and previous_x < 959.0:
				kept_moving = false
			var center_x: float = banner.banner_center_x()
			if center_x < 560.0 and center_x > 400.0:
				saw_center = true
				if dx > 0.0:
					center_speed = minf(center_speed, dx)
			elif dx > 0.0 and current_x > 700.0:
				early_speed = maxf(early_speed, dx)
			previous_x = current_x
			if current_x + 280.0 < 0.0:
				left_off_left = true
		if float(Time.get_ticks_msec() - banner_wait_started) / 1000.0 > 6.0:
			break

	if camera_stayed_right_after_settle or camera.position.distance_to(camera_at_combat) > 2.0:
		errors.append("The battle camera must stay with the party and must not readjust after the walk")
	if arcade_camera.distance_to(Vector2(292, 228)) > 2.0:
		errors.append("Arcade start must leave the battle camera on its saved default")
	if party_left_markers or party_jumped:
		errors.append("The party must arrive on their battle spots as part of the walk, with no second settle or jump")
	if sheriff_max_x > sheriff_x + 2.0 or deputy_max_x > deputy_x + 2.0:
		errors.append("The party must not walk off their battle spots and then readjust back")
	if formation_broke:
		errors.append("The party must keep the V formation while walking")
	if not sheriff_walked:
		errors.append("Sheriff must keep the walk animation playing while the next wave arrives")
	if not deputy_walked:
		errors.append("Deputy must keep walking with the party while the next wave arrives")
	if not entered_from_right:
		errors.append("The wave banner must slide in from the right")
	if not saw_center:
		errors.append("The wave banner must pass through the center of the screen")
	if early_speed > 0.0 and center_speed < 9999.0 and center_speed >= early_speed:
		errors.append("The wave banner must slow down in the center")
	if not kept_moving:
		errors.append("The wave banner must keep moving through the center without fully stopping")
	if not left_off_left and banner.banner_x() + 280.0 >= 0.0 and banner.visible:
		errors.append("The wave banner must slide off the left")
	if battle.wave_manager.current_wave_number != 2:
		errors.append("The next wave must start when the walk onto battle spots finishes")
	if transition_seconds > 3.2:
		errors.append("Combat must start as soon as the walk onto battle spots finishes")
	if not saw_offstage_enemy:
		errors.append("Wave 2 enemies must start off to the side instead of popping onto their markers")
	if not enemy_moved_toward_marker:
		errors.append("Wave 2 enemies must slide onto their combat markers during the transition")
	if enemy_rushed:
		errors.append("Wave 2 enemies must slide in slowly instead of rushing toward the party")
	if sheriff.is_walking() or deputy.is_walking():
		errors.append("The party walk must stop when combat starts")
	if sheriff.global_position.distance_to(Vector2(184, 205)) > 1.0:
		errors.append("Living characters must already be on their battle spots when combat starts")
	if deputy.global_position.distance_to(Vector2(238, 252)) > 1.0:
		errors.append("The front party member must already be on PlayerPoint2 when combat starts")
	if battle.enemy_actors.is_empty():
		errors.append("Wave 2 must spawn enemies")
	elif _wave_enemies_left_markers(game, battle):
		errors.append("Wave 2 enemies must finish on their combat markers")

	await _check_wave_three_camera(game, battle, transition, camera, sheriff, deputy, errors)

	game.queue_free()
	await process_frame
	await _check_dead_character_stays_put(errors)
	_finish(errors)


func _check_wave_three_camera(
	game: Node,
	battle: BattleController,
	transition: BattleWaveTransition,
	camera: Camera2D,
	sheriff: BattleActor,
	deputy: BattleActor,
	errors: PackedStringArray
) -> void:
	if battle.wave_manager.current_wave_number != 2:
		errors.append("Wave 3 camera check must start from wave 2")
		return
	for enemy in battle.enemy_actors:
		if enemy != null:
			enemy.current_hp = 0
			enemy.visible = false
	var camera_before: Vector2 = camera.position
	battle.handle_wave_won()
	await process_frame
	await process_frame
	if not transition.is_playing():
		errors.append("Clearing wave 2 must start the between-wave transition")
		return
	var party_left_markers: bool = false
	var camera_left_party: bool = false
	var sheriff_walked: bool = sheriff.is_walking()
	var deputy_walked: bool = deputy.is_walking()
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 14.0:
		await process_frame
		if is_instance_valid(camera) and transition.is_playing():
			var party_on_markers: bool = (
				sheriff.global_position.distance_to(Vector2(184, 205)) <= 1.0
				and deputy.global_position.distance_to(Vector2(238, 252)) <= 1.0
			)
			if not party_on_markers:
				party_left_markers = true
			if camera.position.distance_to(camera_before) > 8.0:
				camera_left_party = true
			if sheriff.is_walking():
				sheriff_walked = true
			if deputy.is_walking():
				deputy_walked = true
		if not transition.is_playing() and battle.wave_manager.current_wave_number >= 3:
			break
	if battle.wave_manager.current_wave_number != 3:
		errors.append("The wave 3 transition must finish")
	if party_left_markers:
		errors.append("On the way into wave 3, the party must stay on their battle spots")
	if not sheriff_walked:
		errors.append("On the way into wave 3, Sheriff must play the walk animation")
	if not deputy_walked:
		errors.append("On the way into wave 3, Deputy must walk with the party")
	if sheriff.is_walking() or deputy.is_walking():
		errors.append("The party walk must stop when wave 3 combat starts")
	if camera_left_party or camera.position.distance_to(camera_before) > 2.0:
		errors.append("On the way into wave 3, the camera must stay with the party")
	if camera.position.x > 340.0:
		errors.append("Wave 3 combat must start with the camera framed on the battle")
	if sheriff.global_position.distance_to(Vector2(184, 205)) > 1.0 or deputy.global_position.distance_to(Vector2(238, 252)) > 1.0:
		errors.append("Wave 3 combat must start with the party already on their battle spots")
	if camera.position.distance_to(sheriff.global_position) > 220.0 or camera.position.distance_to(deputy.global_position) > 220.0:
		errors.append("Wave 3 combat must keep the party on screen")


func _check_dead_character_stays_put(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var battle: BattleController = game as BattleController
	var transition: BattleWaveTransition = game.get_node_or_null("BattleWaveTransition") as BattleWaveTransition
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var deputy: BattleActor = game.get_node_or_null("Deputy") as BattleActor
	if battle == null or transition == null or sheriff == null or deputy == null:
		errors.append("Dead-character check needs Sheriff, Deputy, and BattleWaveTransition")
		game.queue_free()
		return
	battle.start_battle()
	await process_frame
	await process_frame
	for enemy in battle.enemy_actors:
		if enemy != null:
			enemy.current_hp = 0
			enemy.visible = false
	deputy.current_hp = 0
	deputy.visible = false
	battle.player_actors.erase(deputy)
	var deputy_x: float = deputy.global_position.x
	battle.handle_wave_won()
	await process_frame
	await process_frame
	if deputy.is_walking():
		errors.append("A dead character must not walk between waves")
	if not sheriff.is_walking():
		errors.append("A living Sheriff must still play the walk animation when Deputy is dead")
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 14.0:
		await process_frame
		if is_instance_valid(deputy) and absf(deputy.global_position.x - deputy_x) > 0.5:
			errors.append("A dead character must stay put between waves")
			break
		if not transition.is_playing() and battle.wave_manager.current_wave_number >= 2:
			break
	game.queue_free()


func _wave_enemies_left_markers(game: Node, battle: BattleController) -> bool:
	var markers: Array[Node2D] = []
	for i in range(1, 6):
		var marker: Node2D = game.get_node_or_null("BattleSpawnPoints/EnemyPoint" + str(i)) as Node2D
		if marker != null:
			markers.append(marker)
	var saw_wave_enemy: bool = false
	for enemy in battle.enemy_actors:
		if enemy == null or not is_instance_valid(enemy) or not String(enemy.name).begins_with("Wave2"):
			continue
		saw_wave_enemy = true
		var on_marker: bool = false
		for marker in markers:
			if enemy.global_position.distance_to(marker.global_position) <= 1.0:
				on_marker = true
				break
		if not on_marker:
			return true
	return false


func _sheriff_walk_uses_right_sheet(sprite: AnimatedSprite2D) -> bool:
	if sprite == null or sprite.sprite_frames == null:
		return false
	if sprite.sprite_frames.get_frame_count("SheriffWalkRight") < 1:
		return false
	var texture: Texture2D = sprite.sprite_frames.get_frame_texture("SheriffWalkRight", 0)
	if texture is AtlasTexture:
		var atlas := (texture as AtlasTexture).atlas
		return atlas != null and atlas.resource_path.ends_with("sheriff walk right.png")
	return texture != null and texture.resource_path.ends_with("sheriff walk right.png")


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_WAVE_TRANSITION_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_WAVE_TRANSITION_TEST: " + e)
		quit(1)
