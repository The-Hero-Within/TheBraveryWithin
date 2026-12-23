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
	if sheriff == null or deputy == null:
		errors.append("Transition test must keep Sheriff and Deputy")
		_finish(errors)
		return

	for enemy in battle.enemy_actors:
		if enemy != null:
			enemy.current_hp = 0
			enemy.visible = false
	deputy.current_hp = 0
	deputy.visible = false
	battle.player_actors.erase(deputy)

	var sheriff_x: float = sheriff.global_position.x
	var deputy_x: float = deputy.global_position.x
	var sheriff_max_x: float = sheriff_x
	var deputy_moved: bool = false
	var saw_offstage_enemy: bool = false
	var enemy_moved_toward_marker: bool = false
	var first_enemy_x: float = 0.0
	var tracked_enemy: BattleActor = null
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
	if not sheriff.is_walking():
		errors.append("A living character must play their walk animation between waves")
	var sheriff_sprite: AnimatedSprite2D = sheriff.get_sprite()
	if sheriff_sprite == null or sheriff_sprite.animation != "SheriffWalkRight":
		errors.append("Sheriff must play the right walk between waves")
	elif not _sheriff_walk_uses_right_sheet(sheriff_sprite):
		errors.append("Sheriff right walk must use sheriff walk right.png")
	if deputy.is_walking():
		errors.append("A dead character must not walk between waves")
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
	while float(Time.get_ticks_msec() - started) / 1000.0 < 5.0:
		await process_frame
		if is_instance_valid(sheriff):
			sheriff_max_x = maxf(sheriff_max_x, sheriff.global_position.x)
		if is_instance_valid(deputy) and absf(deputy.global_position.x - deputy_x) > 0.5:
			deputy_moved = true
		if tracked_enemy == null:
			for enemy in battle.enemy_actors:
				if enemy != null and is_instance_valid(enemy) and String(enemy.name).begins_with("Wave2"):
					tracked_enemy = enemy
					first_enemy_x = enemy.global_position.x
					var marker: Node2D = game.get_node_or_null("BattleSpawnPoints/EnemyPoint1") as Node2D
					if marker != null and enemy.global_position.x > marker.global_position.x + 40.0:
						saw_offstage_enemy = true
					break
		elif is_instance_valid(tracked_enemy) and tracked_enemy.global_position.x < first_enemy_x - 8.0:
			enemy_moved_toward_marker = true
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
			break

	if sheriff_max_x <= sheriff_x + 8.0:
		errors.append("A living character must walk to the right between waves")
	if deputy_moved:
		errors.append("A dead character must stay put between waves")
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
		errors.append("The next wave must start after the banner leaves")
	if not saw_offstage_enemy:
		errors.append("Wave 2 enemies must start off their markers instead of snapping into place")
	if not enemy_moved_toward_marker:
		errors.append("Wave 2 enemies must walk or slide onto their combat markers during the transition")
	if sheriff.global_position.distance_to(Vector2(184, 205)) > 1.0:
		errors.append("Living characters must arrive back on their spawn points when the next wave starts")
	if battle.enemy_actors.is_empty():
		errors.append("Wave 2 must spawn enemies")
	else:
		var first_enemy: BattleActor = battle.enemy_actors[0]
		var enemy_point: Node2D = game.get_node_or_null("BattleSpawnPoints/EnemyPoint1") as Node2D
		if first_enemy == null or enemy_point == null:
			errors.append("Wave 2 enemies must keep EnemyPoint1")
		elif first_enemy.global_position.distance_to(enemy_point.global_position) > 1.0:
			errors.append("Wave 2 enemies must arrive on their combat markers")

	game.queue_free()
	_finish(errors)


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
