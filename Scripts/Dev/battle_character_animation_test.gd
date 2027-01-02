extends SceneTree

## Headless character animation test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_character_animation_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	_check_live_names(errors)
	await _check_missing_animations_keep_today(errors)
	await _check_in_memory_poses(errors)
	await _check_pause_holds_frames(errors)
	_finish(errors)


func _check_live_names(errors: PackedStringArray) -> void:
	var sheriff: BattleUnitData = load("res://Resources/BattleUnits/Sheriff.tres") as BattleUnitData
	var deputy: BattleUnitData = load("res://Resources/BattleUnits/Deputy.tres") as BattleUnitData
	var coyote: BattleUnitData = load("res://Resources/BattleUnits/Coyote.tres") as BattleUnitData
	if sheriff == null or sheriff.idle_animation != "SheriffIdle" or sheriff.walk_animation != "SheriffWalkRight":
		errors.append("Sheriff idle and walk names must come from Sheriff.tres")
	if deputy == null or deputy.idle_animation != "DeputyIdle" or deputy.damage_animation != "DeputyDamage" or deputy.walk_animation != "DeputyWalk":
		errors.append("Deputy idle, walk, and damage names must come from Deputy.tres")
	if deputy != null and (deputy.death_animation != "DeputyDeath" or deputy.scared_animation != "DeputyScared"):
		errors.append("Deputy death and scared names must come from Deputy.tres")
	if coyote == null or coyote.idle_animation != "CoyoteIdle":
		errors.append("Coyote idle name must come from Coyote.tres")
	if sheriff != null and (sheriff.damage_animation != "SheriffDamage" or sheriff.death_animation != "SheriffDefeat" or sheriff.scared_animation != "SheriffScared"):
		errors.append("Sheriff damage, death, and scared names must come from Sheriff.tres")


func _check_missing_animations_keep_today(errors: PackedStringArray) -> void:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var battle: BattleController = game as BattleController
	battle.start_battle()
	await process_frame
	await process_frame
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var deputy: BattleActor = game.get_node_or_null("Deputy") as BattleActor
	if sheriff == null or deputy == null:
		errors.append("Live animation check must find Sheriff and Deputy")
		game.queue_free()
		return
	if sheriff.get_idle_animation_name() != StringName("SheriffIdle"):
		errors.append("Sheriff idle must stay SheriffIdle")
	if sheriff.get_walk_animation_name() != StringName("SheriffWalkRight"):
		errors.append("Sheriff walk must stay SheriffWalkRight from character data")
	if deputy.get_walk_animation_name() != StringName("DeputyWalk"):
		errors.append("Deputy walk must be DeputyWalk from character data")
	var sheriff_sprite: AnimatedSprite2D = sheriff.get_sprite()
	if sheriff_sprite == null or sheriff_sprite.animation != StringName("SheriffIdle"):
		errors.append("Sheriff must still open battle on SheriffIdle")
	# Missy has no damage or death sheets yet, so she shows what missing art does.
	var missy: BattleActor = game.get_node_or_null("Missy") as BattleActor
	if missy == null:
		errors.append("Live animation check must find Missy")
		game.queue_free()
		return
	var missy_sprite: AnimatedSprite2D = missy.get_sprite()
	var started: int = Time.get_ticks_msec()
	missy.play_damage()
	if Time.get_ticks_msec() - started > 50:
		errors.append("Missing damage art must not add a wait")
	if missy_sprite != null and missy_sprite.animation != StringName("SheriffIdle"):
		errors.append("Missing damage art must leave the unit on idle")
	var death_started: int = Time.get_ticks_msec()
	var played_death: bool = await missy.play_death()
	if played_death:
		errors.append("Missing death art must not play a death pose")
	if Time.get_ticks_msec() - death_started > 50:
		errors.append("Missing death art must return immediately")
	if not missy.visible:
		errors.append("Death playback must leave hiding to a separate step")
	game.queue_free()
	await process_frame


