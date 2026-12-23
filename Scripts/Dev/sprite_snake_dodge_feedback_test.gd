extends SceneTree

## Headless sprite, Snake volume, Buzzard click, and Dodge/Miss test — run:
## Godot --path . --headless -s res://Scripts/Dev/sprite_snake_dodge_feedback_test.gd

const DESKTOP_DIR := "/Users/l3x.music.standard/Desktop/The Hero Within Sound EFX"
const WALK_SHEETS: PackedStringArray = [
	"sheriff walk right.png",
	"sheriff walk left.png",
	"sheriff walk front.png",
	"sheriff walk back.png",
]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	_check_desktop_sheets(errors)
	_check_snake_files(errors)
	await _check_battle(errors)
	_finish(errors)


func _check_desktop_sheets(errors: PackedStringArray) -> void:
	for name in WALK_SHEETS:
		var desktop_path: String = DESKTOP_DIR.path_join(name)
		var project_path: String = "res://Assets/Characters/Sheriff/Updated/" + name
		if not FileAccess.file_exists(desktop_path):
			errors.append("Desktop walk sheet must exist: " + name)
			continue
		var desktop_bytes: PackedByteArray = FileAccess.get_file_as_bytes(desktop_path)
		var project_bytes: PackedByteArray = FileAccess.get_file_as_bytes(project_path)
		if desktop_bytes != project_bytes:
			errors.append("Project walk sheet must match the Desktop PNG: " + name)
		var texture: Texture2D = load(project_path) as Texture2D
		if texture == null:
			errors.append("Walk sheet must load: " + name)
			continue
		var image: Image = texture.get_image()
		if image == null or image.get_pixel(0, 0).a > 0.01:
			errors.append("Walk sheet corners must stay transparent: " + name)


func _check_snake_files(errors: PackedStringArray) -> void:
	for name in ["Snake-Interact.wav", "Snake-Damage.wav"]:
		var desktop_path: String = DESKTOP_DIR.path_join(name)
		var project_path: String = "res://Assets/Audio/" + name
		if FileAccess.get_file_as_bytes(desktop_path) != FileAccess.get_file_as_bytes(project_path):
			errors.append(name + " must be restored to the original Desktop file")
	if FileAccess.file_exists("res://Assets/Audio/Buzzard-Interact.wav") or FileAccess.file_exists("res://Assets/Audio/Buzzard-Damage.wav"):
		errors.append("Buzzard sounds must stay unwired unless Bryson asks")


