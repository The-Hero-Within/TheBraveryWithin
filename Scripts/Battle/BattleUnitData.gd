extends Resource
class_name BattleUnitData

@export var id: String = ""
@export var display_name: String = "Unit"
@export var unit_type: String = ""
## Hidden enemy combat role. Not shown in the UI.
@export var hidden_role: String = ""
@export var is_terror: bool = false
## Adjectives such as Terrifying, Quick, Brutal, Savage, Tough. Boss may be stored here and is not displayed.
@export var special_classifications: PackedStringArray = []
@export var max_hp: int = 100
@export var max_bp: int = 100
@export var speed: int = 10
## Visible player Fear. Empty keeps the current --- placeholder.
@export var fear: String = ""

# Optional explicit idle animation. If empty, BattleActor falls back to
# "<display_name>Idle", then "Idle", then the first animation found.
@export var idle_animation: String = ""
@export var base_damage: int = 10
@export var defense: int = 0

@export_range(0.5, 3.0, 0.05) var unit_size_rating: float = 1.0

## Hidden combat stats. Existing crit/weak chance values stay as they are.
@export_range(0.0, 1.0, 0.01) var crit_chance: float = 0.05
@export_range(0.0, 1.0, 0.01) var weak_chance: float = 0.05
## PLACEHOLDER_UNSET = -1. Bryson has not given these numbers yet.
const UNSET_STAT: float = -1.0
@export var crit_multiplier: float = UNSET_STAT
@export var weak_hit_multiplier: float = UNSET_STAT
@export var accuracy: float = UNSET_STAT
@export var resistance: float = UNSET_STAT
@export var dodge_chance: float = UNSET_STAT

@export var moves: Array[BattleMoveData] = []


func has_accuracy() -> bool:
	return accuracy >= 0.0
