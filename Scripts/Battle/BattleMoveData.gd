extends Resource
class_name BattleMoveData

@export var display_name: String = "Move"
@export var description: String = ""
@export var animation_name: String = ""
## Seconds into the animation when the move fires. A gunshot sounds then.
@export var fire_seconds: float = 0.6

@export var damage_multiplier: float = 1.0
@export var random_damage_min: int = 0
@export var random_damage_max: int = 0
@export var hit_count: int = 1

## Attack hit chance. Buff moves leave uses_accuracy false and ignore this.
@export_range(0.0, 1.0, 0.01) var accuracy: float = 0.90
@export var uses_accuracy: bool = true
## Teammate buffs, heals, and damage always land unless a move turns this off.
@export var always_lands: bool = false
## "attack", "buff", or "passive"
@export var move_kind: String = "attack"
@export var is_passive: bool = false
@export var passive_id: String = ""
@export_range(0.0, 1.0, 0.01) var crit_chance_bonus: float = 0.0
## Unset (-1) uses unit crit chance plus crit_chance_bonus.
@export var crit_chance: float = -1.0
@export var crit_multiplier: float = 2.0
@export_range(0.0, 1.0, 0.01) var weak_hit_chance: float = 0.0
@export var weak_hit_multiplier: float = 0.5

@export var target_enemies: bool = true

@export var cooldown: int = 0
## Combo follow-up condition. Empty means this move never chains.
## "previous_landed" | "any_crit_this_turn" | "target_burning" | "target_bleeding"
@export var combo_condition: String = ""
## Attack minigame assigned to this move. Use "random" only when the move should pick one.
## Sheriff and Deputy shots assign "shot_ring". Other moves can still use "timing_bar".
@export var minigame_type: String = "timing_bar"
## Extra shot rings for one use. 1 keeps the current single-ring shot.
@export var shot_ring_count: int = 1
## Seconds between multi-ring spawns. Fan The Hammer uses 0.15.
@export var shot_ring_interval: float = 0.0
@export var on_hit_apply_status: String = ""
@export_range(0.0, 1.0, 0.01) var on_hit_status_chance: float = 1.0
@export var on_hit_status_turns: int = 0
@export var bravery_amount: int = 0
@export var bravery_fail_amount: int = 0
@export var bravery_perfect_amount: int = 0
@export var apply_status: String = ""
@export var apply_status_turns: int = 0
@export var perfect_status_extra_turns: int = 0


func uses_multi_shot_rings() -> bool:
	return shot_ring_count > 1 and minigame_type.strip_edges() == "shot_ring"


func is_buff() -> bool:
	return move_kind.strip_edges() == "buff"


func is_passive_move() -> bool:
	return is_passive or move_kind.strip_edges() == "passive"


func lands_without_accuracy() -> bool:
	return is_buff() or is_passive_move() or always_lands or not target_enemies or not uses_accuracy
