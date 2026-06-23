extends Node2D

# ============================================================
# NODE REFERENCES
# ============================================================

@onready var sheriff: Node2D = $Sheriff
@onready var sheriff_sprite: AnimatedSprite2D = $Sheriff/SheriffSprite

@onready var snake: Node2D = $Snake
@onready var snake_sprite: AnimatedSprite2D = $Snake/SnakeSprite

@onready var camera: Camera2D = $Camera2D

@onready var dialogue_box: CanvasLayer = $DialogueBox
@onready var dialogue_text: Label = $DialogueBox/Panel/DialogueText


# ============================================================
# CONSTANTS
# ============================================================

const ENEMY_GROUP_NAME: StringName = &"battle_enemies"

const PLAYER_ID: String = "sheriff"
const PLAYER_DISPLAY_NAME: String = "Sheriff"

const PLAYER_MAX_HP: int = 100
const DEFAULT_ENEMY_MAX_HP: int = 60
const DEFAULT_ENEMY_ATTACK_DAMAGE: int = 10

const PLAYER_SHOOT_DAMAGE: int = 15
const PLAYER_SHOOT_ANIMATION: String = "SheriffShoot"
const PLAYER_IDLE_ANIMATION: String = "SheriffIdle"
const PLAYER_WALK_ANIMATION: String = "SheriffWalk"

const FLOATING_HUD_SIZE: Vector2 = Vector2(76, 24)
const FLOATING_HP_BAR_SIZE: Vector2 = Vector2(54, 6)
const FLOATING_HUD_OFFSET: Vector2 = Vector2(0, -42)


# ============================================================
# INTRO / DIALOGUE VARIABLES
# ============================================================

var sheriff_speed: float = 55.0
var stop_distance_from_snake: float = 80.0

var walking_to_snake: bool = false
var dialogue_active: bool = false
var dialogue_index: int = 0

var dialogue_lines: Array[String] = [
	"Sheriff: Not again. These damned snakes...",
	"Sheriff: Always cloggin' up the walkin' path...",
	"Sheriff: Scarin' the horses n' such.",
	"Snake: Hssss...",
	"Sheriff: If this keeps up...",
	"Sheriff: I'll get a new pair o' snakeskin boots in no time.",
	"Snake: Hssss...",
	"Sheriff: Damn I hate snakes."
]


# ============================================================
# BATTLE STATE
# ============================================================

var battle_active: bool = false
var player_turn: bool = false

var battle_units: Dictionary = {}
var turn_queue: Array[String] = []
var current_turn_index: int = 0
var current_turn_unit_id: String = ""

var current_action_menu: String = "main"


# ============================================================
# BATTLE UI
# ============================================================

var battle_ui: CanvasLayer

var action_panel: PanelContainer
var action_box: HBoxContainer

var attack_button: Button
var items_button: Button
var run_button: Button

var shoot_button: Button
var back_button: Button

var turn_order_panel: PanelContainer
var turn_order_list: HBoxContainer

var combat_thought_panel: PanelContainer
var combat_thought_text: Label

var floating_huds: Dictionary = {}


# ============================================================
# READY / PROCESS / INPUT
# ============================================================

func _ready() -> void:
	dialogue_box.visible = false

	camera.enabled = true
	camera.zoom = Vector2(1.8, 1.8)
	camera.global_position = sheriff.global_position + Vector2(0, -30)

	play_animation_if_available(sheriff_sprite, PLAYER_IDLE_ANIMATION)
	play_animation_if_available(snake_sprite, "SnakeIdle")

	start_intro()


func _process(delta: float) -> void:
	if walking_to_snake:
		move_sheriff(delta)
		follow_sheriff()

	if battle_active:
		update_floating_hud_positions()


func _input(event: InputEvent) -> void:
	if dialogue_active and event.is_action_pressed("ui_accept"):
		next_dialogue()


# ============================================================
# INTRO SEQUENCE
# ============================================================

func start_intro() -> void:
	var tween: Tween = create_tween()

	tween.tween_property(camera, "zoom", Vector2(2.5, 2.5), 1.0)
	tween.tween_interval(0.4)
	tween.tween_callback(start_walking)


