extends Node2D
class_name BattleActor

@export var unit_data: BattleUnitData

var current_hp: int = 0


func _ready() -> void:
	if unit_data == null:
		push_warning(name + " has no BattleUnitData assigned.")
		return
	current_hp = unit_data.max_hp


func is_defeated() -> bool:
	return current_hp <= 0


func get_sprite() -> AnimatedSprite2D:
	for child in get_children():
		if child is AnimatedSprite2D:
			return child as AnimatedSprite2D
	return null


func get_idle_animation_name() -> StringName:
	var sprite := get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return StringName("")

	if unit_data != null:
		var named_idle := StringName(unit_data.display_name + "Idle")
		if sprite.sprite_frames.has_animation(named_idle):
			return named_idle

	if sprite.sprite_frames.has_animation("Idle"):
		return StringName("Idle")

	var names := sprite.sprite_frames.get_animation_names()
	if names.size() > 0:
		return StringName(names[0])

	return StringName("")
