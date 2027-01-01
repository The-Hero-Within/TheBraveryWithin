extends Node2D
class_name BattleActor

@export var unit_data: BattleUnitData

@onready var health_bar: HealthBar = get_node_or_null("HealthBar")

var current_hp: int = 0
var current_bp: int = 0
var display_label: String = ""

var active_statuses: Array[String] = []
var status_turns: Dictionary = {}
var status_fresh: Dictionary = {}
var afraid_sources: Array[String] = []
var speed_bonus: int = 0
var speed_bonus_turns: int = 0
var speed_bonus_fresh: bool = false
var _move_cooldowns: Dictionary = {}
var _combo_blocked_moves: Array = []
var _status_display: BattleStatusDisplay


func _ready() -> void:
	_apply_battle_sprite_scale()
	if unit_data == null:
		push_warning(name + " has no BattleUnitData assigned.")
		return
	current_hp = unit_data.max_hp
	current_bp = unit_data.max_bp
	refresh_health_bar()


func _apply_battle_sprite_scale() -> void:
	var s: float = UILayoutConstants.BATTLE_SPRITE_SCALE
	if s <= 0.0:
		return
	var sprite: AnimatedSprite2D = get_sprite()
	if sprite == null:
		return
	if is_in_group("battle_enemies"):
		var frame_size: float = _idle_frame_size(sprite)
		if frame_size > 0.0 and frame_size < UILayoutConstants.SHERIFF_FRAME_SIZE:
			s = UILayoutConstants.SHERIFF_FRAME_SIZE / frame_size
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_place_health_bar_under_sprite(sprite, frame_size * s)
	sprite.scale = Vector2(s, s)


func _idle_frame_size(sprite: AnimatedSprite2D) -> float:
	if sprite == null or sprite.sprite_frames == null:
		return 0.0
	var idle: StringName = sprite.animation
	if idle == StringName("") or not sprite.sprite_frames.has_animation(idle):
		if sprite.sprite_frames.get_animation_names().is_empty():
			return 0.0
		idle = sprite.sprite_frames.get_animation_names()[0]
	if sprite.sprite_frames.get_frame_count(idle) <= 0:
		return 0.0
	var frame: Texture2D = sprite.sprite_frames.get_frame_texture(idle, 0)
	if frame == null:
		return 0.0
	return float(max(frame.get_width(), frame.get_height()))


func _place_health_bar_under_sprite(sprite: AnimatedSprite2D, drawn_size: float) -> void:
	if health_bar == null or sprite == null or drawn_size <= 0.0:
		return
	health_bar.position.y = sprite.position.y + drawn_size * 0.5 + 2.0


func refresh_health_bar() -> void:
	if health_bar == null or unit_data == null:
		return
	health_bar.set_health(current_hp, unit_data.max_hp)
	health_bar.set_bravery(current_bp, unit_data.max_bp, is_in_group("battle_players"))
	health_bar.set_unit_name(get_display_name())
	health_bar.set_name_color(BattleTerrorApply.name_color(self))
	refresh_status_display()


func is_defeated() -> bool:
	return current_hp <= 0


func effective_speed() -> int:
	var base_speed: int = unit_data.speed if unit_data != null else 1
	return BattleSlow.apply_to_speed(self, max(base_speed + speed_bonus, 1))


func apply_speed_bonus(bonus: int, turns: int) -> void:
	speed_bonus = bonus
	speed_bonus_turns = turns
	speed_bonus_fresh = true


func tick_speed_bonus() -> bool:
	if speed_bonus_turns <= 0:
		return false
	if speed_bonus_fresh:
		speed_bonus_fresh = false
		return false
	speed_bonus_turns -= 1
	if speed_bonus_turns > 0:
		return false
	speed_bonus = 0
	speed_bonus_fresh = false
	return true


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


func play_walk() -> void:
	var sprite := get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return
	sprite.flip_h = false
	var walk: StringName = get_walk_animation_name()
	if walk != StringName(""):
		sprite.play(walk)
		return
	play_idle()


func get_walk_animation_name() -> StringName:
	var sprite := get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return StringName("")
	if unit_data != null and unit_data.display_name == "Sheriff" and sprite.sprite_frames.has_animation("SheriffWalkRight"):
		return StringName("SheriffWalkRight")
	if unit_data != null:
		var named_walk := StringName(unit_data.display_name + "Walk")
		if sprite.sprite_frames.has_animation(named_walk):
			return named_walk
	if sprite.sprite_frames.has_animation("SheriffWalk"):
		return StringName("SheriffWalk")
	if sprite.sprite_frames.has_animation("Walk"):
		return StringName("Walk")
	return StringName("")


