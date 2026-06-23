extends Resource
class_name BattleWaveData

# VERSION CHECK: BattleWaveData resource slots v1

# Each slot holds a reusable enemy battle scene, such as SnakeBattleActor.tscn.
# Leave unused slots empty. BattleController will skip empty slots.
@export var enemy_slot_1: PackedScene
@export var enemy_slot_2: PackedScene
@export var enemy_slot_3: PackedScene
@export var enemy_slot_4: PackedScene
@export var enemy_slot_5: PackedScene

# Optional label for organization in the Inspector.
@export var wave_name: String = "Battle Wave"


func get_enemy_scenes() -> Array[PackedScene]:
	var enemy_scenes: Array[PackedScene] = []

	if enemy_slot_1 != null:
		enemy_scenes.append(enemy_slot_1)

	if enemy_slot_2 != null:
		enemy_scenes.append(enemy_slot_2)

	if enemy_slot_3 != null:
		enemy_scenes.append(enemy_slot_3)

	if enemy_slot_4 != null:
		enemy_scenes.append(enemy_slot_4)

	if enemy_slot_5 != null:
		enemy_scenes.append(enemy_slot_5)

	return enemy_scenes


func get_enemy_count() -> int:
	return get_enemy_scenes().size()
