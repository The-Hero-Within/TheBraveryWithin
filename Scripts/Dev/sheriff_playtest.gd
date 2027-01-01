extends SceneTree

## Windowed Sheriff/Deputy kit playtest — run:
## Godot --path . -s res://Scripts/Dev/sheriff_playtest.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	await _check_kits_and_encourage_ally(errors)
	await _check_sheriff_combo(errors)
	await _check_deputy_combo(errors)
	await _check_encourage_self(errors)
	_finish(errors)


func _check_kits_and_encourage_ally(errors: PackedStringArray) -> void:
	var battle_setup: Dictionary = await _start_battle(errors, "Kit playtest")
	if battle_setup.is_empty():
		return
	var game: Node = battle_setup["game"]
	var battle: BattleController = battle_setup["battle"]
	var sheriff: BattleActor = battle_setup["sheriff"]
	var deputy: BattleActor = battle_setup["deputy"]
	var enemy: BattleActor = battle_setup["enemy"]
	if sheriff.unit_data.max_hp != 100 or sheriff.current_hp != 100:
		errors.append("Playtest Sheriff must have 100 HP")
	if deputy.unit_data.max_hp != 80 or deputy.current_hp != 80:
		errors.append("Playtest Deputy must have 80 HP")
	if BattleUnitTypes.type_display(sheriff) != "Type: Gunslinger":
		errors.append("Playtest Sheriff must show Type: Gunslinger")
	if BattleUnitTypes.type_display(deputy) != "Type: Deadeye":
		errors.append("Playtest Deputy must show Type: Deadeye")
	battle.battle_ui.show_inspect(sheriff)
	var desc: Label = battle.battle_ui.get_node_or_null("%DescriptionLabel") as Label
	if desc == null or not desc.text.contains("Type: Gunslinger") or not desc.text.contains("HP") or not desc.text.contains("/100"):
		errors.append("Playtest Sheriff inspect must show Type: Gunslinger and 100 HP")
	if desc == null or not desc.text.contains("Fear: ---"):
		errors.append("Playtest Sheriff inspect must keep Fear: ---")
	if desc == null or not desc.text.contains("Quick Draw") or not desc.text.contains("From The Hip") or not desc.text.contains("Fan The Hammer"):
		errors.append("Playtest Sheriff inspect must list Quick Draw, From The Hip, and Fan The Hammer")
	battle.battle_ui.show_inspect(deputy)
	if desc == null or not desc.text.contains("Type: Deadeye") or not desc.text.contains("/80"):
		errors.append("Playtest Deputy inspect must show Type: Deadeye and 80 HP")
	if desc == null or not desc.text.contains("Fear: ---"):
		errors.append("Playtest Deputy inspect must keep Fear: ---")
	if desc == null or not desc.text.contains("Steady Shot") or not desc.text.contains("Aim for the Head") or not desc.text.contains("Encourage"):
		errors.append("Playtest Deputy inspect must list Steady Shot, Aim for the Head, and Encourage")
	battle._return_from_inspect()
	battle.battle_ui.show_move_buttons(sheriff.unit_data.moves, sheriff)
	await process_frame
	var sheriff_listed: PackedStringArray = battle.battle_ui.listed_move_texts()
	if sheriff_listed.size() != 3 or sheriff_listed[0] != "1. Quick Draw" or sheriff_listed[1] != "2. From The Hip" or sheriff_listed[2] != "3. Fan The Hammer":
		errors.append("Sheriff Attack list must show Quick Draw, From The Hip, and Fan The Hammer")
	battle.battle_ui.show_move_buttons(deputy.unit_data.moves, deputy)
	await process_frame
	var deputy_listed: PackedStringArray = battle.battle_ui.listed_move_texts()
	if deputy_listed.size() != 3 or deputy_listed[0] != "1. Steady Shot" or deputy_listed[1] != "2. Aim for the Head" or deputy_listed[2] != "3. Encourage":
		errors.append("Deputy Attack list must show Steady Shot, Aim for the Head, and Encourage")
	BattleStatusApply.apply(enemy, "bleeding", 2)
	enemy.refresh_status_display()
	var display: BattleStatusDisplay = enemy.get_node_or_null("BattleStatusDisplay") as BattleStatusDisplay
	if display == null or not display.shown_text().contains("Bleeding"):
		errors.append("Playtest must show Bleeding on the battlefield")
	sheriff.current_bp = 40
	sheriff.clear_all_statuses()
	var deputy_bp_before: int = deputy.current_bp
	var encourage: BattleMoveData = deputy.unit_data.moves[2]
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	battle.use_move(deputy, sheriff, encourage, false)
	if not await _complete_shot_ring(shot_ring):
		errors.append("Playtest Encourage must open the shot ring")
		game.queue_free()
		return
	if not await _wait_for_encourage(sheriff):
		errors.append("Playtest Encourage on Sheriff must finish")
		game.queue_free()
		return
	if not sheriff.has_status("feels_safe"):
		errors.append("Playtest Encourage must grant Feels Safe")
	if sheriff.current_bp != 58 and not (battle.current_actor == sheriff and sheriff.current_bp >= 50 and sheriff.current_bp <= 56):
		errors.append("Playtest Encourage must grant 18 Bravery")
	if deputy.current_bp > deputy_bp_before:
		errors.append("Playtest Encourage must not change Deputy Bravery")
	if not await _wait_until_idle(battle):
		errors.append("Playtest Encourage on Sheriff must leave the turn")
	game.queue_free()
	await process_frame