func is_walking() -> bool:
	var sprite := get_sprite()
	if sprite == null:
		return false
	var walk: StringName = get_walk_animation_name()
	return walk != StringName("") and sprite.animation == walk and sprite.is_playing()


# Plays the move's animation once, waits for it to finish, then returns to
# idle. Falls back to a short pause when the animation is missing.
func play_move_animation(move: BattleMoveData) -> void:
	var sprite := get_sprite()
	if sprite == null or move == null or move.animation_name == "" or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(move.animation_name):
		await get_tree().create_timer(0.35, false).timeout
		return

	var frame_count: int = sprite.sprite_frames.get_frame_count(move.animation_name)
	var speed: float = max(sprite.sprite_frames.get_animation_speed(move.animation_name), 8.0)
	sprite.play(move.animation_name)
	await get_tree().create_timer(float(frame_count) / speed, false).timeout
	play_idle()


func has_status(status: String) -> bool:
	return active_statuses.has(status)


func status_remaining(status: String) -> int:
	return int(status_turns.get(status, 0))


func apply_status(status: String, turns: int = 0) -> void:
	BattleStatusApply.apply(self, status, turns)


func set_status_turns(status: String, turns: int) -> void:
	if status.strip_edges() == "":
		return
	var remaining: int = max(turns, 1)
	if has_status(status):
		remaining = max(status_remaining(status), remaining)
	else:
		active_statuses.append(status)
	status_turns[status] = remaining
	if status == BattleSlow.STATUS_ID or status == BattleDazed.STATUS_ID:
		status_fresh[status] = true
	refresh_status_display()


func clear_status(status: String) -> void:
	active_statuses.erase(status)
	status_turns.erase(status)
	status_fresh.erase(status)
	refresh_status_display()


func clear_all_statuses() -> void:
	active_statuses.clear()
	status_turns.clear()
	status_fresh.clear()
	afraid_sources.clear()
	refresh_status_display()


func tick_status_timers() -> PackedStringArray:
	var expired: PackedStringArray = []
	for status in active_statuses.duplicate():
		if status == BattleStatusCatalog.AFRAID or status == BattleStatusCatalog.TERRIFIED:
			continue
		if bool(status_fresh.get(status, false)):
			status_fresh[status] = false
			continue
		var remaining: int = status_remaining(status) - 1
		if remaining <= 0:
			clear_status(status)
			expired.append(status)
		else:
			status_turns[status] = remaining
	refresh_status_display()
	return expired


func status_display_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for status in active_statuses:
		var shown: String = BattleStatusCatalog.display_name(status)
		if shown != "":
			names.append(shown)
	return names


func refresh_status_display() -> void:
	_ensure_status_display()
	if _status_display != null:
		_status_display.refresh(self)


func _ensure_status_display() -> void:
	if _status_display != null:
		return
	_status_display = get_node_or_null("BattleStatusDisplay") as BattleStatusDisplay
	if _status_display != null:
		return
	_status_display = BattleStatusDisplay.new()
	_status_display.name = "BattleStatusDisplay"
	add_child(_status_display)


func is_move_on_cooldown(move: BattleMoveData) -> bool:
	return move_cooldown_remaining(move) > 0


func move_cooldown_remaining(move: BattleMoveData) -> int:
	return int(_move_cooldowns.get(move, 0))


func is_move_combo_blocked(move: BattleMoveData) -> bool:
	return _combo_blocked_moves.has(move) and is_move_on_cooldown(move)


func start_move_cooldown(move: BattleMoveData, was_manual: bool) -> void:
	if move.cooldown <= 0:
		return
	# Cooldowns tick at the start of this actor's turn. Store one extra turn so
	# a 1-turn cooldown still blocks the next turn after that tick.
	_move_cooldowns[move] = move.cooldown + 1
	if was_manual and not _combo_blocked_moves.has(move):
		_combo_blocked_moves.append(move)


func tick_cooldowns() -> void:
	for move in _move_cooldowns.keys():
		_move_cooldowns[move] -= 1
		if _move_cooldowns[move] <= 0:
			_move_cooldowns.erase(move)
			_combo_blocked_moves.erase(move)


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