func _check_in_memory_poses(errors: PackedStringArray) -> void:
	var host := Node2D.new()
	root.add_child(host)
	var actor := _actor_with_frames(true)
	host.add_child(actor)
	await process_frame
	actor.play_idle()
	var sprite: AnimatedSprite2D = actor.get_sprite()
	if sprite == null or sprite.animation != StringName("TestIdle") or not sprite.is_playing():
		errors.append("Idle must play the data idle name")
	if sprite != null and sprite.sprite_frames.get_frame_count("TestIdle") != 3:
		errors.append("Idle must accept any frame count")
	await _wait_seconds(0.45)
	if sprite != null and sprite.animation != StringName("TestIdle"):
		errors.append("Idle must keep looping")

	var damage_started: int = Time.get_ticks_msec()
	actor.play_damage()
	if Time.get_ticks_msec() - damage_started > 50:
		errors.append("Damage must start without waiting")
	if sprite.animation != StringName("TestDamage"):
		errors.append("A landed-hit pose must play the damage animation")
	await _wait_seconds(0.12)
	actor.play_damage()
	if sprite.animation != StringName("TestDamage") or sprite.frame != 0:
		errors.append("A rapid hit must restart the damage animation")
	await _wait_seconds(0.55)
	if sprite.animation != StringName("TestIdle"):
		errors.append("Damage must return to idle")

	var color_before_scared: Color = sprite.modulate
	BattleBravery.lose(actor, 100)
	if actor.current_bp != 0 or sprite.animation != StringName("TestScared"):
		errors.append("Bravery 0 must loop the scared pose in place of idle")
	if sprite.modulate != color_before_scared:
		errors.append("Scared must use the sheet color and must not add a tint")
	actor.play_damage()
	await _wait_seconds(0.55)
	if sprite.animation != StringName("TestScared"):
		errors.append("Damage must return to scared while Bravery is 0")
	BattleBravery.gain(actor, 8)
	if sprite.animation != StringName("TestIdle"):
		errors.append("Scared must end when Bravery rises")

	actor.current_hp = 0
	actor.play_damage()
	if sprite.animation != StringName("TestDamage"):
		errors.append("A killing hit must still play damage")
	var played_death: bool = await actor.play_death()
	if not played_death:
		errors.append("Death art must play once")
	if sprite.animation != StringName("TestDeath") or sprite.frame != sprite.sprite_frames.get_frame_count("TestDeath") - 1:
		errors.append("Death must end on the collapsed last frame")
	if sprite.is_playing():
		errors.append("Death must finish on the collapsed frame before the body is hidden")
	if not actor.visible:
		errors.append("Death playback must finish before the body is hidden")
	actor.visible = false
	if actor.visible:
		errors.append("The collapsed body must disappear after death")
	actor.current_hp = actor.unit_data.max_hp
	BattleBravery.fill(actor)
	actor.visible = true
	actor.clear_death_hold()
	actor.play_idle()
	if sprite.animation != StringName("TestIdle") or not actor.visible:
		errors.append("Revival must bring the character back to idle")

	var enemy := _actor_with_frames(false)
	host.add_child(enemy)
	await process_frame
	enemy.current_bp = 0
	enemy.play_idle()
	var enemy_sprite: AnimatedSprite2D = enemy.get_sprite()
	if enemy_sprite == null or enemy_sprite.animation != StringName("TestIdle"):
		errors.append("Enemies must not use the scared pose")

	host.queue_free()
	await process_frame


func _check_pause_holds_frames(errors: PackedStringArray) -> void:
	var host := Node2D.new()
	root.add_child(host)
	var actor := _actor_with_frames(true)
	host.add_child(actor)
	await process_frame
	actor.play_idle()
	await _wait_seconds(0.2)
	var sprite: AnimatedSprite2D = actor.get_sprite()
	paused = true
	await process_frame
	await process_frame
	var held_frame: int = sprite.frame
	var held_anim: StringName = sprite.animation
	await _wait_seconds(0.35)
	if sprite.animation != held_anim or sprite.frame != held_frame:
		errors.append("Settings pause must freeze the current battle pose")
	paused = false
	await process_frame
	await _wait_seconds(0.35)
	if sprite.animation != StringName("TestIdle"):
		errors.append("Idle must resume after pause")
	host.queue_free()
	await process_frame


func _actor_with_frames(friendly: bool) -> BattleActor:
	var actor := BattleActor.new()
	actor.unit_data = BattleUnitData.new()
	actor.unit_data.display_name = "Tester"
	actor.unit_data.max_hp = 20
	actor.unit_data.max_bp = 100
	actor.unit_data.idle_animation = "TestIdle"
	actor.unit_data.damage_animation = "TestDamage"
	actor.unit_data.death_animation = "TestDeath"
	actor.unit_data.scared_animation = "TestScared"
	actor.current_hp = 20
	actor.current_bp = 100
	if friendly:
		actor.add_to_group("battle_players")
	else:
		actor.add_to_group("battle_enemies")
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = _memory_frames()
	sprite.animation = "TestIdle"
	actor.add_child(sprite)
	return actor


func _memory_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	_add_anim(frames, "TestIdle", [Color.WHITE, Color.GRAY, Color.BLACK], 8.0, true)
	_add_anim(frames, "TestDamage", [Color.RED, Color.ORANGE, Color.YELLOW], 10.0, false)
	_add_anim(frames, "TestDeath", [Color.BLUE, Color.PURPLE], 8.0, false)
	_add_anim(frames, "TestScared", [Color.GREEN, Color.CYAN], 8.0, true)
	return frames


func _add_anim(frames: SpriteFrames, anim_name: String, colors: Array, fps: float, loop: bool) -> void:
	frames.add_animation(anim_name)
	frames.set_animation_speed(anim_name, fps)
	frames.set_animation_loop(anim_name, loop)
	for color in colors:
		frames.add_frame(anim_name, _solid(color))


func _solid(color: Color) -> Texture2D:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)


func _wait_seconds(seconds: float) -> void:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < seconds:
		await process_frame


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_CHARACTER_ANIMATION: OK")
		quit()
	else:
		for error in errors:
			push_error("BATTLE_CHARACTER_ANIMATION: " + error)
		quit(1)
