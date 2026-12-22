extends RefCounted
class_name BattleUnitTypes

## Player and enemy type names, plus Terror display.
## Boss is a special classification and is not shown on inspect/HUD.

const PLAYER_TYPES: PackedStringArray = ["Deadeye", "Gunslinger", "Support", "Brute"]
const ENEMY_TYPES: PackedStringArray = [
	"Beast",
	"Hound",
	"Reptile",
	"Demon",
	"Illusion",
	"Spectre",
	"Feline",
	"Avian",
	"Undead",
]
const SPECIAL_CLASSIFICATIONS: PackedStringArray = [
	"Terrifying",
	"Quick",
	"Brutal",
	"Savage",
	"Tough",
]
const BOSS_CLASSIFICATION := "Boss"
const TERROR_SUFFIX := "Terror"


static func is_enemy(actor: BattleActor) -> bool:
	return actor != null and actor.is_in_group("battle_enemies")


static func shows_bravery_points(actor: BattleActor) -> bool:
	return actor != null and not is_enemy(actor)


static func type_display(actor: BattleActor) -> String:
	if actor == null or actor.unit_data == null:
		return ""
	var unit_type: String = actor.unit_data.unit_type.strip_edges()
	if unit_type.is_empty():
		return ""
	if is_enemy(actor) and actor.unit_data.is_terror:
		return "Type: %s %s" % [unit_type, TERROR_SUFFIX]
	return "Type: %s" % unit_type
