extends SceneTree

## Headless Desert tier 1 wave test — run:
## Godot --path . --headless -s res://Scripts/Dev/desert_wave_test.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	var encounter: DesertTier1EncounterData = load("res://Resources/BattleEncounters/DesertTier1Encounter.tres") as DesertTier1EncounterData
	if encounter == null:
		errors.append("DesertTier1Encounter.tres must load")
		_finish(errors)
		return

	var names: PackedStringArray = encounter.template_names()
	var expected: PackedStringArray = [
		"2 Snakes",
		"3 Coyotes",
		"1 Buzzard + 2 Coyotes",
		"3 Buzzards",
		"3 Snakes",
		"1 Skeleton + 1 Buzzard",
	]
	if names != expected:
		errors.append("Desert tier 1 pool must be the six approved templates")
	if not encounter.is_endless():
		errors.append("Desert arcade encounter must stay endless")

	encounter.reset_selection()
	var wave5: Resource = encounter.get_wave_for_number(5)
	var wave10: Resource = encounter.get_wave_for_number(10)
	if wave5 == null or wave10 == null:
		errors.append("Waves 5 and 10 must still pick from the tier 1 pool")

	var selector := BattleWaveSelector.new()
	selector.setup(encounter.templates)
	var last_two: Array[int] = []
	for _i in range(24):
		var before: int = selector.template_count()
		if before != 6:
			errors.append("Selector must keep all six templates")
			break
		var picked: Resource = selector.pick()
		var index: int = encounter.templates.find(picked)
		if index < 0:
			errors.append("Selector picked a template outside the Desert pool")
			break
		if last_two.has(index):
			errors.append("Selector repeated a template inside the next 2 waves")
			break
		last_two.append(index)
		while last_two.size() > 2:
			last_two.pop_front()

	_check_unit(errors, "res://Resources/BattleUnits/Coyote.tres", "Coyote", "Hound", 36, 0, 7, 9, 0.19, 1.32, 4.0, 0.0, 0.0, 0.0)
	_check_unit(errors, "res://Resources/BattleUnits/Buzzard.tres", "Buzzard", "Avian", 42, 3, 4, 6, 0.15, 1.25, 18.0, 12.0, 6.0, 0.0)
	_check_unit(errors, "res://Resources/BattleUnits/Skeleton.tres", "Skeleton", "Undead", 55, 0, 4, 9, 0.07, 1.125, 0.0, 60.0, 0.0, 0.0)
	var snake: BattleUnitData = load("res://Resources/BattleUnits/Snake.tres") as BattleUnitData
	if snake == null or snake.unit_type != "Reptile" or snake.max_hp != 40 or not is_equal_approx(snake.dodge_chance, 25.0):
		errors.append("Snake must stay Reptile with current defaults")
	_check_bite(errors, snake, "Snake")
	_check_bite(errors, load("res://Resources/BattleUnits/Coyote.tres") as BattleUnitData, "Coyote")
	_check_bite(errors, load("res://Resources/BattleUnits/Buzzard.tres") as BattleUnitData, "Buzzard")
	_check_bite(errors, load("res://Resources/BattleUnits/Skeleton.tres") as BattleUnitData, "Skeleton")

	var coyote := BattleActor.new()
	coyote.unit_data = (load("res://Resources/BattleUnits/Coyote.tres") as BattleUnitData).duplicate() as BattleUnitData
	coyote.add_to_group("battle_enemies")
	coyote.current_hp = coyote.unit_data.max_hp
	BattleTerrorApply.apply_elite(coyote, BattleTerrorApply.QUICK)
	if not coyote.unit_data.is_terror or coyote.unit_data.speed != 10:
		errors.append("Quick elite must add 3 Speed")
	if not is_equal_approx(coyote.unit_data.dodge_chance, 19.0) or coyote.unit_data.moves.is_empty() or not is_equal_approx(coyote.unit_data.moves[0].accuracy, 0.99):
		errors.append("Quick elite must add 15% Dodge and 10% move Accuracy, clamped to 99%")
	if not BattleTerrorApply.name_color(coyote).is_equal_approx(BattleTerrorApply.MODIFIER_COLORS[BattleTerrorApply.QUICK]):
		errors.append("Quick elite name must use the orange-yellow modifier color")
	if BattleUnitTypes.type_display(coyote) != "Type: Hound Terror":
		errors.append("Elite inspect Type must include Terror")

	var buzzard := BattleActor.new()
	buzzard.unit_data = (load("res://Resources/BattleUnits/Buzzard.tres") as BattleUnitData).duplicate() as BattleUnitData
	BattleTerrorApply.apply_elite(buzzard, BattleTerrorApply.TOUGH)
	if buzzard.unit_data.max_hp != 60 or buzzard.unit_data.defense != 7:
		errors.append("Tough elite must add 18 HP and 4 Defense")
	if not is_equal_approx(buzzard.unit_data.resistance, 27.0) or not is_equal_approx(buzzard.unit_data.save, 0.08):
		errors.append("Tough elite must add 15% Resistance and 8% Save")

	var skeleton := BattleActor.new()
	skeleton.unit_data = (load("res://Resources/BattleUnits/Skeleton.tres") as BattleUnitData).duplicate() as BattleUnitData
	BattleTerrorApply.apply_elite(skeleton, BattleTerrorApply.SAVAGE)
	if skeleton.unit_data.base_damage != 11 or not is_equal_approx(skeleton.unit_data.crit_chance, 0.34):
		errors.append("Savage elite must add 2 damage and 27% crit")
	if not is_equal_approx(skeleton.unit_data.crit_multiplier, 1.325) or skeleton.unit_data.moves.is_empty() or not is_equal_approx(skeleton.unit_data.moves[0].accuracy, 0.99):
		errors.append("Savage elite must add 0.2 crit multiplier and 15% move Accuracy, clamped to 99%")

	var brutal := BattleActor.new()
	brutal.unit_data = (load("res://Resources/BattleUnits/Coyote.tres") as BattleUnitData).duplicate() as BattleUnitData
	BattleTerrorApply.apply_elite(brutal, BattleTerrorApply.BRUTAL)
	if brutal.unit_data.base_damage != 13 or not is_equal_approx(brutal.unit_data.crit_chance, 0.37):
		errors.append("Brutal elite must add 4 damage and 18% crit")
	if not is_equal_approx(brutal.unit_data.crit_multiplier, 1.44):
		errors.append("Brutal elite must add 0.12 crit multiplier")

	var originals: BattleUnitData = load("res://Resources/BattleUnits/Coyote.tres") as BattleUnitData
	if originals.max_hp != 36 or originals.speed != 7 or originals.is_terror:
		errors.append("Terror must duplicate unit data instead of mutating the shared Coyote resource")

	coyote.free()
	buzzard.free()
	skeleton.free()
	brutal.free()
	_finish(errors)


