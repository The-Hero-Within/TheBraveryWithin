extends SceneTree

## Headless Free Roam Sheriff sprite test — run:
## Godot --path . --headless -s res://Scripts/Dev/free_roam_sheriff_sprites_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	if FileAccess.file_exists("res://Assets/Characters/Sheriff/SheriffIdle.png"):
		errors.append("Old SheriffIdle.png should stay unused")
	if FileAccess.file_exists("res://Assets/Characters/Sheriff/SheriffWalk.png"):
		errors.append("Old SheriffWalk.png should stay unused")

	var scene_text: String = FileAccess.get_file_as_string("res://Scenes/FreeRoam.tscn")
	if scene_text.contains("SheriffIdle.png") or scene_text.contains("SheriffWalk.png"):
		errors.append("FreeRoam.tscn must not reference the missing idle or walk files")
	if not scene_text.contains("res://Resources/FreeRoamSheriffFrames.tres"):
		errors.append("FreeRoam.tscn must use FreeRoamSheriffFrames.tres")

	var frames: SpriteFrames = load("res://Resources/FreeRoamSheriffFrames.tres") as SpriteFrames
	if frames == null:
		errors.append("FreeRoamSheriffFrames.tres must load")
		_finish(errors)
		return
	for anim_name in ["idle", "walk", "walk_right", "walk_left", "walk_front", "walk_back"]:
		if not frames.has_animation(anim_name):
			errors.append("Free Roam Sheriff frames must keep " + anim_name)
	_expect_sheet(errors, frames, "idle", "sheriff walk right.png")
	_expect_sheet(errors, frames, "walk_right", "sheriff walk right.png")
	_expect_sheet(errors, frames, "walk_left", "sheriff walk left.png")
	_expect_sheet(errors, frames, "walk_front", "sheriff walk front.png")
	_expect_sheet(errors, frames, "walk_back", "sheriff walk back.png")

	var packed: PackedScene = load("res://Scenes/FreeRoam.tscn") as PackedScene
	if packed == null:
		errors.append("FreeRoam.tscn must load")
		_finish(errors)
		return
	var free_roam: Node = packed.instantiate()
	root.add_child(free_roam)
	await process_frame
	await process_frame

	var sprite: AnimatedSprite2D = free_roam.get_node_or_null("Player/Sprite") as AnimatedSprite2D
	var controller: FreeRoamController = free_roam as FreeRoamController
	if sprite == null or controller == null or sprite.sprite_frames == null:
		errors.append("Free Roam must keep the player AnimatedSprite2D")
		_finish(errors)
		return
	if sprite.animation != "idle":
		errors.append("Free Roam must start on the current Sheriff idle")
	_expect_sheet(errors, sprite.sprite_frames, "idle", "sheriff walk right.png")

	_press_action("move_right")
	controller._physics_process(0.016)
	if sprite.animation != "walk_right":
		errors.append("Free Roam must play the right walk sheet when moving right")
	_release_action("move_right")

	_press_action("move_left")
	controller._physics_process(0.016)
	if sprite.animation != "walk_left":
		errors.append("Free Roam must play the left walk sheet when moving left")
	if sprite.flip_h:
		errors.append("Free Roam left walk must use the left sheet instead of flipping")
	_release_action("move_left")

	_press_action("move_down")
	controller._physics_process(0.016)
	if sprite.animation != "walk_front":
		errors.append("Free Roam must play the front walk sheet when moving down")
	_release_action("move_down")

	_press_action("move_up")
	controller._physics_process(0.016)
	if sprite.animation != "walk_back":
		errors.append("Free Roam must play the back walk sheet when moving up")
	_release_action("move_up")

	controller._physics_process(0.016)
	if sprite.animation != "idle":
		errors.append("Free Roam must return to idle when movement stops")

	free_roam.queue_free()
	_finish(errors)


func _expect_sheet(errors: PackedStringArray, frames: SpriteFrames, anim_name: String, sheet_name: String) -> void:
	if frames == null or not frames.has_animation(anim_name) or frames.get_frame_count(anim_name) < 1:
		errors.append(anim_name + " must have frames")
		return
	var texture: Texture2D = frames.get_frame_texture(anim_name, 0)
	var path: String = ""
	if texture is AtlasTexture:
		var atlas := (texture as AtlasTexture).atlas
		if atlas != null:
			path = atlas.resource_path
	elif texture != null:
		path = texture.resource_path
	if not path.ends_with(sheet_name):
		errors.append(anim_name + " must use " + sheet_name)


func _press_action(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.action_press(action)


func _release_action(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = false
	Input.parse_input_event(event)
	Input.action_release(action)


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("FREE_ROAM_SHERIFF_SPRITES_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("FREE_ROAM_SHERIFF_SPRITES_TEST: " + e)
		quit(1)
