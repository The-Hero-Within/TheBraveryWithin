extends SceneTree

## Headless hit-resolution test — run:
## Godot --path . --headless -s res://Scripts/Dev/battle_hit_resolve_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	var logic: BattleLogic = BattleLogic.new()
	var sheriff_data: BattleUnitData = load("res://Resources/BattleUnits/Sheriff.tres") as BattleUnitData
	var snake_data: BattleUnitData = load("res://Resources/BattleUnits/Snake.tres") as BattleUnitData
	var shoot: BattleMoveData = load("res://Resources/BattleMoves/Shoot.tres") as BattleMoveData
	var quickdraw: BattleMoveData = load("res://Resources/BattleMoves/Quickdraw.tres") as BattleMoveData

	var attacker := BattleActor.new()
	attacker.unit_data = sheriff_data.duplicate() as BattleUnitData
	var target := BattleActor.new()
	target.unit_data = snake_data.duplicate() as BattleUnitData

	if shoot.hit_count != 1:
		errors.append("Current moves must stay single-hit unless authored otherwise")
	if not is_equal_approx(logic.true_hit_chance(attacker, target), 0.9):
		errors.append("True hit chance must be attacker Accuracy minus target Dodge")

	var miss: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.91, 0.0, 0.0)
	if not miss.get("missed", false) or int(miss.get("damage", -1)) != 0 or miss.get("was_crit", true) or miss.get("was_weak", true):
		errors.append("A miss must deal no damage and apply no crit or weak hit")

	var standard: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.0, 0.99, 0.99)
	if standard.get("missed", true) or standard.get("was_crit", true) or standard.get("was_weak", true):
		errors.append("A landed hit with failed crit and weak rolls must be standard damage")
	if int(standard.get("damage", 0)) != 8:
		errors.append("Standard Shoot damage must stay Attack 8 minus Defense 0")

	var crit: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.0, 0.0, 0.0)
	if not crit.get("was_crit", false) or crit.get("was_weak", false):
		errors.append("Crit must resolve before weak hit, and a hit cannot be both")
	if int(crit.get("damage", 0)) != 10:
		errors.append("Crit must multiply standard damage by the unit crit multiplier")

	var weak: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.0, 0.99, 0.0)
	if weak.get("was_crit", true) or not weak.get("was_weak", false):
		errors.append("Weak hit must apply only when crit fails")
	if int(weak.get("damage", 0)) != 4:
		errors.append("Weak hit must multiply standard damage by the unit weak hit multiplier")

	var quickdraw_crit: Dictionary = logic.resolve_hit(attacker, target, quickdraw, 0.0, 0.20, 0.0)
	if not quickdraw_crit.get("was_crit", false):
		errors.append("Existing move crit bonus must still add to unit crit chance")

	target.unit_data.dodge_chance = 0.2
	if not is_equal_approx(logic.true_hit_chance(attacker, target), 0.7):
		errors.append("Target Dodge must subtract from attacker Accuracy")
	target.unit_data.dodge_chance = 0.0

	attacker.free()
	target.free()
	logic.free()

	if errors.is_empty():
		print("BATTLE_HIT_RESOLVE_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("BATTLE_HIT_RESOLVE_TEST: " + e)
		quit(1)
