extends Resource
class_name BattleUnitData

@export var id: String = ""
@export var display_name: String = "Unit"
@export var unit_type: String = ""
## Hidden enemy combat role. Not shown in the UI.
@export var hidden_role: String = ""
## Hidden enemy gold tier. 0 means unset. Not shown in the UI.
@export var tier: int = 0
@export var is_terror: bool = false
## Adjectives such as Terrifying, Quick, Brutal, Savage, Tough. Boss may be stored here and is not displayed.
@export var special_classifications: PackedStringArray = []
@export var max_hp: int = 100
@export var max_bp: int = 100
@export var speed: int = 10
## Visible player Fear. Empty keeps the current --- placeholder.
@export var fear: String = ""

# Animation names on this unit's SpriteFrames. Empty means the sheet does not
# have that pose yet, and battle keeps the current fallback.
# Idle falls back to "Idle", then the first animation found.
# Walk falls back to "SheriffWalk", then "Walk", then idle.
@export var idle_animation: String = ""
@export var walk_animation: String = ""
@export var damage_animation: String = ""
@export var death_animation: String = ""
## Friendlies only. Loops in place of idle while Bravery is 0.
## The sheet draws the shake and the slightly blue color. Battle does not add either.
@export var scared_animation: String = ""
@export var base_damage: int = 10
@export var defense: int = 0

@export_range(0.5, 3.0, 0.05) var unit_size_rating: float = 1.0

## Hidden combat stats. Bryson defaults: crit 15%, weak 10%, multipliers 1.25/0.5, dodge 0, resistance 0.
@export_range(0.0, 1.0, 0.01) var crit_chance: float = 0.15
@export_range(0.0, 1.0, 0.01) var weak_chance: float = 0.10
const UNSET_STAT: float = -1.0
@export var crit_multiplier: float = 1.25
@export var weak_hit_multiplier: float = 0.5
@export var resistance: float = 0.0
@export var dodge_chance: float = 0.0
## Hidden. Player Save default is 20; enemy Save default is 0. Luck default is 0.
@export var luck: float = 0.0
@export var save: float = 0.0

@export var moves: Array[BattleMoveData] = []