func _check_battle(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	var battle: BattleController = game as BattleController
	var sounds: BattleCombatSounds = game.get_node_or_null("BattleCombatSounds") as BattleCombatSounds
	var battle_ui: BattleUI = game.get_node_or_null("BattleUI") as BattleUI
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var deputy: BattleActor = game.get_node_or_null("Deputy") as BattleActor
	if battle == null or sounds == null or battle_ui == null or sheriff == null or deputy == null:
		errors.append("Sprite/Snake/Dodge test must keep battle sounds, UI, Sheriff, and Deputy")
		game.queue_free()
		return

	_check_actor_sprite(sheriff, errors, "Sheriff")
	_check_actor_sprite(deputy, errors, "Deputy")

	var snake_encounter: Resource = load("res://Resources/BattleEncounters/FirstSnakeEncounter.tres")
	battle.start_battle(1, snake_encounter)
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Sprite/Snake/Dodge test must reach a player turn")
		game.queue_free()
		return

	var snake: BattleActor = _first_enemy(battle, "snake")
	if snake == null:
		errors.append("Sprite/Snake/Dodge test must have a living Snake")
		game.queue_free()
		return

	sounds.clear_played_paths()
	_click_actor(game, snake)
	await process_frame
	await process_frame
	if sounds.last_played_path() != "res://Assets/Audio/Snake-Interact.wav":
		errors.append("Clicking a Snake must still play Snake-Interact.wav")
	if absf(sounds.interact_volume_linear() - 0.9) > 0.02:
		errors.append("Snake interact must play slightly quieter than original volume")
	if GameClickSounds.playing_count() != 1:
		errors.append("Snake interact must still play only one click sound")

	battle_ui.show_damage(snake, {"missed": true, "dodged": false})
	if _latest_floater(snake) != "MISS":
		errors.append("A real miss must still show MISS")
	battle_ui.show_damage(snake, {"missed": true, "dodged": true})
	if _latest_floater(snake) != "Dodge":
		errors.append("A dodge miss must show Dodge")

	game.queue_free()
	await process_frame

	game = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	battle = game as BattleController
	sounds = game.get_node_or_null("BattleCombatSounds") as BattleCombatSounds
	if battle == null or sounds == null:
		errors.append("Buzzard click check must reload the battle scene")
		game.queue_free()
		return

	var buzzard_wave: Resource = load("res://Resources/BattleWaves/DesertThreeBuzzards.tres")
	var encounter: Resource = load("res://Resources/BattleEncounters/FirstSnakeEncounter.tres")
	if encounter == null or buzzard_wave == null:
		errors.append("Buzzard click check must load a Buzzard wave")
		game.queue_free()
		return
	var buzzard_encounter: Resource = encounter.duplicate()
	buzzard_encounter.set("wave_1", buzzard_wave)
	battle.start_battle(1, buzzard_encounter)
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Buzzard click check must reach a player turn")
		game.queue_free()
		return
	var buzzard: BattleActor = _first_enemy(battle, "buzzard")
	if buzzard == null:
		errors.append("Buzzard click check must spawn a Buzzard")
		game.queue_free()
		return
	sounds.clear_played_paths()
	_click_actor(game, buzzard)
	await process_frame
	await process_frame
	if sounds.last_played_path() != "":
		errors.append("Clicking a Buzzard must not play a Snake or Sheriff sound")

	game.queue_free()


func _check_actor_sprite(actor: BattleActor, errors: PackedStringArray, actor_name: String) -> void:
	if actor == null:
		errors.append(actor_name + " must stay in the battle scene")
		return
	var sprite: AnimatedSprite2D = actor.get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		errors.append(actor_name + " must keep an AnimatedSprite2D")
		return
	var texture: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, 0)
	if texture == null:
		errors.append(actor_name + " must keep a frame texture")
		return
	var image: Image = texture.get_image()
	if image == null or image.get_pixel(0, 0).a > 0.01:
		errors.append(actor_name + " must keep transparent sprite corners")


func _latest_floater(actor: BattleActor) -> String:
	var latest: String = ""
	for child in actor.get_children():
		if child is Label:
			latest = (child as Label).text
	return latest


func _first_enemy(battle: BattleController, unit_id: String) -> BattleActor:
	for enemy in battle.enemy_actors:
		if enemy != null and enemy.unit_data != null and enemy.unit_data.id == unit_id and not enemy.is_defeated():
			return enemy
	return null


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor):
			return true
		await process_frame
	return false


func _click_actor(game: Node, actor: BattleActor) -> void:
	var camera: Camera2D = game.get_node_or_null("Camera2D") as Camera2D
	if camera == null or actor == null:
		return
	var viewport_size: Vector2 = root.get_visible_rect().size
	var screen: Vector2 = (actor.global_position - camera.get_screen_center_position()) * camera.zoom + viewport_size * 0.5
	_click_at(screen)


func _click_at(viewport_position: Vector2) -> void:
	var position: Vector2 = _window_position(viewport_position)
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	Input.parse_input_event(motion)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = position
	press.global_position = position
	Input.parse_input_event(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = position
	release.global_position = position
	Input.parse_input_event(release)


func _window_position(viewport_position: Vector2) -> Vector2:
	var viewport_size: Vector2 = root.get_visible_rect().size
	var window_size: Vector2 = Vector2(DisplayServer.window_get_size())
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0 or window_size.x <= 0.0 or window_size.y <= 0.0:
		return viewport_position
	return Vector2(
		viewport_position.x * window_size.x / viewport_size.x,
		viewport_position.y * window_size.y / viewport_size.y
	)


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("SPRITE_SNAKE_DODGE_FEEDBACK_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("SPRITE_SNAKE_DODGE_FEEDBACK_TEST: " + e)
		quit(1)
