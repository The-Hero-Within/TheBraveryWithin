extends SceneTree

## Windowed Missy playtest — run:
## Godot --path . -s res://Scripts/Dev/missy_playtest.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		push_error("MISSY_PLAYTEST: Failed to load game.tscn")
		quit(1)
		return
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var battle: BattleController = game as BattleController
	if battle == null:
		push_error("MISSY_PLAYTEST: game.tscn root is not BattleController")
		quit(1)
		return
	battle.start_battle()
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Playtest must reach a player turn")
		_finish(errors)
		return
	var missy: BattleActor = game.get_node_or_null("Missy") as BattleActor
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var enemy: BattleActor = battle.enemy_actors[0] if battle.enemy_actors.size() > 0 else null
	if missy == null or sheriff == null or enemy == null:
		errors.append("Playtest must find Missy, Sheriff, and an enemy")
		_finish(errors)
		return
	if missy.unit_data.max_hp != 75 or not is_equal_approx(missy.unit_data.crit_chance, 0.05):
		errors.append("Playtest Missy must have 75 HP and 5% crit")
	if missy.position.distance_to(Vector2(182, 296)) > 0.5:
		errors.append("Playtest Missy must stand on PlayerPoint3")
	var sprite: AnimatedSprite2D = missy.get_sprite()
	if sprite == null or sprite.modulate.g > 0.90 or sprite.modulate.b >= 1.0:
		errors.append("Playtest Missy must use the Sheriff sprite tinted slightly pink")
	battle.current_actor = missy
	battle.pending_attacker = missy
	battle.menu_mode = "moves"
	battle.battle_ui.show_move_buttons(missy.unit_data.moves, missy)
	await process_frame
	var listed: PackedStringArray = battle.battle_ui.listed_move_texts()
	if listed.size() != 3 or listed[2] != "3. Dazzle (Passive)":
		errors.append("Playtest Attack list must show Dazzle (Passive)")
	battle.battle_ui.click_listed_move(2)
	await process_frame
	var desc: Label = battle.battle_ui.get_node_or_null("%DescriptionLabel") as Label
	if desc == null or not desc.text.contains("Dazed"):
		errors.append("Playtest Dazzle click must show what it does")
	sheriff.current_hp = 40
	sheriff.clear_all_statuses()
	var bandage: BattleMoveData = missy.unit_data.moves[1]
	var minigame: MiniGame = game.get_node_or_null("MiniGame") as MiniGame
	# Read the heal as it lands: a snake can bite the Sheriff before the next menu.
	var healed_hp: Array[int] = []
	battle.move_finished.connect(func(_a, _t, _m, _r) -> void: healed_hp.append(sheriff.current_hp))
	battle.use_move(missy, sheriff, bandage, false)
	var started: int = Time.get_ticks_msec()
	while minigame != null and not minigame.visible and float(Time.get_ticks_msec() - started) / 1000.0 < 2.0:
		await process_frame
	if minigame == null or not minigame.visible:
		errors.append("Bandage Up must open the slider minigame")
		_finish(errors)
		return
	minigame.complete_perfect()
	var finished: int = Time.get_ticks_msec()
	while battle.menu_mode == "busy" and float(Time.get_ticks_msec() - finished) / 1000.0 < 6.0:
		await process_frame
	if healed_hp.is_empty() or healed_hp[0] != 58:
		errors.append("A perfect Bandage Up with no debuff must heal 18")
	_finish(errors)


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 8.0:
		if battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode == "main":
			return true
		await process_frame
	return false


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("MISSY_PLAYTEST: OK")
		quit()
	else:
		for e in errors:
			push_error("MISSY_PLAYTEST: " + e)
		quit(1)
