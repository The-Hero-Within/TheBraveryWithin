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
var _pose_token: int = 0
var _death_holding: bool = false
var _paused_sprite: bool = false


func _ready() -> void:
	# Unit art draws over every unit's bars and status symbols, not just its own.
	var sprite: AnimatedSprite2D = get_sprite()
	if sprite != null:
		sprite.z_index = 1
	_apply_battle_sprite_scale()
	_ensure_animation_hooks()
	if unit_data == null:
		push_warning(name + " has no BattleUnitData assigned.")
		return
	current_hp = unit_data.max_hp
	current_bp = unit_data.max_bp
	refresh_health_bar()


func _process(_delta: float) -> void:
	_sync_animation_pause()


func _apply_battle_sprite_scale() -> void:
	var s: float = UILayoutConstants.BATTLE_SPRITE_SCALE
	if s <= 0.0:
		return
	var sprite: AnimatedSprite2D = get_sprite()
	if sprite == null:
		return
	if is_in_group("battle_enemies"):
		var frame: Vector2 = _idle_frame_size(sprite)
		var frame_size: float = maxf(frame.x, frame.y)
		if frame_size > 0.0 and frame_size < UILayoutConstants.SHERIFF_FRAME_SIZE:
			s = UILayoutConstants.SHERIFF_FRAME_SIZE / frame_size
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# By height, so a wide sprite like a cow keeps its bars at its feet.
		_place_health_bar_under_sprite(sprite, frame.y * s)
	sprite.scale = Vector2(s, s)


func _idle_frame_size(sprite: AnimatedSprite2D) -> Vector2:
	if sprite == null or sprite.sprite_frames == null:
		return Vector2.ZERO
	var idle: StringName = sprite.animation
	if idle == StringName("") or not sprite.sprite_frames.has_animation(idle):
		if sprite.sprite_frames.get_animation_names().is_empty():
			return Vector2.ZERO
		idle = sprite.sprite_frames.get_animation_names()[0]
	if sprite.sprite_frames.get_frame_count(idle) <= 0:
		return Vector2.ZERO
	var frame: Texture2D = sprite.sprite_frames.get_frame_texture(idle, 0)
	if frame == null:
		return Vector2.ZERO
	return frame.get_size()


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
	refresh_status_display()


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
	if _death_holding:
		return
	_play_rest_pose()


func play_walk() -> void:
	var sprite := get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return
	if _death_holding:
		return
	sprite.flip_h = false
	var walk: StringName = get_walk_animation_name()
	if walk != StringName(""):
		_pose_token += 1
		sprite.play(walk)
		return
	play_idle()


func get_walk_animation_name() -> StringName:
	var sprite := get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return StringName("")
	if unit_data != null and unit_data.walk_animation != "" and sprite.sprite_frames.has_animation(unit_data.walk_animation):
		return StringName(unit_data.walk_animation)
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
# idle or scared. Falls back to a short pause when the animation is missing.
func play_move_animation(move: BattleMoveData) -> void:
	var sprite := get_sprite()
	if sprite == null or move == null or move.animation_name == "" or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(move.animation_name):
		await wait_battle_seconds(0.35)
		return

	_pose_token += 1
	sprite.play(move.animation_name)
	await wait_battle_seconds(move_animation_seconds(move))
	play_idle()


## How long the move's animation runs. 0 when the unit has no art for it.
func move_animation_seconds(move: BattleMoveData) -> float:
	var sprite := get_sprite()
	if sprite == null or move == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(move.animation_name):
		return 0.0
	var speed: float = max(sprite.sprite_frames.get_animation_speed(move.animation_name), 8.0)
	return float(sprite.sprite_frames.get_frame_count(move.animation_name)) / speed


## Starts the damage pose once. Does not wait, so turn flow stays the same.
## A later hit restarts it. Missing damage art leaves the current pose alone.
func play_damage() -> void:
	if _death_holding:
		return
	var sprite := get_sprite()
	var damage: StringName = _named_animation(unit_data.damage_animation if unit_data != null else "")
	if sprite == null or damage == StringName(""):
		return
	_ensure_animation_hooks()
	_pose_token += 1
	var token: int = _pose_token
	sprite.play(damage)
	sprite.frame = 0
	_finish_damage_when_done(token, damage)


## Plays death once. The sheet's last frame is the collapsed pose. Returns false
## when death art is missing, so the caller keeps today's wait, then hides.
## The body does not stay: the caller hides the actor after this returns.
func play_death() -> bool:
	var sprite := get_sprite()
	var death: StringName = _named_animation(unit_data.death_animation if unit_data != null else "")
	if sprite == null or death == StringName(""):
		return false
	_ensure_animation_hooks()
	_death_holding = true
	_pose_token += 1
	var frame_count: int = sprite.sprite_frames.get_frame_count(death)
	var speed: float = max(sprite.sprite_frames.get_animation_speed(death), 0.01)
	sprite.play(death)
	sprite.frame = 0
	await wait_battle_seconds(float(frame_count) / speed)
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(death) and frame_count > 0:
		sprite.animation = death
		sprite.frame = frame_count - 1
		sprite.pause()
	return true


