extends SceneTree

## Headless attack/dodge minigame timing test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_minigame_timing_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	if not is_equal_approx(BattleMinigameTiming.ANIMATION_SPEED, 0.2):
		errors.append("Minigame animation slowdown must be 0.2")
	if not is_equal_approx(BattleMinigameTiming.COMPLETE_SECONDS, 2.8):
		errors.append("Minigame complete window must be 2.8 seconds")
	if not is_equal_approx(BattleMinigameTiming.DECLARE_PAUSE_SECONDS, 0.15):
		errors.append("Attack declare pause must be 0.15 seconds")
	if not is_equal_approx(BattleDefenseMinigame.WINDOW_SECONDS, 1.0):
		errors.append("Dodge prompt must use the 1 second window")
	if not is_equal_approx(BattleShotRingMinigame.CLOSE_SECONDS, 0.9):
		errors.append("Shot ring close time must be 0.9 seconds")

	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append("Failed to load game.tscn")
		_finish(errors)
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	var bc: BattleController = game as BattleController
	if bc == null:
		errors.append("game.tscn root is not BattleController")
		_finish(errors)
		return

	bc.start_battle()
	if not await _wait_for_player_turn(bc):
		errors.append("Timing test must reach a player turn")
		_finish(errors)
		return

	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var sprite: AnimatedSprite2D = sheriff.get_sprite() if sheriff != null else null
	var enemy: BattleActor = bc.enemy_actors[0] if bc.enemy_actors.size() > 0 else null
	var minigame: MiniGame = game.get_node_or_null("MiniGame") as MiniGame
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	var defense: BattleDefenseMinigame = game.get_node_or_null("BattleDefenseMinigame") as BattleDefenseMinigame
	var speed: BattleAnimationSpeed = game.get_node_or_null("BattleAnimationSpeed") as BattleAnimationSpeed
	if sprite == null or enemy == null or minigame == null or shot_ring == null or defense == null or speed == null:
		errors.append("Timing test must find Sheriff sprite, enemy, minigames, and animation speed")
		_finish(errors)
		return

	var start_hp: int = enemy.current_hp
	var move: BattleMoveData = bc.current_actor.unit_data.moves[0]
	var declared_at: int = Time.get_ticks_msec()
	bc.use_move(bc.current_actor, enemy, move, false)
	await process_frame
	await process_frame
	if shot_ring.is_running() or minigame.visible:
		errors.append("Attack minigame must stay hidden during the 0.15 second declare pause")
	await _wait_seconds(0.05)
	if shot_ring.is_running() or minigame.visible:
		errors.append("Attack minigame must stay hidden during the 0.15 second declare pause")
	var pause_ok: bool = false
	var slowed_during_attack: bool = false
	var minigame_started: bool = false
	var prompt_started: int = 0
	while _elapsed_seconds(declared_at) < 1.2:
		await process_frame
		if shot_ring.is_running():
			minigame_started = true
			prompt_started = Time.get_ticks_msec()
			if _elapsed_seconds(declared_at) >= 0.12:
				pause_ok = true
			if is_equal_approx(sprite.speed_scale, 0.2) and speed.is_slowed():
				slowed_during_attack = true
			if minigame.visible:
				errors.append("Sheriff shot must not open the timing bar")
			break
	if not minigame_started:
		errors.append("Player attack minigame must start after the attack is declared")
	if not pause_ok:
		errors.append("Attack minigame must wait the 0.15 second declare pause")
	if not slowed_during_attack:
		errors.append("On-screen animations must slow to 0.2 before the attack minigame")

	while shot_ring.is_running() and _elapsed_seconds(prompt_started) < 4.0:
		await process_frame
	var attack_window: float = _elapsed_seconds(prompt_started)
	if shot_ring.is_running():
		errors.append("Shot ring minigame must end after the close window")
	if attack_window < 0.85 or attack_window > 1.4:
		errors.append("Shot ring minigame must last about 1.05 seconds before timing out")
	await _wait_seconds(0.3)
	if speed.is_slowed() or not is_equal_approx(sprite.speed_scale, 1.0):
		errors.append("Animations must return to normal speed after an attack minigame timeout")
	if enemy.current_hp != start_hp:
		errors.append("An unfinished attack minigame must count as a miss")

	if not await _wait_for_player_turn(bc) or enemy.is_defeated():
		errors.append("Timing test must reach another player turn after the timeout miss")
		_finish(errors)
		return

	start_hp = enemy.current_hp
	move = bc.current_actor.unit_data.moves[0]
	enemy.unit_data.dodge_chance = 0.0
	for actor in bc.player_actors:
		if actor != null and actor.unit_data != null:
			actor.unit_data.dodge_chance = 0.0
	bc.use_move(bc.current_actor, enemy, move, false)
	var completed_started: bool = false
	var wait_prompt: int = 0
	while not shot_ring.is_running() and wait_prompt < 40:
		await process_frame
		wait_prompt += 1
	if shot_ring.is_running():
		completed_started = true
		shot_ring.complete_perfect()
	if not completed_started:
		errors.append("Completed attack minigame must still open the prompt")
	var fan_rings: BattleFanShotRings = game.get_node_or_null("BattleFanShotRings") as BattleFanShotRings
	var chain_started: int = Time.get_ticks_msec()
	while bc.menu_mode == "busy" and _elapsed_seconds(chain_started) < 8.0:
		if shot_ring.is_running():
			shot_ring.complete_perfect()
		if fan_rings != null and fan_rings.is_running():
			fan_rings.complete_oldest_perfect()
		if minigame.visible:
			minigame.complete_perfect()
		await process_frame
	if speed.is_slowed() or not is_equal_approx(sprite.speed_scale, 1.0):
		errors.append("Animations must return to normal speed after a completed attack minigame")
	if enemy.current_hp >= start_hp:
		errors.append("A completed attack minigame must proceed with the existing damage calculations")

	var dodge_started: int = Time.get_ticks_msec()
	defense.run(sheriff)
	await process_frame
	await process_frame
	if not defense.visible:
		errors.append("Dodge prompt must appear for the defense minigame")
	if defense.prompt_text().length() != 1:
		errors.append("Dodge prompt must show only the required WASD key")
	if not is_equal_approx(sprite.speed_scale, 0.2) or not speed.is_slowed():
		errors.append("On-screen animations must slow to 0.2 before the dodge prompt")
	var dodged: bool = await defense.finished
	var dodge_elapsed: float = _elapsed_seconds(dodge_started)
	if dodged:
		errors.append("An unfinished dodge prompt must not count as a successful dodge")
	if not defense.timed_out():
		errors.append("An unfinished dodge prompt must time out")
	if dodge_elapsed < 0.85 or dodge_elapsed > 1.6:
		errors.append("Dodge prompt must last about 1 second")
	if speed.is_slowed() or not is_equal_approx(sprite.speed_scale, 1.0):
		errors.append("Animations must return to normal speed after a dodge timeout")

	minigame.run("timing_bar")
	await process_frame
	if not minigame.visible:
		errors.append("The timing bar must stay in the game")
	else:
		minigame._resolve(true)
		await _wait_seconds(0.45)

	game.queue_free()
	_finish(errors)


func _wait_for_player_turn(bc: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while bc.battle_active and _elapsed_seconds(started) < 15.0:
		if bc.current_actor != null and bc.player_actors.has(bc.current_actor) and bc.menu_mode != "busy":
			return true
		await process_frame
	return bc.current_actor != null and bc.player_actors.has(bc.current_actor) and bc.menu_mode != "busy"


func _wait_seconds(seconds: float) -> void:
	var started: int = Time.get_ticks_msec()
	while _elapsed_seconds(started) < seconds:
		await process_frame


func _elapsed_seconds(started_msec: int) -> float:
	return float(Time.get_ticks_msec() - started_msec) / 1000.0


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("BATTLE_MINIGAME_TIMING_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_MINIGAME_TIMING_TEST: " + e)
		quit(1)
