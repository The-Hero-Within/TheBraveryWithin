extends SceneTree

## Headless monster placeholder sprite test — run:
## Godot --path . --headless -s res://Scripts/Dev/monster_placeholder_sprite_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	_check_placeholder("res://Assets/Characters/Coyote/coyote.png", errors)
	_check_placeholder("res://Assets/Characters/Buzzard/buzzard.png", errors)
	_check_placeholder("res://Assets/Characters/Skeleton/skeleton.png", errors)

	var snake_idle: Texture2D = load("res://Assets/Characters/Snake/SnakeIdle.png") as Texture2D
	if snake_idle == null or snake_idle.get_width() != 416 or snake_idle.get_height() != 32:
		errors.append("Snake must keep SnakeIdle.png")

	_check_actor_scene("res://Scenes/BattleActors/CoyoteBattleActor.tscn", "CoyoteSprite", "CoyoteIdle", "res://Assets/Characters/Coyote/coyote.png", errors)
	_check_actor_scene("res://Scenes/BattleActors/BuzzardBattleActor.tscn", "BuzzardSprite", "BuzzardIdle", "res://Assets/Characters/Buzzard/buzzard.png", errors)
	_check_actor_scene("res://Scenes/BattleActors/SkeletonBattleActor.tscn", "SkeletonSprite", "SkeletonIdle", "res://Assets/Characters/Skeleton/skeleton.png", errors)
	_check_snake_scene(errors)
	_check_player_scene("res://Scenes/BattleActors/SheriffBattleActor.tscn", "SheriffSprite", "SheriffIdle", errors)
	_check_player_scene("res://Scenes/BattleActors/DeputyBattleActor.tscn", "DeputySprite", "DeputyIdle", errors)
	_check_player_scene("res://Scenes/BattleActors/MissyBattleActor.tscn", "MissySprite", "SheriffIdle", errors)

	if UILayoutConstants.BATTLE_SPRITE_SCALE != 1.0:
		errors.append("Sheriff and Deputy must stay at native size so camera zoom supplies the 2x art scale")
	if UILayoutConstants.SHERIFF_FRAME_SIZE != 64.0:
		errors.append("Sheriff frame size must stay 64 so monster placeholders can match it")
	if UILayoutConstants.BATTLE_CAMERA_ZOOM != Vector2(2, 2):
		errors.append("Battle camera zoom must stay 2 so a 64x64 world sprite shows at 128x128")

	await _check_live_actors(errors)
	_finish(errors)


func _check_placeholder(path: String, errors: PackedStringArray) -> void:
	var texture: Texture2D = load(path) as Texture2D
	if texture == null:
		errors.append("Placeholder must load: " + path)
		return
	if texture.get_width() != 16 or texture.get_height() != 16:
		errors.append(path + " must stay 16x16")
	var image: Image = texture.get_image()
	if image == null:
		errors.append(path + " must provide an image")
		return
	if image.get_pixel(0, 0).a > 0.01:
		errors.append(path + " must keep a transparent background")


func _check_actor_scene(scene_path: String, sprite_name: String, idle_name: String, texture_path: String, errors: PackedStringArray) -> void:
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		errors.append("Failed to load " + scene_path)
		return
	var actor: Node = packed.instantiate()
	var sprite: AnimatedSprite2D = actor.get_node_or_null(sprite_name) as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		errors.append(scene_path + " must keep " + sprite_name)
		actor.free()
		return
	if sprite.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
		errors.append(sprite_name + " must use nearest filtering so the placeholder stays crisp")
	if sprite.scale != Vector2.ONE:
		errors.append(sprite_name + " must stay at native scale")
	if not sprite.sprite_frames.has_animation(idle_name):
		errors.append(sprite_name + " must play " + idle_name)
	elif sprite.sprite_frames.get_frame_count(idle_name) != 1:
		errors.append(sprite_name + " placeholder must use one 16x16 frame")
	else:
		var frame: Texture2D = sprite.sprite_frames.get_frame_texture(idle_name, 0)
		if frame == null or frame.get_width() != 16 or frame.get_height() != 16:
			errors.append(sprite_name + " frame must be 16x16")
		if frame != null and frame.resource_path != texture_path and not str(frame.resource_path).begins_with(texture_path):
			var atlas := frame as AtlasTexture
			if atlas == null or atlas.atlas == null or atlas.atlas.resource_path != texture_path:
				if frame.resource_path != texture_path:
					errors.append(sprite_name + " must use " + texture_path)
	if sprite.modulate != Color(1, 1, 1, 1):
		errors.append(sprite_name + " must show the placeholder colors without a tint")
	actor.free()


func _check_snake_scene(errors: PackedStringArray) -> void:
	var packed: PackedScene = load("res://Scenes/BattleActors/SnakeBattleActor.tscn") as PackedScene
	if packed == null:
		errors.append("Failed to load SnakeBattleActor.tscn")
		return
	var actor: Node = packed.instantiate()
	var sprite: AnimatedSprite2D = actor.get_node_or_null("SnakeSprite") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation("SnakeIdle"):
		errors.append("Snake must keep SnakeIdle")
		actor.free()
		return
	var frame: Texture2D = sprite.sprite_frames.get_frame_texture("SnakeIdle", 0)
	if frame == null or frame.get_width() != 32 or frame.get_height() != 32:
		errors.append("Snake must keep its previous 32x32 idle frames")
	var atlas := frame as AtlasTexture
	if atlas == null or atlas.atlas == null or atlas.atlas.resource_path != "res://Assets/Characters/Snake/SnakeIdle.png":
		errors.append("Snake must keep SnakeIdle.png")
	actor.free()


