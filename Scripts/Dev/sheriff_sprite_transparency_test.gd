extends SceneTree

## Headless Sheriff/Deputy transparency test — run:
## Godot --path . --headless -s res://Scripts/Dev/sheriff_sprite_transparency_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	for path in [
		"res://Assets/Characters/Sheriff/Updated/sheriff walk right.png",
		"res://Assets/Characters/Sheriff/Updated/sheriff walk left.png",
		"res://Assets/Characters/Sheriff/Updated/sheriff walk front.png",
		"res://Assets/Characters/Sheriff/Updated/sheriff walk back.png",
	]:
		_check_sheet(path, errors)

	var frames: SpriteFrames = load("res://Resources/SheriffFrames.tres") as SpriteFrames
	if frames == null:
		errors.append("SheriffFrames.tres must load")
		_finish(errors)
		return
	_check_frame_corner(frames, "SheriffIdle", errors)
	_check_frame_corner(frames, "SheriffWalk", errors)
	_check_frame_corner(frames, "SheriffWalkRight", errors)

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
	if battle != null:
		battle.start_battle()
		await process_frame
		await process_frame

	_check_actor_sprite(game.get_node_or_null("Sheriff") as BattleActor, errors, "Sheriff")
	_check_actor_sprite(game.get_node_or_null("Deputy") as BattleActor, errors, "Deputy")

	game.queue_free()
	_finish(errors)


func _check_sheet(path: String, errors: PackedStringArray) -> void:
	var texture: Texture2D = load(path) as Texture2D
	if texture == null:
		errors.append("Walk sheet must load: " + path)
		return
	var image: Image = texture.get_image()
	if image == null:
		errors.append("Walk sheet must provide an image: " + path)
		return
	if image.get_pixel(0, 0).a > 0.01:
		errors.append("Walk sheet corners must be transparent: " + path)
	var opaque_bg: int = 0
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var color: Color = image.get_pixel(x, y)
			if color.a > 0.99 and color.r > 0.64 and color.r < 0.67 and color.g > 0.60 and color.g < 0.63 and color.b > 0.54 and color.b < 0.57:
				opaque_bg += 1
	if opaque_bg > 0:
		errors.append("Walk sheet must not keep the opaque grey background: " + path)


func _check_frame_corner(frames: SpriteFrames, anim_name: String, errors: PackedStringArray) -> void:
	if not frames.has_animation(anim_name) or frames.get_frame_count(anim_name) < 1:
		errors.append(anim_name + " must keep frames")
		return
	var texture: Texture2D = frames.get_frame_texture(anim_name, 0)
	if texture == null:
		errors.append(anim_name + " must keep a frame texture")
		return
	var image: Image = texture.get_image()
	if image == null:
		errors.append(anim_name + " frame must provide an image")
		return
	if image.get_pixel(0, 0).a > 0.01:
		errors.append(anim_name + " frame corners must be transparent")


func _check_actor_sprite(actor: BattleActor, errors: PackedStringArray, name: String) -> void:
	if actor == null:
		errors.append(name + " must stay in the battle scene")
		return
	var sprite: AnimatedSprite2D = actor.get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		errors.append(name + " must keep an AnimatedSprite2D")
		return
	_check_frame_corner(sprite.sprite_frames, sprite.animation, errors)


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("SHERIFF_SPRITE_TRANSPARENCY_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("SHERIFF_SPRITE_TRANSPARENCY_TEST: " + e)
		quit(1)