func start_walking() -> void:
	walking_to_snake = true
	play_animation_if_available(sheriff_sprite, PLAYER_WALK_ANIMATION)


func move_sheriff(delta: float) -> void:
	var target_x: float = snake.global_position.x - stop_distance_from_snake

	sheriff.global_position.x += sheriff_speed * delta

	if sheriff.global_position.x >= target_x:
		sheriff.global_position.x = target_x
		stop_sheriff()


func follow_sheriff() -> void:
	camera.global_position = sheriff.global_position + Vector2(0, -30)


func stop_sheriff() -> void:
	walking_to_snake = false
	play_animation_if_available(sheriff_sprite, PLAYER_IDLE_ANIMATION)

	var tween: Tween = create_tween()

	tween.tween_property(camera, "global_position", sheriff.global_position + Vector2(40, -35), 1.0)
	tween.parallel().tween_property(camera, "zoom", Vector2(2.5, 2.5), 1.0)
	tween.tween_callback(start_dialogue)


# ============================================================
# CUTSCENE DIALOGUE
# ============================================================

func start_dialogue() -> void:
	dialogue_active = true
	dialogue_index = 0

	dialogue_box.visible = true
	dialogue_text.text = dialogue_lines[dialogue_index]


func next_dialogue() -> void:
	dialogue_index += 1

	if dialogue_index >= dialogue_lines.size():
		end_dialogue()
	else:
		dialogue_text.text = dialogue_lines[dialogue_index]


func end_dialogue() -> void:
	dialogue_active = false
	dialogue_box.visible = false

	start_battle()


# ============================================================
# BATTLE STARTUP
# ============================================================

func start_battle() -> void:
	battle_active = true
	player_turn = false
	current_turn_index = 0
	current_turn_unit_id = ""

	create_battle_ui()

	clear_battle_units()
	clear_floating_huds()

	register_battle_units()
	rebuild_turn_queue()
	create_all_floating_huds()

	battle_ui.visible = true
	combat_thought_panel.visible = false

	begin_current_turn()


func clear_battle_units() -> void:
	battle_units.clear()
	turn_queue.clear()


func register_battle_units() -> void:
	register_battle_unit(
		PLAYER_ID,
		sheriff,
		PLAYER_DISPLAY_NAME,
		PLAYER_MAX_HP,
		0,
		true,
		sheriff_sprite
	)

	var enemies: Array[Node] = get_tree().get_nodes_in_group(ENEMY_GROUP_NAME)

	# Fallback so your current scene still works even if you forget to add Snake to the group.
	if enemies.is_empty() and is_instance_valid(snake):
		enemies.append(snake)

	for enemy in enemies:
		if enemy == sheriff:
			continue

		if not enemy is Node2D:
			continue

		var enemy_node := enemy as Node2D
		var enemy_id: String = make_unique_unit_id(enemy_node)

		var display_name: String = String(enemy_node.name)
		if enemy_node.has_meta("display_name"):
			display_name = String(enemy_node.get_meta("display_name"))

		var max_hp: int = DEFAULT_ENEMY_MAX_HP
		if enemy_node.has_meta("max_hp"):
			max_hp = int(enemy_node.get_meta("max_hp"))

		var attack_damage: int = DEFAULT_ENEMY_ATTACK_DAMAGE
		if enemy_node.has_meta("attack_damage"):
			attack_damage = int(enemy_node.get_meta("attack_damage"))

		var enemy_sprite: AnimatedSprite2D = find_first_animated_sprite(enemy_node)

		register_battle_unit(
			enemy_id,
			enemy_node,
			display_name,
			max_hp,
			attack_damage,
			false,
			enemy_sprite
		)


func register_battle_unit(
	unit_id: String,
	node: Node2D,
	display_name: String,
	max_hp: int,
	attack_damage: int,
	is_player: bool,
	sprite: AnimatedSprite2D
) -> void:
	battle_units[unit_id] = {
		"id": unit_id,
		"node": node,
		"display_name": display_name,
		"hp": max_hp,
		"max_hp": max_hp,
		"attack_damage": attack_damage,
		"is_player": is_player,
		"sprite": sprite
	}


