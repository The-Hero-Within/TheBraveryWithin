extends Resource
class_name BattleMoveData

@export var display_name: String = "Move"
@export var animation_name: String = ""

@export var damage_multiplier: float = 1.0
@export var random_damage_min: int = 0
@export var random_damage_max: int = 0
@export var hit_count: int = 1

@export_range(0.0, 1.0, 0.01) var accuracy: float = 1.0
@export_range(0.0, 1.0, 0.01) var crit_chance_bonus: float = 0.0
@export var crit_multiplier: float = 2.0
@export_range(0.0, 1.0, 0.01) var weak_hit_chance: float = 0.0
@export var weak_hit_multiplier: float = 0.5

@export var target_enemies: bool = true

@export var cooldown: int = 0
@export var combo_condition: String = ""  # "" | "target_burning" | "any_crit_this_turn"
## Attack minigame assigned to this move. Use "random" only when the move should pick one.
## Sheriff and Deputy shots assign "shot_ring". Other moves can still use "timing_bar".
@export var minigame_type: String = "timing_bar"
@export var on_hit_apply_status: String = ""
