extends Resource
class_name BattleUnitData

@export var display_name: String = "Unit"
@export var max_hp: int = 100
@export var speed: int = 10
@export var base_damage: int = 10
@export var defense: int = 0

@export_range(0.5, 3.0, 0.05) var unit_size_rating: float = 1.0
@export_range(0.5, 2.0, 0.05) var health_bar_width_multiplier: float = 1.0

# Position of the health bar relative to the actor's origin.
# Tune this per character in the inspector.
@export var health_bar_offset: Vector2 = Vector2(0, 14)

@export_range(0.0, 1.0, 0.01) var crit_chance: float = 0.05
@export_range(0.0, 1.0, 0.01) var weak_chance: float = 0.05

@export var moves: Array[BattleMoveData] = []