func make_unique_unit_id(unit_node: Node2D) -> String:
	var base_id: String = String(unit_node.name).to_lower().replace(" ", "_")
	var final_id: String = base_id
	var number: int = 2

	while battle_units.has(final_id):
		final_id = base_id + "_" + str(number)
		number += 1

	return final_id


func find_first_animated_sprite(root: Node) -> AnimatedSprite2D:
	for child in root.get_children():
		if child is AnimatedSprite2D:
			return child as AnimatedSprite2D

	for child in root.get_children():
		var found: AnimatedSprite2D = find_first_animated_sprite(child)
		if found != null:
			return found

	return null


# ============================================================
# TURN SYSTEM
# ============================================================

func rebuild_turn_queue() -> void:
	turn_queue.clear()

	if is_unit_alive(PLAYER_ID):
		turn_queue.append(PLAYER_ID)

	var enemy_ids: Array[String] = []

	for unit_id in battle_units.keys():
		var data: Dictionary = battle_units[unit_id]

		if data["is_player"]:
			continue

		if int(data["hp"]) <= 0:
			continue

		enemy_ids.append(unit_id)

	enemy_ids.sort()

	for enemy_id in enemy_ids:
		turn_queue.append(enemy_id)

	if current_turn_index >= turn_queue.size():
		current_turn_index = 0


func begin_current_turn() -> void:
	if not battle_active:
		return

	if check_battle_end():
		return

	rebuild_turn_queue()

	if turn_queue.is_empty():
		return

	if current_turn_index >= turn_queue.size():
		current_turn_index = 0

	current_turn_unit_id = turn_queue[current_turn_index]

	if not is_unit_alive(current_turn_unit_id):
		finish_current_turn()
		return

	update_turn_order_ui()

	var unit_data: Dictionary = battle_units[current_turn_unit_id]

	if bool(unit_data["is_player"]):
		begin_player_turn()
	else:
		begin_enemy_turn(current_turn_unit_id)


func finish_current_turn() -> void:
	if not battle_active:
		return

	current_turn_index += 1

	if current_turn_index >= turn_queue.size():
		current_turn_index = 0

	begin_current_turn()


func begin_player_turn() -> void:
	player_turn = true
	current_action_menu = "main"

	show_main_action_menu()
	set_action_buttons_enabled(true)

	combat_thought_panel.visible = false
	update_turn_order_ui()


func begin_enemy_turn(enemy_id: String) -> void:
	player_turn = false
	set_action_buttons_enabled(false)
	show_main_action_menu()

	run_enemy_turn(enemy_id)


func run_enemy_turn(enemy_id: String) -> void:
	if not battle_active:
		return

	if not battle_units.has(enemy_id):
		finish_current_turn()
		return

	var enemy_data: Dictionary = battle_units[enemy_id]

	if int(enemy_data["hp"]) <= 0:
		finish_current_turn()
		return

	var enemy_name: String = String(enemy_data["display_name"])
	var attack_damage: int = int(enemy_data["attack_damage"])

	show_combat_thought(enemy_name + " attacks!")

	await get_tree().create_timer(0.6).timeout

	damage_unit(PLAYER_ID, attack_damage)

	if check_battle_end():
		return

	await get_tree().create_timer(0.6).timeout

	finish_current_turn()


func update_turn_order_ui() -> void:
	if turn_order_list == null:
		return

	for child in turn_order_list.get_children():
		child.queue_free()

	if turn_queue.is_empty():
		return

	for offset in range(turn_queue.size()):
		var index: int = (current_turn_index + offset) % turn_queue.size()
		var unit_id: String = turn_queue[index]

		if not battle_units.has(unit_id):
			continue

		if not is_unit_alive(unit_id):
			continue

		var data: Dictionary = battle_units[unit_id]
		var label := Label.new()

		if offset == 0:
			label.text = "▶ " + String(data["display_name"])
		else:
			label.text = String(data["display_name"])

		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		turn_order_list.add_child(label)


# ============================================================
# BATTLE END CHECKS
# ============================================================

