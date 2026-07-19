extends Node2D
class_name BattleActor

@export var unit_data: BattleUnitData

@onready var health_bar: HealthBar = get_node_or_null("HealthBar")

var current_hp: int = 0

# Optional per-instance label (e.g. "Snake A" when a wave spawns duplicates).
var display_label: String = ""


func _ready() -> void:
	if unit_data == null:
		push_warning(name + " has no BattleUnitData assigned.")
		return
	current_hp = unit_data.max_hp
	refresh_health_bar()


func refresh_health_bar() -> void:
	if health_bar == null or unit_data == null:
		return
	health_bar.set_health(current_hp, unit_data.max_hp)


func is_defeated() -> bool:
	return current_hp <= 0


func get_display_name() -> String:
	if display_label != "":
		return display_label
	if unit_data != null:
		return unit_data.display_name
	return String(name)


func get_sprite() -> AnimatedSprite2D:
	for child in get_children():
		if child is AnimatedSprite2D:
			return child as AnimatedSprite2D
	return null


func play_idle() -> void:
	var sprite := get_sprite()
	if sprite == null:
		return
	var idle: StringName = get_idle_animation_name()
	if idle != StringName(""):
		sprite.play(idle)


# Plays the move's animation once, waits for it to finish, then returns to
# idle. Falls back to a short pause when the animation is missing.
func play_move_animation(move: BattleMoveData) -> void:
	var sprite := get_sprite()
	if sprite == null or move == null or move.animation_name == "" or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(move.animation_name):
		await get_tree().create_timer(0.35).timeout
		return

	var frame_count: int = sprite.sprite_frames.get_frame_count(move.animation_name)
	var speed: float = max(sprite.sprite_frames.get_animation_speed(move.animation_name), 8.0)
	sprite.play(move.animation_name)
	await get_tree().create_timer(float(frame_count) / speed).timeout
	play_idle()


func get_idle_animation_name() -> StringName:
	var sprite := get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return StringName("")

	if unit_data != null:
		if unit_data.idle_animation != "" and sprite.sprite_frames.has_animation(unit_data.idle_animation):
			return StringName(unit_data.idle_animation)

		var named_idle := StringName(unit_data.display_name + "Idle")
		if sprite.sprite_frames.has_animation(named_idle):
			return named_idle

	if sprite.sprite_frames.has_animation("Idle"):
		return StringName("Idle")

	var names := sprite.sprite_frames.get_animation_names()
	if names.size() > 0:
		return StringName(names[0])

	return StringName("")