func _check_sheriff_combo(errors: PackedStringArray) -> void:
	var battle_setup: Dictionary = await _start_battle(errors, "Sheriff combo playtest")
	if battle_setup.is_empty():
		return
	var game: Node = battle_setup["game"]
	var battle: BattleController = battle_setup["battle"]
	var sheriff: BattleActor = battle_setup["sheriff"]
	var enemy: BattleActor = battle_setup["enemy"]
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	var fan_rings: BattleFanShotRings = game.get_node_or_null("BattleFanShotRings") as BattleFanShotRings
	var quick_draw: BattleMoveData = load("res://Resources/BattleMoves/Quickdraw.tres") as BattleMoveData
	sheriff.unit_data.crit_chance = -1.0
	sheriff.unit_data.weak_chance = -1.0
	enemy.unit_data.dodge_chance = 0.0
	enemy.unit_data.max_hp = 400
	enemy.current_hp = 400
	battle.use_move(sheriff, enemy, quick_draw, false)
	if not await _complete_shot_ring(shot_ring):
		errors.append("Playtest Quick Draw must open the shot ring")
		game.queue_free()
		return
	var saw_from_hip: bool = false
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 5.0:
		if fan_rings != null and fan_rings.spawned_count() > 0:
			errors.append("Fan The Hammer must not combo without a crit")
			break
		if shot_ring.is_running() and enemy.current_hp < 400:
			saw_from_hip = true
			shot_ring.complete_perfect()
			break
		await process_frame
	if not saw_from_hip:
		errors.append("Playtest must combo Sheriff Quick Draw into From The Hip")
		game.queue_free()
		return
	if not await _wait_until_idle(battle):
		errors.append("Playtest Sheriff combo must finish")
	game.queue_free()
	await process_frame


func _check_deputy_combo(errors: PackedStringArray) -> void:
	var battle_setup: Dictionary = await _start_battle(errors, "Deputy combo playtest")
	if battle_setup.is_empty():
		return
	var game: Node = battle_setup["game"]
	var battle: BattleController = battle_setup["battle"]
	var deputy: BattleActor = battle_setup["deputy"]
	var enemy: BattleActor = battle_setup["enemy"]
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	var timing_bar: MiniGame = game.get_node_or_null("MiniGame") as MiniGame
	var steady: BattleMoveData = load("res://Resources/BattleMoves/Shoot.tres") as BattleMoveData
	deputy.unit_data.crit_chance = -1.0
	deputy.unit_data.weak_chance = -1.0
	enemy.unit_data.dodge_chance = 0.0
	enemy.unit_data.max_hp = 400
	enemy.current_hp = 400
	BattleStatusApply.apply(enemy, "bleeding", 2)
	battle.use_move(deputy, enemy, steady, false)
	if not await _complete_shot_ring(shot_ring):
		errors.append("Playtest Steady Shot must open the shot ring")
		game.queue_free()
		return
	var saw_aim: bool = false
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 5.0:
		if timing_bar != null and timing_bar.visible:
			saw_aim = true
			timing_bar.complete_perfect()
			break
		await process_frame
	if not saw_aim:
		errors.append("Playtest must combo Deputy Steady Shot into Aim for the Head when the target is Bleeding")
		game.queue_free()
		return
	if not await _wait_until_idle(battle):
		errors.append("Playtest Deputy combo must finish")
	game.queue_free()
	await process_frame