func check_battle_end() -> bool:
	if not is_unit_alive(PLAYER_ID):
		lose_battle()
		return true

	if get_living_enemy_ids().is_empty():
		win_battle()
		return true

	return false


func win_battle() -> void:
	battle_active = false
	player_turn = false

	set_action_buttons_enabled(false)
	show_combat_thought("That takes care of that. No snake gets the better of me.")

	update_turn_order_ui()


func lose_battle() -> void:
	battle_active = false
	player_turn = false

	set_action_buttons_enabled(false)
	show_combat_thought("That snake got me good...")

	update_turn_order_ui()


func is_unit_alive(unit_id: String) -> bool:
	if not battle_units.has(unit_id):
		return false

	return int(battle_units[unit_id]["hp"]) > 0


func get_living_enemy_ids() -> Array[String]:
	var living_enemies: Array[String] = []

	for unit_id in battle_units.keys():
		var data: Dictionary = battle_units[unit_id]

		if bool(data["is_player"]):
			continue

		if int(data["hp"]) > 0:
			living_enemies.append(unit_id)

	return living_enemies


func get_first_living_enemy_id() -> String:
	var living_enemies: Array[String] = get_living_enemy_ids()

	if living_enemies.is_empty():
		return ""

	return living_enemies[0]


# ============================================================
# BATTLE UI CREATION
# ============================================================

func create_battle_ui() -> void:
	if battle_ui != null:
		return

	battle_ui = CanvasLayer.new()
	battle_ui.name = "BattleUI"
	battle_ui.layer = 10
	add_child(battle_ui)

	create_action_panel()
	create_turn_order_panel()
	create_combat_thought_panel()

	combat_thought_panel.visible = false


func create_action_panel() -> void:
	action_panel = PanelContainer.new()
	action_panel.name = "ActionPanel"
	battle_ui.add_child(action_panel)

	action_panel.anchor_left = 0.5
	action_panel.anchor_right = 0.5
	action_panel.anchor_top = 1.0
	action_panel.anchor_bottom = 1.0

	action_panel.offset_left = -190
	action_panel.offset_right = 190
	action_panel.offset_top = -82
	action_panel.offset_bottom = -25

	action_box = HBoxContainer.new()
	action_box.alignment = BoxContainer.ALIGNMENT_CENTER
	action_box.add_theme_constant_override("separation", 10)
	action_panel.add_child(action_box)


func create_turn_order_panel() -> void:
	turn_order_panel = PanelContainer.new()
	turn_order_panel.name = "TurnOrderPanel"
	battle_ui.add_child(turn_order_panel)

	turn_order_panel.anchor_left = 0.5
	turn_order_panel.anchor_right = 0.5
	turn_order_panel.anchor_top = 0.0
	turn_order_panel.anchor_bottom = 0.0

	turn_order_panel.offset_left = -150
	turn_order_panel.offset_right = 150
	turn_order_panel.offset_top = 12
	turn_order_panel.offset_bottom = 58

	var main_box := VBoxContainer.new()
	main_box.add_theme_constant_override("separation", 1)
	turn_order_panel.add_child(main_box)

	var title := Label.new()
	title.text = "TURN ORDER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_box.add_child(title)

	turn_order_list = HBoxContainer.new()
	turn_order_list.alignment = BoxContainer.ALIGNMENT_CENTER
	turn_order_list.add_theme_constant_override("separation", 14)
	main_box.add_child(turn_order_list)


func create_combat_thought_panel() -> void:
	combat_thought_panel = PanelContainer.new()
	combat_thought_panel.name = "CombatThoughtPanel"
	battle_ui.add_child(combat_thought_panel)

	combat_thought_panel.anchor_left = 1.0
	combat_thought_panel.anchor_right = 1.0
	combat_thought_panel.anchor_top = 0.0
	combat_thought_panel.anchor_bottom = 0.0

	combat_thought_panel.offset_left = -250
	combat_thought_panel.offset_right = -35
	combat_thought_panel.offset_top = 85
	combat_thought_panel.offset_bottom = 165

	var thought_box := VBoxContainer.new()
	thought_box.add_theme_constant_override("separation", 3)
	combat_thought_panel.add_child(thought_box)

	var title := Label.new()
	title.text = "COMBAT THOUGHTS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thought_box.add_child(title)

	combat_thought_text = Label.new()
	combat_thought_text.text = ""
	combat_thought_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	combat_thought_text.custom_minimum_size = Vector2(190, 35)
	thought_box.add_child(combat_thought_text)