func _check_player_scene(scene_path: String, sprite_name: String, idle_name: String, errors: PackedStringArray) -> void:
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		errors.append("Failed to load " + scene_path)
		return
	var actor: Node = packed.instantiate()
	var sprite: AnimatedSprite2D = actor.get_node_or_null(sprite_name) as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(idle_name):
		errors.append(sprite_name + " must keep " + idle_name)
	if sprite_name == "DeputySprite" and sprite != null and sprite.modulate != Color(1, 1, 1, 1):
		errors.append("DeputySprite must show his own art with no blue tint")
	actor.free()


func _check_live_actors(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var battle: BattleController = game as BattleController
	if battle == null:
		errors.append("game.tscn root must stay BattleController")
		game.queue_free()
		return
	if battle.camera == null or battle.camera.zoom != Vector2(2, 2):
		errors.append("Battle camera zoom must stay 2")

	_check_live_sprite(game.get_node_or_null("Snake") as BattleActor, "SnakeIdle", 32, 2.0, errors, "Intro Snake")
	_check_live_sprite(game.get_node_or_null("Sheriff") as BattleActor, "SheriffIdle", 64, 1.0, errors, "Sheriff")
	_check_live_sprite(game.get_node_or_null("Deputy") as BattleActor, "DeputyIdle", 64, 1.0, errors, "Deputy")
	_check_live_sprite(game.get_node_or_null("Missy") as BattleActor, "SheriffIdle", 64, 1.0, errors, "Missy")
	var missy_actor: BattleActor = game.get_node_or_null("Missy") as BattleActor
	var missy_sprite: AnimatedSprite2D = missy_actor.get_sprite() if missy_actor != null else null
	if missy_sprite == null or missy_sprite.modulate.r < 0.95 or missy_sprite.modulate.g > 0.90 or missy_sprite.modulate.b < 0.80:
		errors.append("Missy must use the Sheriff sprite tinted slightly pink")

	await _check_spawned_actor("res://Scenes/BattleActors/CoyoteBattleActor.tscn", "CoyoteIdle", 16, 4.0, errors, "Coyote")
	await _check_spawned_actor("res://Scenes/BattleActors/BuzzardBattleActor.tscn", "BuzzardIdle", 16, 4.0, errors, "Buzzard")
	await _check_spawned_actor("res://Scenes/BattleActors/SkeletonBattleActor.tscn", "SkeletonIdle", 16, 4.0, errors, "Skeleton")
	await _check_spawned_actor("res://Scenes/BattleActors/SnakeBattleActor.tscn", "SnakeIdle", 32, 2.0, errors, "Snake")
	game.queue_free()


func _check_spawned_actor(scene_path: String, idle_name: String, frame_size: int, expected_scale: float, errors: PackedStringArray, label: String) -> void:
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		errors.append("Failed to load " + scene_path)
		return
	var actor: BattleActor = packed.instantiate() as BattleActor
	root.add_child(actor)
	await process_frame
	_check_live_sprite(actor, idle_name, frame_size, expected_scale, errors, label)
	actor.queue_free()
	await process_frame


func _check_live_sprite(actor: BattleActor, idle_name: String, frame_size: int, expected_scale: float, errors: PackedStringArray, label: String) -> void:
	if actor == null:
		errors.append(label + " must stay in the battle scene")
		return
	var sprite: AnimatedSprite2D = actor.get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		errors.append(label + " must keep an AnimatedSprite2D")
		return
	if sprite.scale != Vector2(expected_scale, expected_scale):
		errors.append(label + " sprite scale must be " + str(expected_scale))
	if not sprite.sprite_frames.has_animation(idle_name):
		errors.append(label + " must play " + idle_name)
		return
	var frame: Texture2D = sprite.sprite_frames.get_frame_texture(idle_name, 0)
	if frame == null or frame.get_width() != frame_size or frame.get_height() != frame_size:
		errors.append(label + " frame must stay " + str(frame_size) + "x" + str(frame_size))
	if expected_scale != 1.0 and sprite.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
		errors.append(label + " must use nearest filtering so the scaled pixels stay crisp")
	var drawn: Vector2 = Vector2(frame_size, frame_size) * sprite.scale * Vector2(2, 2)
	if drawn != Vector2(128, 128):
		errors.append(label + " must show at 128x128 on the 960x540 canvas, matching Sheriff")
	if actor.is_in_group("battle_enemies") and actor.health_bar != null:
		var sprite_bottom: float = sprite.position.y + float(frame_size) * sprite.scale.y * 0.5
		if actor.health_bar.position.y <= sprite_bottom:
			errors.append(label + " health bar must sit under the scaled sprite")


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("MONSTER_PLACEHOLDER_SPRITE_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("MONSTER_PLACEHOLDER_SPRITE_TEST: " + e)
		quit(1)