func _check_encourage_self(errors: PackedStringArray) -> void:
	var battle_setup: Dictionary = await _start_battle(errors, "Deputy self Encourage playtest")
	if battle_setup.is_empty():
		return
	var game: Node = battle_setup["game"]
	var battle: BattleController = battle_setup["battle"]
	var deputy: BattleActor = battle_setup["deputy"]
	var encourage: BattleMoveData = deputy.unit_data.moves[2]
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	deputy.current_bp = 40
	deputy.clear_all_statuses()
	battle.use_move(deputy, deputy, encourage, false)
	if not await _complete_shot_ring(shot_ring):
		errors.append("Playtest Encourage on Deputy himself must open the shot ring")
		game.queue_free()
		return
	if not await _wait_for_encourage(deputy):
		errors.append("Playtest Encourage on Deputy himself must finish")
		game.queue_free()
		return
	if not deputy.has_status("feels_safe"):
		errors.append("Playtest Encourage on Deputy himself must grant Feels Safe")
	if deputy.current_bp != 58 and not (battle.current_actor == deputy and deputy.current_bp >= 50 and deputy.current_bp <= 56):
		errors.append("Playtest Encourage on Deputy himself must grant 18 Bravery")
	if not await _wait_until_idle(battle):
		errors.append("Playtest Encourage on Deputy himself must leave the turn")
	game.queue_free()
	await process_frame


func _start_battle(errors: PackedStringArray, label: String) -> Dictionary:
	var game_scene: PackedScene = load("res://Scenes/game.tscn")
	if game_scene == null:
		errors.append(label + " failed to load game.tscn")
		return {}
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var battle: BattleController = game as BattleController
	if battle == null:
		errors.append(label + " needs BattleController")
		game.queue_free()
		return {}
	battle.start_battle()
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append(label + " must reach a player turn")
		game.queue_free()
		return {}
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var deputy: BattleActor = game.get_node_or_null("Deputy") as BattleActor
	var enemy: BattleActor = battle.enemy_actors[0] if battle.enemy_actors.size() > 0 else null
	if sheriff == null or deputy == null or enemy == null:
		errors.append(label + " must find Sheriff, Deputy, and an enemy")
		game.queue_free()
		return {}
	for player in battle.player_actors:
		if player != null and player.unit_data != null:
			player.unit_data.dodge_chance = 0.0
	return {
		"game": game,
		"battle": battle,
		"sheriff": sheriff,
		"deputy": deputy,
		"enemy": enemy,
	}


func _complete_shot_ring(shot_ring: BattleShotRingMinigame) -> bool:
	var started: int = Time.get_ticks_msec()
	while shot_ring != null and not shot_ring.is_running() and float(Time.get_ticks_msec() - started) / 1000.0 < 2.0:
		await process_frame
	if shot_ring == null or not shot_ring.is_running():
		return false
	shot_ring.complete_perfect()
	return true


func _wait_for_encourage(ally: BattleActor) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 4.0:
		if ally != null and ally.has_status("feels_safe") and ally.current_bp >= 50:
			return true
		await process_frame
	return ally != null and ally.has_status("feels_safe")


func _wait_until_idle(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while battle.menu_mode == "busy" and float(Time.get_ticks_msec() - started) / 1000.0 < 8.0:
		await process_frame
	return battle.menu_mode != "busy"


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 8.0:
		if battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode == "main":
			return true
		await process_frame
	return false


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("SHERIFF_PLAYTEST: OK")
		quit()
	else:
		for e in errors:
			push_error("SHERIFF_PLAYTEST: " + e)
		quit(1)