func _check_unit(
	errors: PackedStringArray,
	path: String,
	display_name: String,
	unit_type: String,
	max_hp: int,
	defense: int,
	speed: int,
	attack: int,
	crit: float,
	crit_x: float,
	dodge: float,
	resistance: float,
	luck: float,
	save: float
) -> void:
	var data: BattleUnitData = load(path) as BattleUnitData
	if data == null:
		errors.append(display_name + " data must load")
		return
	if data.display_name != display_name or data.unit_type != unit_type:
		errors.append(display_name + " must use the approved name and type")
	if data.max_hp != max_hp or data.defense != defense or data.speed != speed or data.base_damage != attack:
		errors.append(display_name + " visible stats must match the approved values")
	if not is_equal_approx(data.crit_chance, crit) or not is_equal_approx(data.crit_multiplier, crit_x):
		errors.append(display_name + " crit stats must match the approved values")
	if not is_equal_approx(data.dodge_chance, dodge) or not is_equal_approx(data.resistance, resistance):
		errors.append(display_name + " Dodge/Resistance must match the approved values")
	if not is_equal_approx(data.luck, luck) or not is_equal_approx(data.save, save):
		errors.append(display_name + " Luck/Save must match the approved values")
	if data.moves.is_empty() or not is_equal_approx(data.moves[0].accuracy, 0.9) or not is_equal_approx(data.weak_chance, 0.1) or not is_equal_approx(data.weak_hit_multiplier, 0.5):
		errors.append(display_name + " unspecified hidden stats must stay enemy defaults")


func _check_bite(errors: PackedStringArray, data: BattleUnitData, display_name: String) -> void:
	if data == null or data.moves.size() != 1 or data.moves[0] == null:
		errors.append(display_name + " must use the existing Bite move")
		return
	if data.moves[0].display_name != "Bite" or data.moves[0].resource_path != "res://Resources/BattleMoves/SnakeBite.tres":
		errors.append(display_name + " must reuse SnakeBite.tres")


func _finish(errors: PackedStringArray) -> void:
	if errors.is_empty():
		print("DESERT_WAVE_TEST: OK")
		quit()
	else:
		for e in errors:
			push_error("DESERT_WAVE_TEST: " + e)
		quit(1)