func hold_death_frame() -> void:
	var sprite := get_sprite()
	if sprite == null or not _death_holding:
		return
	var death: StringName = _named_animation(unit_data.death_animation if unit_data != null else "")
	if death == StringName("") or sprite.sprite_frames == null:
		return
	var frame_count: int = sprite.sprite_frames.get_frame_count(death)
	if frame_count <= 0:
		return
	sprite.animation = death
	sprite.frame = frame_count - 1
	sprite.pause()


func clear_death_hold() -> void:
	_death_holding = false


func refresh_rest_pose() -> void:
	if _death_holding or is_defeated():
		return
	var sprite := get_sprite()
	if sprite == null:
		return
	if _pose_is_busy(sprite):
		return
	_play_rest_pose()


func wait_battle_seconds(seconds: float) -> void:
	if not is_inside_tree():
		return
	await GamePause.wait(get_tree(), seconds)


func get_idle_animation_name() -> StringName:
	var sprite := get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return StringName("")

	if unit_data != null and unit_data.idle_animation != "" and sprite.sprite_frames.has_animation(unit_data.idle_animation):
		return StringName(unit_data.idle_animation)

	if sprite.sprite_frames.has_animation("Idle"):
		return StringName("Idle")

	var names := sprite.sprite_frames.get_animation_names()
	if names.size() > 0:
		return StringName(names[0])

	return StringName("")


func _play_rest_pose() -> void:
	var sprite := get_sprite()
	if sprite == null:
		return
	_pose_token += 1
	var rest: StringName = _rest_animation_name()
	if rest != StringName(""):
		sprite.play(rest)


func _rest_animation_name() -> StringName:
	var scared: StringName = _scared_animation_name()
	if scared != StringName(""):
		return scared
	return get_idle_animation_name()


func _scared_animation_name() -> StringName:
	if unit_data == null or not BattleBravery.is_friendly(self) or current_bp > 0:
		return StringName("")
	return _named_animation(unit_data.scared_animation)


func _named_animation(animation_name: String) -> StringName:
	var sprite := get_sprite()
	if sprite == null or sprite.sprite_frames == null or animation_name.strip_edges() == "":
		return StringName("")
	if sprite.sprite_frames.has_animation(animation_name):
		return StringName(animation_name)
	return StringName("")


func _pose_is_busy(sprite: AnimatedSprite2D) -> bool:
	if sprite == null:
		return false
	var current: StringName = sprite.animation
	var damage: StringName = _named_animation(unit_data.damage_animation if unit_data != null else "")
	if damage != StringName("") and current == damage and sprite.is_playing():
		return true
	var death: StringName = _named_animation(unit_data.death_animation if unit_data != null else "")
	if death != StringName("") and current == death:
		return true
	if is_walking():
		return true
	return false


func _finish_damage_when_done(token: int, damage: StringName) -> void:
	var sprite := get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return
	var frame_count: int = sprite.sprite_frames.get_frame_count(damage)
	var speed: float = max(sprite.sprite_frames.get_animation_speed(damage), 0.01)
	await wait_battle_seconds(float(frame_count) / speed)
	if token != _pose_token or _death_holding:
		return
	if is_defeated() and _named_animation(unit_data.death_animation if unit_data != null else "") != StringName(""):
		return
	play_idle()


func _ensure_animation_hooks() -> void:
	var sprite := get_sprite()
	if sprite == null:
		return
	if not sprite.animation_finished.is_connected(_on_sprite_animation_finished):
		sprite.animation_finished.connect(_on_sprite_animation_finished)


func _on_sprite_animation_finished() -> void:
	var sprite := get_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return
	if _death_holding:
		hold_death_frame()
		return
	var current: StringName = sprite.animation
	if current == get_idle_animation_name() or current == _scared_animation_name() or current == get_walk_animation_name():
		if current != StringName(""):
			sprite.play(current)


func _battle_paused() -> bool:
	if not is_inside_tree():
		return false
	if get_tree().paused:
		return true
	var node: Node = self
	while node != null:
		if node.has_method("is_battle_paused") and bool(node.call("is_battle_paused")):
			return true
		node = node.get_parent()
	var parent_node: Node = get_parent()
	if parent_node != null:
		var settings: Node = parent_node.get_node_or_null("SettingsMenu")
		if settings != null and settings.has_method("is_battle_paused") and bool(settings.call("is_battle_paused")):
			return true
	return false


func _sync_animation_pause() -> void:
	var sprite := get_sprite()
	if sprite == null:
		return
	if _battle_paused():
		if sprite.is_playing():
			sprite.pause()
			_paused_sprite = true
		return
	if _paused_sprite:
		_paused_sprite = false
		if _death_holding:
			hold_death_frame()
		elif not sprite.is_playing() and sprite.animation != StringName(""):
			var resume_frame: int = sprite.frame
			sprite.play()
			sprite.frame = resume_frame


func has_status(status: String) -> bool:
	return active_statuses.has(status)


func status_remaining(status: String) -> int:
	return int(status_turns.get(status, 0))


func apply_status(status: String, turns: int = 0) -> void:
	BattleStatusApply.apply(self, status, turns)


func set_status_turns(status: String, turns: int) -> void:
	if status.strip_edges() == "" or BattleStatusCatalog.is_blocked(status):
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