func show_combat_thought(text: String) -> void:
	if combat_thought_panel == null or combat_thought_text == null:
		return

	combat_thought_panel.visible = true
	combat_thought_text.text = text


# ============================================================
# ACTION MENUS
# ============================================================

func show_main_action_menu() -> void:
	current_action_menu = "main"
	clear_action_buttons()

	attack_button = create_action_button("Attack")
	items_button = create_action_button("Items")
	run_button = create_action_button("Run")

	run_button.disabled = true

	attack_button.pressed.connect(_on_attack_pressed)
	items_button.pressed.connect(_on_items_pressed)


func show_attack_action_menu() -> void:
	current_action_menu = "attack"
	clear_action_buttons()

	shoot_button = create_action_button("Shoot")
	back_button = create_action_button("Back")

	shoot_button.pressed.connect(_on_shoot_pressed)
	back_button.pressed.connect(_on_back_pressed)


func create_action_button(button_text: String) -> Button:
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(92, 34)
	action_box.add_child(button)
	return button


func clear_action_buttons() -> void:
	if action_box == null:
		return

	for child in action_box.get_children():
		action_box.remove_child(child)
		child.queue_free()


func set_action_buttons_enabled(enabled: bool) -> void:
	if action_box == null:
		return

	for child in action_box.get_children():
		if child is Button:
			child.disabled = not enabled

	if run_button != null:
		run_button.disabled = true


# ============================================================
# PLAYER ACTIONS
# ============================================================

func _on_attack_pressed() -> void:
	if not battle_active:
		return

	if not player_turn:
		return

	show_combat_thought("I can shoot from here. I should keep my distance.")
	show_attack_action_menu()


func _on_items_pressed() -> void:
	if not battle_active:
		return

	if not player_turn:
		return

	show_combat_thought("I do not have any useful items right now.")


func _on_back_pressed() -> void:
	if not battle_active:
		return

	if not player_turn:
		return

	combat_thought_panel.visible = false
	show_main_action_menu()


func _on_shoot_pressed() -> void:
	if not battle_active:
		return

	if not player_turn:
		return

	var target_id: String = get_first_living_enemy_id()

	if target_id == "":
		win_battle()
		return

	player_turn = false
	set_action_buttons_enabled(false)

	show_combat_thought("Steady... aim... fire.")

	await play_player_shoot_animation()

	damage_unit(target_id, PLAYER_SHOOT_DAMAGE)

	if check_battle_end():
		return

	rebuild_turn_queue()
	finish_current_turn()


func play_player_shoot_animation() -> void:
	if sheriff_sprite == null:
		await get_tree().create_timer(0.3).timeout
		return

	if sheriff_sprite.sprite_frames == null:
		await get_tree().create_timer(0.3).timeout
		return

	if not sheriff_sprite.sprite_frames.has_animation(PLAYER_SHOOT_ANIMATION):
		await get_tree().create_timer(0.3).timeout
		return

	sheriff_sprite.play(PLAYER_SHOOT_ANIMATION)

	if sheriff_sprite.sprite_frames.get_animation_loop(PLAYER_SHOOT_ANIMATION):
		await get_tree().create_timer(0.35).timeout
	else:
		await sheriff_sprite.animation_finished

	play_animation_if_available(sheriff_sprite, PLAYER_IDLE_ANIMATION)


# ============================================================
# DAMAGE / HP
# ============================================================

func damage_unit(unit_id: String, amount: int) -> void:
	if not battle_units.has(unit_id):
		return

	var data: Dictionary = battle_units[unit_id]

	var old_hp: int = int(data["hp"])
	var new_hp: int = max(old_hp - amount, 0)

	data["hp"] = new_hp
	battle_units[unit_id] = data

	update_floating_hud_value(unit_id)

	if new_hp <= 0:
		on_unit_defeated(unit_id)


