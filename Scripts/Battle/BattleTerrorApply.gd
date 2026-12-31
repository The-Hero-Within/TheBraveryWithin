extends RefCounted
class_name BattleTerrorApply

## After a wave is chosen, 15% chance to replace one enemy with an elite Terror.
## Terrifying is not eligible.

const TERROR_CHANCE := 0.15
const QUICK := "Quick"
const BRUTAL := "Brutal"
const SAVAGE := "Savage"
const TOUGH := "Tough"

const MODIFIER_COLORS := {
	QUICK: Color(1.0, 0.78, 0.22),
	BRUTAL: Color(1.0, 0.38, 0.12),
	SAVAGE: Color(0.92, 0.12, 0.12),
	TOUGH: Color(0.28, 0.78, 0.32),
}


static func maybe_apply(enemies: Array[BattleActor], force_terror: bool = false, forced_modifier: String = "", forced_index: int = -1) -> BattleActor:
	var living: Array[BattleActor] = _living(enemies)
	if living.is_empty():
		return null
	if not force_terror and randf() >= TERROR_CHANCE:
		return null
	var index: int = forced_index if forced_index >= 0 and forced_index < living.size() else randi() % living.size()
	var modifier: String = forced_modifier if MODIFIER_COLORS.has(forced_modifier) else _pick_modifier()
	return apply_elite(living[index], modifier)


static func apply_elite(actor: BattleActor, modifier: String) -> BattleActor:
	if actor == null or actor.unit_data == null or not MODIFIER_COLORS.has(modifier):
		return actor
	var data: BattleUnitData = actor.unit_data.duplicate(true) as BattleUnitData
	if data == null:
		data = actor.unit_data.duplicate() as BattleUnitData
	_apply_modifier_stats(data, modifier)
	data.is_terror = true
	if not data.special_classifications.has(modifier):
		data.special_classifications.append(modifier)
	actor.unit_data = data
	actor.current_hp = data.max_hp
	actor.refresh_health_bar()
	return actor


static func name_color(actor: BattleActor) -> Color:
	var modifier: String = elite_modifier(actor)
	if MODIFIER_COLORS.has(modifier):
		return MODIFIER_COLORS[modifier]
	return Color("#ffffff")


static func elite_modifier(actor: BattleActor) -> String:
	if actor == null or actor.unit_data == null or not actor.unit_data.is_terror:
		return ""
	for classification in actor.unit_data.special_classifications:
		if MODIFIER_COLORS.has(classification):
			return classification
	return ""


static func _pick_modifier() -> String:
	var names: Array[String] = [QUICK, BRUTAL, SAVAGE, TOUGH]
	return names[randi() % names.size()]


static func _apply_modifier_stats(data: BattleUnitData, modifier: String) -> void:
	match modifier:
		QUICK:
			data.speed += 3
			data.dodge_chance = _add_percent(data.dodge_chance, 15.0)
			_add_move_accuracy(data, 10.0)
		BRUTAL:
			data.base_damage += 4
			data.crit_chance = _add_percent(data.crit_chance, 18.0)
			data.crit_multiplier += 0.12
		SAVAGE:
			_add_move_accuracy(data, 15.0)
			data.base_damage += 2
			data.crit_chance = _add_percent(data.crit_chance, 27.0)
			data.crit_multiplier += 0.2
		TOUGH:
			data.resistance = _add_percent(data.resistance, 15.0)
			data.max_hp += 18
			data.defense += 4
			data.save = _add_percent(data.save, 8.0)


static func _add_percent(current: float, points: float) -> float:
	if current > 1.0:
		return current + points
	return current + (points / 100.0)


static func _add_move_accuracy(data: BattleUnitData, points: float) -> void:
	if data == null:
		return
	var updated: Array[BattleMoveData] = []
	for move in data.moves:
		if move == null:
			updated.append(move)
			continue
		var copy: BattleMoveData = move.duplicate() as BattleMoveData
		if copy == null:
			copy = move
		if copy.uses_accuracy and not copy.lands_without_accuracy():
			copy.accuracy = clampf(_add_percent(copy.accuracy, points), 0.01, 0.99)
		updated.append(copy)
	data.moves = updated


static func _living(enemies: Array[BattleActor]) -> Array[BattleActor]:
	var living: Array[BattleActor] = []
	for actor in enemies:
		if actor == null or actor.is_queued_for_deletion() or actor.is_defeated() or actor.unit_data == null:
			continue
		living.append(actor)
	return living
