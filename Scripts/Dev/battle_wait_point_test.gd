extends SceneTree

## Checks the battle wait point: nothing changes when nobody uses it, and a hold stops the turn
## flow between steps without touching the dodge window or a minigame.
## Run: Godot --headless -s res://Scripts/Dev/battle_wait_point_test.gd

const HOLD_SECONDS := 1.5
const SAFE_HP := 100000

var _errors: PackedStringArray = []
var _battle: BattleController
var _events: PackedStringArray = []
var _hold_on: String = ""
var _last_result: Dictionary = {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await _check_unused()
	await _check_hold_before_start()
	await _check_player_turn()
	await _check_enemy_turn()
	await _check_player_move()
	await _check_missed_minigame()
	await _check_combo()
	await _check_killing_hit()
	await _check_dodge(true)
	await _check_dodge(false)
	await _check_restart_while_held()
	await _check_leave_while_held()
	_finish()


func _check_unused() -> void:
	await _open_battle([_move("none")])
	_give_turn_to(_battle.player_actors[0], _battle.enemy_actors[0])
	_expect(_battle.menu_mode == "main", "The menu must open in the same frame when nothing holds")
	_attack()
	await _until_turns(3)
	_expect(_events == PackedStringArray(["turn:player", "move:none", "turn:enemy", "move:none", "turn:player"]), "Signals must follow the turn flow, got %s" % [_events])
	await _close_battle()


func _check_hold_before_start() -> void:
	await _open_battle([_move("none")], true)
	await create_timer(HOLD_SECONDS, false).timeout
	_expect(_battle.battle_active and _battle.wait_point.is_waiting(), "A hold set before the battle must stop the first turn")
	_expect(_battle.menu_mode == "busy" and _events.size() == 1, "The first turn must not go on while held, got %s" % [_events])
	_battle.wait_point.release()
	await _settle()
	_expect(not _battle.wait_point.is_waiting(), "Release must let the first turn go on")
	_expect(_battle.menu_mode == "main" or not _battle.player_actors.has(_battle.current_actor), "The first turn must open after release")
	await _close_battle()


func _check_player_turn() -> void:
	await _open_battle([_move("none")])
	_hold_on = "turn:player"
	_give_turn_to(_battle.player_actors[0], _battle.enemy_actors[0])
	await _expect_stopped("Player turn")
	_expect(_battle.menu_mode == "busy", "The menu must stay closed while held")
	_battle.wait_point.release()
	_expect(_battle.menu_mode == "main" and _battle.current_actor == _battle.player_actors[0], "Release must open the same player's menu")
	_expect(_events == PackedStringArray(["turn:player"]), "Release must not start another turn, got %s" % [_events])
	_battle.wait_point.release()
	_expect(_events.size() == 1, "A second release must do nothing")
	await _close_battle()


func _check_enemy_turn() -> void:
	await _open_battle([_move("none")])
	_hold_on = "turn:enemy"
	var hp: int = _party_hp()
	_give_turn_to(_battle.enemy_actors[0], _battle.player_actors[0])
	await _expect_stopped("Enemy turn")
	_expect(_party_hp() == hp, "The enemy must not attack while held")
	_battle.wait_point.release()
	await _until_turns(2)
	_expect(_events == PackedStringArray(["turn:enemy", "move:none", "turn:player"]), "The enemy must act once after release, got %s" % [_events])
	await _close_battle()


func _check_player_move() -> void:
	await _open_battle([_move("none")])
	_hold_on = "move:none"
	_give_turn_to(_battle.player_actors[0], _battle.player_actors[1])
	_attack()
	await _until_waiting()
	await _expect_stopped("Player move")
	_expect(_battle.turn_index == 0, "The turn must not pass while held after a move")
	_battle.wait_point.release()
	await _settle()
	_expect(_events == PackedStringArray(["turn:player", "move:none", "turn:player"]) and _battle.turn_index == 1, "Release must pass exactly one turn, got %s" % [_events])
	await _close_battle()


func _check_missed_minigame() -> void:
	await _open_battle([_move("timing_bar")])
	_hold_on = "move:missed"
	_give_turn_to(_battle.player_actors[0], _battle.player_actors[1])
	_attack()
	await _until_waiting()
	_expect(_last_result == {"landed_hit": false, "any_crit": false, "is_combo": false, "minigame": "missed"}, "An ignored minigame must report a miss, got %s" % _last_result)
	await _expect_stopped("Missed minigame")
	_battle.wait_point.release()
	await _settle()
	_expect(_battle.turn_index == 1, "The turn must pass after a missed minigame")
	await _close_battle()


func _check_combo() -> void:
	var first: BattleMoveData = _move("none")
	var second: BattleMoveData = _move("none")
	await _open_battle([first, second])
	_battle._combo_chain.queue_free()
	_battle._combo_chain = AlwaysOneCombo.new(second)
	_battle.add_child(_battle._combo_chain)
	_hold_on = "move:none"
	_give_turn_to(_battle.player_actors[0], _battle.player_actors[1])
	_attack()
	await _until_waiting()
	await _expect_stopped("Combo")
	_expect(not _battle._combo_active, "The combo must not start while held")
	_hold_on = ""
	_battle.wait_point.release()
	await _until_turns(2)
	_expect(_events == PackedStringArray(["turn:player", "move:none", "combo:none", "turn:player"]), "The combo must follow after release, got %s" % [_events])
	await _close_battle()


func _check_killing_hit() -> void:
	await _open_battle([_move("none")])
	for extra in _battle.enemy_actors.slice(1):
		_battle.enemy_actors.erase(extra)
		extra.queue_free()
	_battle.enemy_actors[0].current_hp = 1
	_battle._combat_apply.queue_free()
	_battle._combat_apply = AlwaysHit.new()
	_battle.add_child(_battle._combat_apply)
	_battle._combat_apply.setup(_battle.battle_logic, _battle.battle_ui)
	var won: Array[int] = []
	_battle.wave_won.connect(func(wave: int, _total: int) -> void: won.append(wave))
	_hold_on = "move:none"
	_give_turn_to(_battle.player_actors[0], _battle.enemy_actors[0])
	_attack()
	await _until_waiting()
	await _expect_stopped("Killing hit")
	_expect(won.is_empty() and _battle.battle_active, "The wave must not end while held after the last hit")
	_battle.wait_point.release()
	await create_timer(1.5, false).timeout
	_expect(won.size() == 1, "The wave must be won once after release, got %d" % won.size())
	await _close_battle()


func _check_dodge(press_key: bool) -> void:
	var label: String = "Dodge" if press_key else "Failed dodge"
	await _open_battle([_move("none")])
	for actor in _battle.player_actors:
		actor.unit_data.dodge_chance = 100.0
	var hp: int = _party_hp()
	_give_turn_to(_battle.enemy_actors[0], _battle.player_actors[0])
	var dodge: BattleDefenseMinigame = _battle._defense_minigame
	while not dodge._window_active:
		await process_frame
	var opened: int = Time.get_ticks_msec()
	_battle.wait_point.hold()
	if press_key:
		await create_timer(0.3, false).timeout
		_expect(dodge._window_active, "%s: a hold must leave the prompt open" % label)
		_tap({&"move_up": KEY_W, &"move_left": KEY_A, &"move_down": KEY_S, &"move_right": KEY_D}[dodge._expected_action])
	while dodge._window_active:
		await process_frame
	if not press_key:
		var open_seconds: float = float(Time.get_ticks_msec() - opened) / 1000.0
		_expect(absf(open_seconds - BattleDefenseMinigame.WINDOW_SECONDS) < 0.1, "A hold must not change the dodge window, got %.2f s" % open_seconds)
	await _until_waiting()
	await _expect_stopped(label)
	_expect(_party_hp() == hp, "%s: no damage may land while held" % label)
	_expect(_events == PackedStringArray(["turn:enemy", "dodge:%s" % press_key]), "%s: the battle must stop right after the dodge, got %s" % [label, _events])
	_battle.wait_point.release()
	await _until_turns(2)
	var expected: PackedStringArray = ["turn:enemy", "dodge:true", "turn:player"] if press_key else ["turn:enemy", "dodge:false", "move:none", "turn:player"]
	_expect(_events == expected, "%s: expected %s, got %s" % [label, expected, _events])
	_expect((_party_hp() == hp) == press_key, "%s: wrong damage after release" % label)
	await _close_battle()


func _check_restart_while_held() -> void:
	await _open_battle([_move("none")])
	_hold_on = "turn:enemy"
	_give_turn_to(_battle.enemy_actors[0], _battle.player_actors[0])
	_hold_on = ""
	_battle.turn_index = 1
	_battle.begin_turn()
	_battle.wait_point.release()
	await create_timer(3.0, false).timeout
	_expect(_battle.current_actor == _battle.player_actors[0] and _battle.menu_mode == "main", "Only the newest turn may go on after release")
	_expect(_events == PackedStringArray(["turn:enemy", "turn:player"]), "A stale turn must not act, got %s" % [_events])
	await _close_battle()


func _check_leave_while_held() -> void:
	await _open_battle([_move("none")])
	_hold_on = "turn:player"
	_give_turn_to(_battle.player_actors[0], _battle.enemy_actors[0])
	_battle._end_battle_state()
	_battle.wait_point.release()
	await _settle()
	_expect(_events.size() == 1 and _battle.menu_mode == "busy", "A battle that ended while held must not go on")
	await _close_battle()


func _open_battle(moves: Array[BattleMoveData], held: bool = false) -> void:
	_battle = load("res://Scenes/game.tscn").instantiate() as BattleController
	root.add_child(_battle)
	await process_frame
	_events.clear()
	_hold_on = ""
	if held:
		_battle.wait_point.hold()
	_battle.turn_started.connect(func(_actor: BattleActor, is_player: bool) -> void: _note("turn:" + ("player" if is_player else "enemy")))
	_battle.move_finished.connect(_on_move_finished)
	_battle.dodge_finished.connect(func(_target: BattleActor, dodged: bool) -> void: _note("dodge:%s" % dodged))
	_battle.start_battle()
	for actor in _battle.player_actors + _battle.enemy_actors:
		var data: BattleUnitData = actor.unit_data.duplicate() as BattleUnitData
		data.max_hp = SAFE_HP
		data.dodge_chance = 0.0
		data.is_terror = false
		data.moves = moves
		actor.unit_data = data
		actor.current_hp = SAFE_HP
	if held:
		return
	while not (_battle.player_actors.has(_battle.current_actor) and _battle.menu_mode == "main"):
		await process_frame


func _close_battle() -> void:
	_battle.queue_free()
	await _settle()


func _give_turn_to(actor: BattleActor, next: BattleActor) -> void:
	var order: Array[BattleActor] = [actor, next]
	for other in _battle.player_actors + _battle.enemy_actors:
		if not order.has(other):
			order.append(other)
	_battle.turn_order = order
	_battle.turn_index = 0
	_events.clear()
	_battle.begin_turn()


func _attack() -> void:
	_battle.use_move(_battle.current_actor, _battle.enemy_actors[0], _battle.current_actor.unit_data.moves[0], false)


func _on_move_finished(_attacker: BattleActor, _target: BattleActor, _move_data: BattleMoveData, result: Dictionary) -> void:
	_last_result = result
	_note(("combo:" if result["is_combo"] else "move:") + str(result["minigame"]))


func _note(event: String) -> void:
	_events.append(event)
	if event == _hold_on:
		_battle.wait_point.hold()


func _until_waiting() -> void:
	while not _battle.wait_point.is_waiting():
		await process_frame


func _until_turns(count: int) -> void:
	while Array(_events).filter(func(event: String) -> bool: return event.begins_with("turn:")).size() < count:
		await process_frame


func _expect_stopped(label: String) -> void:
	_expect(_battle.wait_point.is_waiting(), "%s: the battle must be waiting" % label)
	var before: PackedStringArray = _events.duplicate()
	await create_timer(HOLD_SECONDS, false).timeout
	_expect(_battle.wait_point.is_waiting() and _events == before, "%s: nothing may happen while held, got %s" % [label, _events])


func _move(minigame: String) -> BattleMoveData:
	var move := BattleMoveData.new()
	move.display_name = "Test"
	move.minigame_type = minigame
	return move


func _party_hp() -> int:
	var total: int = 0
	for actor in _battle.player_actors:
		total += actor.current_hp
	return total


func _tap(keycode: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)


func _settle() -> void:
	for _frame in 3:
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)


func _finish() -> void:
	if _errors.is_empty():
		print("BATTLE_WAIT_POINT_TEST: OK")
		quit(0)
		return
	for message in _errors:
		push_error("BATTLE_WAIT_POINT_TEST: %s" % message)
	quit(1)


class AlwaysOneCombo extends BattleComboChain:
	var _next: BattleMoveData

	func _init(next: BattleMoveData) -> void:
		_next = next

	func next_combo_move(_attacker: BattleActor, current: BattleMoveData, _target: BattleActor = null) -> BattleMoveData:
		return null if current == _next else _next


class AlwaysHit extends BattleCombatApply:
	func apply_move(attacker: BattleActor, target: BattleActor, move: BattleMoveData, modifiers: Dictionary, inspecting: bool) -> Dictionary:
		var sure: Dictionary = modifiers.duplicate()
		sure["guaranteed_hit"] = true
		return await super(attacker, target, move, sure, inspecting)