func on_unit_defeated(unit_id: String) -> void:
	if not battle_units.has(unit_id):
		return

	var data: Dictionary = battle_units[unit_id]
	var unit_name: String = String(data["display_name"])

	show_combat_thought(unit_name + " is defeated.")

	if floating_huds.has(unit_id):
		var hud_data: Dictionary = floating_huds[unit_id]
		var root: Control = hud_data["root"]
		if is_instance_valid(root):
			root.visible = false


# ============================================================
# FLOATING HEALTH HUDS
# ============================================================

func create_all_floating_huds() -> void:
	for unit_id in battle_units.keys():
		create_floating_hud(unit_id)

	update_floating_hud_positions()


func clear_floating_huds() -> void:
	for unit_id in floating_huds.keys():
		var hud_data: Dictionary = floating_huds[unit_id]

		if hud_data.has("root"):
			var root: Control = hud_data["root"]

			if is_instance_valid(root):
				root.queue_free()

	floating_huds.clear()


func create_floating_hud(unit_id: String) -> void:
	if not battle_units.has(unit_id):
		return

	var data: Dictionary = battle_units[unit_id]

	var root := Control.new()
	root.name = String(data["display_name"]) + "FloatingHUD"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.z_index = 100
	root.custom_minimum_size = FLOATING_HUD_SIZE
	root.size = FLOATING_HUD_SIZE
	battle_ui.add_child(root)

	var name_label := Label.new()
	name_label.name = "NameLabel"
	name_label.text = String(data["display_name"])
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.custom_minimum_size = Vector2(FLOATING_HUD_SIZE.x, 13)
	name_label.size = Vector2(FLOATING_HUD_SIZE.x, 13)
	name_label.position = Vector2(0, 0)
	root.add_child(name_label)

	var hp_bar := ProgressBar.new()
	hp_bar.name = "HPBar"
	hp_bar.min_value = 0
	hp_bar.max_value = int(data["max_hp"])
	hp_bar.value = int(data["hp"])
	hp_bar.show_percentage = false
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bar.custom_minimum_size = FLOATING_HP_BAR_SIZE
	hp_bar.size = FLOATING_HP_BAR_SIZE
	hp_bar.position = Vector2(
		(FLOATING_HUD_SIZE.x - FLOATING_HP_BAR_SIZE.x) / 2.0,
		15
	)
	root.add_child(hp_bar)

	floating_huds[unit_id] = {
		"root": root,
		"name_label": name_label,
		"hp_bar": hp_bar
	}


func update_floating_hud_positions() -> void:
	for unit_id in floating_huds.keys():
		if not battle_units.has(unit_id):
			continue

		var unit_data: Dictionary = battle_units[unit_id]
		var hud_data: Dictionary = floating_huds[unit_id]

		var unit_node: Node2D = unit_data["node"]
		var root: Control = hud_data["root"]

		if not is_instance_valid(unit_node):
			root.visible = false
			continue

		if int(unit_data["hp"]) <= 0:
			root.visible = false
			continue

		var screen_position: Vector2 = unit_node.get_global_transform_with_canvas().origin
		screen_position += FLOATING_HUD_OFFSET

		root.position = screen_position - Vector2(root.size.x / 2.0, root.size.y / 2.0)
		root.visible = true


func update_floating_hud_value(unit_id: String) -> void:
	if not battle_units.has(unit_id):
		return

	if not floating_huds.has(unit_id):
		return

	var unit_data: Dictionary = battle_units[unit_id]
	var hud_data: Dictionary = floating_huds[unit_id]

	var hp_bar: ProgressBar = hud_data["hp_bar"]
	hp_bar.value = int(unit_data["hp"])


# ============================================================
# ANIMATION HELPERS
# ============================================================

func play_animation_if_available(sprite: AnimatedSprite2D, animation_name: String) -> void:
	if sprite == null:
		return

	if sprite.sprite_frames == null:
		return

	if not sprite.sprite_frames.has_animation(animation_name):
		return

	sprite.play(animation_name)
