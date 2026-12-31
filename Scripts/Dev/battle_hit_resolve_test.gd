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
	attacker.add_to_group("battle_players")
	var target := BattleActor.new()
	target.unit_data = snake_data.duplicate() as BattleUnitData
	target.add_to_group("battle_enemies")
	target.unit_data.dodge_chance = 0.0

	if shoot.hit_count != 1:
		errors.append("Current moves must stay single-hit unless authored otherwise")
	var slash: BattleMoveData = load("res://Resources/BattleMoves/SkeletonSlash.tres") as BattleMoveData
	if slash == null or slash.hit_count != 2:
		errors.append("Slash must be a 2 hit attack")
	var bite_move: BattleMoveData = load("res://Resources/BattleMoves/SnakeBite.tres") as BattleMoveData
	if bite_move == null or bite_move.hit_count != 1:
		errors.append("Bite must stay a single-hit move")
	if not is_equal_approx(sheriff_data.dodge_chance, 25.0) or not is_equal_approx(snake_data.dodge_chance, 25.0):
		errors.append("Sheriff and Snake must use the temporary Dodge 25 test value")
	var deputy_data: BattleUnitData = load("res://Resources/BattleUnits/Deputy.tres") as BattleUnitData
	if deputy_data == null or not is_equal_approx(deputy_data.dodge_chance, 50.0):
		errors.append("Deputy must use the temporary Dodge 50 test value")
	if not is_equal_approx(logic.true_hit_chance(attacker, target, 0.0, shoot), 0.9):
		errors.append("True hit chance must be the move's 90% base accuracy")
	if shoot.display_name != "Steady Shot":
		errors.append("Sheriff's first move must be Steady Shot")

	var slash_miss: Dictionary = logic.resolve_hit(attacker, target, slash, 0.91, 0.0, 0.0, 0.0)
	var slash_land: Dictionary = logic.resolve_hit(attacker, target, slash, 0.0, 0.99, 0.99, 1.0)
	if not slash_miss.get("missed", false) or slash_land.get("missed", true):
		errors.append("Each Slash hit must roll accuracy/dodge separately")
	var slash_resist: Dictionary = logic.resolve_hit(attacker, target, slash, 0.0, 0.99, 0.99, 0.0)
	var slash_open: Dictionary = logic.resolve_hit(attacker, target, slash, 0.0, 0.99, 0.99, 1.0)
	target.unit_data.resistance = 0.25
	slash_resist = logic.resolve_hit(attacker, target, slash, 0.0, 0.99, 0.99, 0.0)
	slash_open = logic.resolve_hit(attacker, target, slash, 0.0, 0.99, 0.99, 1.0)
	if not slash_resist.get("status_resisted", false) or slash_open.get("status_resisted", true):
		errors.append("Each Slash hit must roll resistance separately")
	target.unit_data.resistance = 0.0
	var slash_crit: Dictionary = logic.resolve_hit(attacker, target, slash, 0.0, 0.0, 0.0)
	var slash_weak: Dictionary = logic.resolve_hit(attacker, target, slash, 0.0, 0.99, 0.0)
	if not slash_crit.get("was_crit", false) or slash_crit.get("was_weak", true):
		errors.append("Each Slash hit must roll crit separately")
	if slash_weak.get("was_crit", true) or not slash_weak.get("was_weak", false):
		errors.append("Each Slash hit must roll weak hit separately")

	var miss: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.91, 0.0, 0.0, 0.0)
	if not miss.get("missed", false) or int(miss.get("damage", -1)) != 0 or miss.get("was_crit", true) or miss.get("was_weak", true):
		errors.append("A miss must deal no damage and apply no crit or weak hit")
	if not miss.get("status_resisted", false):
		errors.append("A miss must apply no status")
	if miss.get("dodged", true):
		errors.append("A miss with Dodge 0 must stay a real miss")
	target.unit_data.dodge_chance = 25.0
	var inside_accuracy: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.70, 0.0, 0.0, 1.0)
	if inside_accuracy.get("missed", true) or inside_accuracy.get("dodged", true):
		errors.append("A hit roll inside Accuracy must land even when the target has Dodge")
	var accuracy_miss: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.95, 0.0, 0.0, 1.0)
	if not accuracy_miss.get("missed", false) or accuracy_miss.get("dodged", true):
		errors.append("A hit roll above Accuracy must stay a real miss")
	target.unit_data.dodge_chance = 0.0

	var standard: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.0, 0.99, 0.99, 1.0)
	if standard.get("missed", true) or standard.get("was_crit", true) or standard.get("was_weak", true):
		errors.append("A landed hit with failed crit and weak rolls must be standard damage")
	if int(standard.get("damage", 0)) != 15:
		errors.append("Standard Steady Shot damage must be Sheriff base damage 15 minus Defense 0")

	var crit: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.0, 0.0, 0.0)
	if not crit.get("was_crit", false) or crit.get("was_weak", false):
		errors.append("Crit must resolve before weak hit, and a hit cannot be both")
	if int(crit.get("damage", 0)) != 19:
		errors.append("Crit must multiply standard damage by the unit crit multiplier")

	var weak: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.0, 0.99, 0.0)
	if weak.get("was_crit", true) or not weak.get("was_weak", false):
		errors.append("Weak hit must apply only when crit fails")
	if int(weak.get("damage", 0)) != 8:
		errors.append("Weak hit must multiply standard damage by the unit weak hit multiplier")

	var quickdraw_crit: Dictionary = logic.resolve_hit(attacker, target, quickdraw, 0.0, 0.20, 0.0)
	if quickdraw_crit.get("was_crit", true):
		errors.append("Quick Draw must use the unit crit chance with no extra move bonus")

	target.unit_data.dodge_chance = 0.2
	if not is_equal_approx(logic.true_hit_chance(attacker, target, 0.0, shoot), 0.9):
		errors.append("Target Dodge must not subtract from move accuracy")
	target.unit_data.dodge_chance = 25.0
	if not is_equal_approx(logic.true_hit_chance(attacker, target, 0.0, shoot), 0.9):
		errors.append("Dodge 25 must leave move accuracy at 90%")
	if not is_equal_approx(logic.true_hit_chance(attacker, target, 0.20, shoot), 0.99):
		errors.append("Hit chance must clamp at 99%")
	if not is_equal_approx(logic.true_hit_chance(attacker, target, -0.95, shoot), 0.01):
		errors.append("Hit chance must clamp at 1%")
	if not is_equal_approx(logic.dodge_trigger_chance(target), 0.25):
		errors.append("Dodge 25 must give a 25% defense minigame trigger chance")
	target.unit_data.dodge_chance = 0.0

	if not is_equal_approx(logic.status_resist_chance(attacker, target), 0.0):
		errors.append("Current Resistance 0 must give a 0% status resist chance")
	target.unit_data.resistance = 0.25
	if not is_equal_approx(logic.status_resist_chance(attacker, target), 0.25):
		errors.append("Resistance 0.25 must be a 25% chance to ignore status")
	target.unit_data.resistance = 25.0
	if not is_equal_approx(logic.status_resist_chance(attacker, target), 0.25):
		errors.append("25 Resistance must be a 25% chance to ignore status")
	attacker.unit_data.luck = 10.0
	if not is_equal_approx(logic.status_resist_chance(attacker, target), 0.15):
		errors.append("Attacker Luck must subtract from the Resistance check")
	target.unit_data.luck = 5.0
	if not is_equal_approx(logic.status_resist_chance(attacker, target), 0.20):
		errors.append("Target Luck must add to the Resistance check")
	attacker.unit_data.luck = 40.0
	target.unit_data.luck = 0.0
	if not is_equal_approx(logic.status_resist_chance(attacker, target), 0.0):
		errors.append("Resistance check must clamp below 0")
	attacker.unit_data.luck = 0.0
	target.unit_data.luck = 90.0
	if not is_equal_approx(logic.status_resist_chance(attacker, target), 1.0):
		errors.append("Resistance check must clamp above 100%")
	attacker.unit_data.luck = 0.0
	target.unit_data.luck = 0.0

	var resisted: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.0, 0.99, 0.99, 0.24)
	if resisted.get("missed", true) or not resisted.get("status_resisted", false):
		errors.append("A landed hit can still have its status resisted")
	if int(resisted.get("damage", 0)) != 15:
		errors.append("Resistance must not block damage on a landed hit")

	var applied: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.0, 0.99, 0.99, 0.25)
	if applied.get("status_resisted", true):
		errors.append("A resist roll above Resistance must allow status")
	target.unit_data.resistance = 0.0

	if not is_equal_approx(logic.save_chance(attacker), 0.20):
		errors.append("Player Save 20 plus Luck 0 must be a 20% save chance")
	if not is_equal_approx(logic.save_chance(target), 0.0):
		errors.append("Enemy Save 0 plus Luck 0 must be a 0% save chance")

	var attack_minigame := BattleAttackMinigame.new()
	if attack_minigame.assigned_type(shoot) != "shot_ring":
		errors.append("Steady Shot must start its assigned shot_ring minigame")
	if attack_minigame.assigned_type(quickdraw) != "shot_ring":
		errors.append("Quick Draw must start its assigned shot_ring minigame")
	var timing_move := BattleMoveData.new()
	timing_move.minigame_type = "timing_bar"
	if attack_minigame.assigned_type(timing_move) != "timing_bar":
		errors.append("The timing bar must stay available for moves that still assign it")
	var bad: Dictionary = attack_minigame.modifiers_from_quality(0.0)
	if not bad.get("guaranteed_miss", false):
		errors.append("Bad attack performance must guarantee a miss")
	var timed_out: Dictionary = attack_minigame.modifiers_from_quality(1.0, true)
	if not timed_out.get("timed_out", false) or not timed_out.get("guaranteed_miss", false):
		errors.append("A timed-out attack minigame must count as a miss")
	var perfect: Dictionary = attack_minigame.modifiers_from_quality(1.0)
	if not perfect.get("guaranteed_hit", false) or not is_equal_approx(float(perfect.get("crit_bonus", 0.0)), 0.10) or not is_equal_approx(float(perfect.get("base_damage_bonus", 0.0)), 3.0):
		errors.append("Perfect attack performance must guarantee a hit, +10% crit, and +3 base damage")
	var other: Dictionary = attack_minigame.modifiers_from_quality(0.1)
	if other.get("guaranteed_hit", true) or other.get("guaranteed_miss", true):
		errors.append("Other attack performances must not guarantee a hit or miss")
	if not is_equal_approx(float(other.get("accuracy_bonus", 0.0)), 0.01) or not is_equal_approx(float(other.get("base_damage_bonus", 0.0)), -5.0):
		errors.append("Worst successful attack performance must add 1 accuracy point and -5 base damage")

	var forced_miss: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.0, 0.99, 0.99, 1.0, bad)
	if not forced_miss.get("missed", false):
		errors.append("A guaranteed miss must ignore a successful hit roll")
	var forced_hit: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.99, 0.99, 0.99, 1.0, perfect)
	if forced_hit.get("missed", true) or int(forced_hit.get("damage", 0)) != 18:
		errors.append("A perfect hit must land for Sheriff base damage 15 + 3")
	var reduced: Dictionary = logic.resolve_hit(attacker, target, shoot, 0.0, 0.99, 0.99, 1.0, {"damage_scale": 0.65})
	if int(reduced.get("damage", 0)) != 10:
		errors.append("Player attack damage must round up after the 35% defense reduction")
	var aim: BattleMoveData = load("res://Resources/BattleMoves/AimForTheHead.tres") as BattleMoveData
	var aim_hit: Dictionary = logic.resolve_hit(attacker, target, aim, 0.0, 0.99, 0.99, 1.0, {"guaranteed_hit": true})
	if int(aim_hit.get("damage", 0)) != 48:
		errors.append("Aim for the Head must deal 15 x 2.5, rounded up, then crit")
	var aim_perfect: Dictionary = logic.resolve_hit(attacker, target, aim, 0.0, 0.99, 0.99, 1.0, {"guaranteed_hit": true, "base_damage_bonus": 3.0})
	if int(aim_perfect.get("damage", 0)) != 52:
		errors.append("A perfect Aim for the Head must add the +3 minigame bonus on top, then crit")

	var enemy_attacker := BattleActor.new()
	enemy_attacker.unit_data = snake_data.duplicate() as BattleUnitData
	enemy_attacker.add_to_group("battle_enemies")
	var player_target := BattleActor.new()
	player_target.unit_data = sheriff_data.duplicate() as BattleUnitData
	player_target.add_to_group("battle_players")
	player_target.unit_data.dodge_chance = 0.0
	var bite: BattleMoveData = (load("res://Resources/BattleMoves/SnakeBite.tres") as BattleMoveData).duplicate() as BattleMoveData
	bite.random_damage_min = 0
	bite.random_damage_max = 0
	var taken: Dictionary = logic.resolve_hit(enemy_attacker, player_target, bite, 0.0, 0.99, 0.99, 1.0, {"damage_scale": 0.65})
	if int(taken.get("damage", 0)) != 4:
		errors.append("Damage players take must round down after the 35% defense reduction")
	enemy_attacker.free()
	player_target.free()

	attack_minigame.free()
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
