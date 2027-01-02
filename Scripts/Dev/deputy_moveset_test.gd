extends SceneTree

## Headless Deputy type and moveset test — run:
## Godot --path . --headless -s res://Scripts/Dev/deputy_moveset_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	_check_resources(errors)
	_check_cooldowns(errors)
	_check_damage(errors)
	await _check_fan_rings(errors)
	await _check_quick_draw_starts_combo(errors)
	if errors.is_empty():
		print("DEPUTY_MOVESET_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("DEPUTY_MOVESET_TEST: " + e)
		quit(1)


func _check_resources(errors: PackedStringArray) -> void:
	var sheriff: BattleUnitData = load("res://Resources/BattleUnits/Sheriff.tres") as BattleUnitData
	var deputy: BattleUnitData = load("res://Resources/BattleUnits/Deputy.tres") as BattleUnitData
	var shoot: BattleMoveData = load("res://Resources/BattleMoves/Shoot.tres") as BattleMoveData
	var quick_draw: BattleMoveData = load("res://Resources/BattleMoves/Quickdraw.tres") as BattleMoveData
	var from_hip: BattleMoveData = load("res://Resources/BattleMoves/SpinShot.tres") as BattleMoveData
	var fan: BattleMoveData = load("res://Resources/BattleMoves/FanTheHammer.tres") as BattleMoveData
	if sheriff == null or sheriff.unit_type != "Gunslinger":
		errors.append("Sheriff type must be Gunslinger")
	if deputy == null or deputy.unit_type != "Deadeye":
		errors.append("Deputy type must be Deadeye")
	if deputy == null or deputy.moves.size() != 3 or deputy.moves[0] == null or deputy.moves[0].display_name != "Steady Shot":
		errors.append("Deputy must open with Steady Shot")
	if sheriff == null or sheriff.moves.size() != 3:
		errors.append("Sheriff must have Quick Draw, Spin Shot, and Fan The Hammer")
		return
	if sheriff.moves[0] == null or sheriff.moves[0].display_name != "Quick Draw":
		errors.append("Sheriff's first move must be Quick Draw")
	if sheriff.moves[1] == null or sheriff.moves[1].display_name != "Spin Shot":
		errors.append("Sheriff's second move must be Spin Shot")
	if sheriff.moves[2] == null or sheriff.moves[2].display_name != "Fan The Hammer":
		errors.append("Sheriff's third move must be Fan The Hammer")
	if shoot == null or quick_draw == null or from_hip == null or fan == null:
		errors.append("Deputy and Sheriff move resources must load")
		return
	if not is_equal_approx(quick_draw.damage_multiplier, 1.0) or quick_draw.cooldown != 0:
		errors.append("Quick Draw must use a 1.0 damage multiplier and have no cooldown")
	if from_hip == null or not is_equal_approx(from_hip.damage_multiplier, 1.0):
		errors.append("Spin Shot must use a 1.0 damage multiplier")
	if fan == null or not is_equal_approx(fan.damage_multiplier, 0.85):
		errors.append("Fan The Hammer must use a 0.85 damage multiplier per shot")
	if quick_draw.animation_name != "SheriffShoot" or from_hip.animation_name != "SheriffSpinShot" or fan.animation_name != "SheriffFanHammer":
		errors.append("Each Sheriff move must play its own animation")
	if quick_draw.minigame_type != "shot_ring" or from_hip.minigame_type != "shot_ring" or fan.minigame_type != "shot_ring":
		errors.append("All three Sheriff moves must use the shot ring")
	if from_hip.cooldown != 1:
		errors.append("Spin Shot must have a 1-turn cooldown")
	if fan.cooldown != 3 or fan.shot_ring_count != 4 or not is_equal_approx(fan.shot_ring_interval, 0.15):
		errors.append("Fan The Hammer must fire 4 rings 0.15s apart with a 3-turn cooldown")
	if fan.hit_count != 1:
		errors.append("Fan The Hammer must keep one hit per ring")
	if quick_draw.combo_condition != "":
		errors.append("Quick Draw must never chain from another move")
	if from_hip.combo_condition != "previous_landed":
		errors.append("Spin Shot must combo when the previous attack landed")
	if fan.combo_condition != "any_crit_this_turn":
		errors.append("Fan The Hammer must combo after a critical hit this turn")


func _check_cooldowns(errors: PackedStringArray) -> void:
	var from_hip: BattleMoveData = load("res://Resources/BattleMoves/SpinShot.tres") as BattleMoveData
	var fan: BattleMoveData = load("res://Resources/BattleMoves/FanTheHammer.tres") as BattleMoveData
	var actor := BattleActor.new()
	actor.start_move_cooldown(from_hip, true)
	actor.tick_cooldowns()
	if not actor.is_move_on_cooldown(from_hip) or actor.move_cooldown_remaining(from_hip) != 1:
		errors.append("Spin Shot must stay on cooldown for the Sheriff's next turn")
	actor.tick_cooldowns()
	if actor.is_move_on_cooldown(from_hip):
		errors.append("Spin Shot must be ready on the turn after that next turn")
	actor.start_move_cooldown(fan, true)
	for remaining in [3, 2, 1]:
		actor.tick_cooldowns()
		if actor.move_cooldown_remaining(fan) != remaining:
			errors.append("Fan The Hammer must stay on cooldown for 3 Sheriff turns")
			break
	actor.tick_cooldowns()
	if actor.is_move_on_cooldown(fan):
		errors.append("Fan The Hammer must be ready after 3 Sheriff turns")
	actor.free()


func _check_damage(errors: PackedStringArray) -> void:
	var logic := BattleLogic.new()
	var sheriff_data: BattleUnitData = (load("res://Resources/BattleUnits/Sheriff.tres") as BattleUnitData).duplicate() as BattleUnitData
	var snake_data: BattleUnitData = (load("res://Resources/BattleUnits/Snake.tres") as BattleUnitData).duplicate() as BattleUnitData
	snake_data.defense = 0
	snake_data.dodge_chance = 0.0
	var attacker := BattleActor.new()
	attacker.unit_data = sheriff_data
	attacker.add_to_group("battle_players")
	var target := BattleActor.new()
	target.unit_data = snake_data
	target.add_to_group("battle_enemies")
	var quick_draw: BattleMoveData = load("res://Resources/BattleMoves/Quickdraw.tres") as BattleMoveData
	var from_hip: BattleMoveData = load("res://Resources/BattleMoves/SpinShot.tres") as BattleMoveData
	var fan: BattleMoveData = load("res://Resources/BattleMoves/FanTheHammer.tres") as BattleMoveData
	var hit := {"guaranteed_hit": true}
	var quick_hit: Dictionary = logic.resolve_hit(attacker, target, quick_draw, 0.0, 0.99, 0.99, 1.0, hit)
	var hip_hit: Dictionary = logic.resolve_hit(attacker, target, from_hip, 0.0, 0.99, 0.99, 1.0, hit)
	var fan_hit: Dictionary = logic.resolve_hit(attacker, target, fan, 0.0, 0.99, 0.99, 1.0, hit)
	if int(quick_hit.get("damage", 0)) != 12:
		errors.append("Quick Draw must deal Sheriff base damage 12 before Defense")
	if int(hip_hit.get("damage", 0)) != 12:
		errors.append("Spin Shot must deal Sheriff base damage 12 before Defense")
	if int(fan_hit.get("damage", 0)) != 11:
		errors.append("Each Fan The Hammer shot must deal 12 x 0.85, rounded up to 11, before Defense")
	var perfect_fan: Dictionary = logic.resolve_hit(attacker, target, fan, 0.0, 0.99, 0.99, 1.0, {"guaranteed_hit": true, "base_damage_bonus": 3.0})
	if int(perfect_fan.get("damage", 0)) != 14:
		errors.append("A perfect Fan The Hammer shot must add the +3 minigame bonus on top of 11")
	attacker.free()
	target.free()
	logic.free()


func _check_fan_rings(errors: PackedStringArray) -> void:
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
		errors.append("game.tscn root is not BattleController")
		game.queue_free()
		return
	battle.start_battle()
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Fan The Hammer test must reach a player turn")
		game.queue_free()
		return
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var enemy: BattleActor = battle.enemy_actors[0] if battle.enemy_actors.size() > 0 else null
	var fan_rings: BattleFanShotRings = game.get_node_or_null("BattleFanShotRings") as BattleFanShotRings
	var fan: BattleMoveData = load("res://Resources/BattleMoves/FanTheHammer.tres") as BattleMoveData
	if sheriff == null or enemy == null or fan_rings == null or fan == null:
		errors.append("Fan The Hammer test must find Sheriff, an enemy, and the fan rings")
		game.queue_free()
		return
	sheriff.unit_data.crit_chance = -1.0
	sheriff.unit_data.weak_chance = -1.0
	for foe in battle.enemy_actors:
		foe.unit_data.dodge_chance = 0.0
		foe.unit_data.defense = 0
		foe.unit_data.max_hp = 200
		foe.current_hp = 200
		foe.refresh_health_bar()
	var start_hp: int = enemy.current_hp
	var foes: Array[BattleActor] = battle.enemy_actors.duplicate()
	var sounds: BattleCombatSounds = game.get_node_or_null("BattleCombatSounds") as BattleCombatSounds
	sounds.clear_played_paths()
	battle.use_move(sheriff, enemy, fan, false)
	var started: int = Time.get_ticks_msec()
	while fan_rings.spawned_count() < 4 and float(Time.get_ticks_msec() - started) / 1000.0 < 2.0:
		await process_frame
	if fan_rings.spawned_count() != 4:
		errors.append("Fan The Hammer must spawn 4 shot rings")
		game.queue_free()
		_finish_fan(errors, game)
		return
	var times: Array[int] = fan_rings.spawn_times_msec()
	for i in range(1, times.size()):
		var gap: float = float(times[i] - times[i - 1]) / 1000.0
		if gap < 0.10 or gap > 0.28:
			errors.append("Fan The Hammer rings must appear 0.15s apart")
			break
	var open_rings: int = 0
	for i in range(4):
		var ring: BattleShotRingMinigame = fan_rings.ring_at(i)
		if ring != null and ring.is_running():
			open_rings += 1
	if open_rings < 2:
		errors.append("Fan The Hammer rings must overlap so each ring can decide its own shot")
	for _shot in range(4):
		fan_rings.complete_oldest_perfect()
		await process_frame
		await process_frame
	var finished: int = Time.get_ticks_msec()
	while battle.menu_mode == "busy" and float(Time.get_ticks_msec() - finished) / 1000.0 < 12.0:
		await process_frame
	var total_lost: int = 0
	for foe in foes:
		total_lost += 200 - foe.current_hp
	if total_lost != 56:
		errors.append("Four perfect Fan The Hammer shots must deal 14 damage each")
	if enemy.current_hp > start_hp - 14:
		errors.append("Fan The Hammer must land at least one shot on the chosen target")
	if not sheriff.is_move_on_cooldown(fan):
		errors.append("Fan The Hammer must start its cooldown after the four shots")
	if sounds.played_paths().count("res://Assets/Audio/Sheriff-Shooting.wav") != 4:
		errors.append("Fan The Hammer must play four gunshots, one per shot")

	# With the tutorial's switch on, the shot at the chosen target lands even when
	# every crosshair is missed, and the other three still miss.
	var fan_attack: BattleFanShotAttack = game.get_node_or_null("BattleFanShotAttack") as BattleFanShotAttack
	fan_attack.first_shot_always_hits = true
	var hp_before: Dictionary = {}
	for foe in foes:
		hp_before[foe] = foe.current_hp
	var state: Dictionary = {"done": false}
	var run_fan: Callable = func() -> void:
		await fan_attack.execute(sheriff, enemy, fan, false)
		state["done"] = true
	run_fan.call()
	started = Time.get_ticks_msec()
	while not state["done"] and float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		for i in range(4):
			var open_ring: BattleShotRingMinigame = fan_rings.ring_at(i)
			if open_ring != null and open_ring.is_running():
				open_ring.click_at(open_ring.spawn_position() + Vector2(80, 0))
		await process_frame
	if not state["done"]:
		errors.append("Fan The Hammer with every crosshair missed must still finish")
	if enemy.current_hp >= hp_before[enemy]:
		errors.append("The guaranteed Fan The Hammer shot must hit the chosen target")
	for foe in foes:
		if foe != enemy and foe.current_hp != hp_before[foe]:
			errors.append("Only the chosen target's shot is guaranteed")
	game.queue_free()


func _check_quick_draw_starts_combo(errors: PackedStringArray) -> void:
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
		errors.append("Combo check needs BattleController")
		game.queue_free()
		return
	battle.start_battle()
	await process_frame
	await process_frame
	if not await _wait_for_player_turn(battle):
		errors.append("Combo check must reach a player turn")
		game.queue_free()
		return
	var sheriff: BattleActor = game.get_node_or_null("Sheriff") as BattleActor
	var enemy: BattleActor = battle.enemy_actors[0] if battle.enemy_actors.size() > 0 else null
	var shot_ring: BattleShotRingMinigame = game.get_node_or_null("BattleShotRingMinigame") as BattleShotRingMinigame
	var fan_rings: BattleFanShotRings = game.get_node_or_null("BattleFanShotRings") as BattleFanShotRings
	var quick_draw: BattleMoveData = load("res://Resources/BattleMoves/Quickdraw.tres") as BattleMoveData
	if sheriff == null or enemy == null or shot_ring == null or fan_rings == null or quick_draw == null:
		errors.append("Combo check must find Sheriff, an enemy, and the shot rings")
		game.queue_free()
		return
	sheriff.unit_data.crit_chance = -1.0
	sheriff.unit_data.weak_chance = -1.0
	enemy.unit_data.dodge_chance = 0.0
	enemy.unit_data.max_hp = 200
	enemy.current_hp = 200
	battle.use_move(sheriff, enemy, quick_draw, false)
	var started: int = Time.get_ticks_msec()
	while not shot_ring.is_running() and float(Time.get_ticks_msec() - started) / 1000.0 < 1.5:
		await process_frame
	if shot_ring.is_running():
		shot_ring.complete_perfect()
	var combo_started: int = Time.get_ticks_msec()
	var saw_from_hip: bool = false
	while float(Time.get_ticks_msec() - combo_started) / 1000.0 < 4.0:
		if fan_rings.spawned_count() > 0:
			errors.append("Fan The Hammer must not combo without a critical hit this turn")
			break
		if shot_ring.is_running() and enemy.current_hp < 200:
			saw_from_hip = true
			shot_ring.complete_perfect()
			break
		await process_frame
	if not saw_from_hip:
		errors.append("A landed Quick Draw with a successful minigame must combo into Spin Shot")
	var finished: int = Time.get_ticks_msec()
	while battle.menu_mode == "busy" and float(Time.get_ticks_msec() - finished) / 1000.0 < 6.0:
		if shot_ring.is_running():
			shot_ring.complete_perfect()
		if fan_rings.is_running():
			fan_rings.complete_oldest_perfect()
		await process_frame
	game.queue_free()


func _finish_fan(errors: PackedStringArray, game: Node) -> void:
	if game != null:
		game.queue_free()


func _wait_for_player_turn(battle: BattleController) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < 12.0:
		if battle.battle_active and battle.current_actor != null and battle.player_actors.has(battle.current_actor) and battle.menu_mode != "busy":
			return true
		await process_frame
	return false
