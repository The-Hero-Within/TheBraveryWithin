extends Node
class_name BattleTutorial

## Teaches the first fight: who is who, attacking, minigames, then Bravery and items on the
## Farmer's Boy's turn. The snake is the slowest, so every party member acts before it does.

enum Guide { NONE, ATTACK, ITEM }

const ENEMY := "This is the enemy."
const TEAM := "These are our teammates."
const PRESS_ATTACK := "Select the Attack button."
const PICK_ATTACK := "Select one of the attacks listed. This will let you attack the snake."
const PICK_SNAKE := "Select the snake."
const MINIGAME := "Complete each attack's minigame to deal damage. The better you do, the more damage and accuracy your move will have."
const CROSSHAIR := "After using this move, a cross-hair will appear, click on it before it disappears!"
const BRAVERY := "This is the character's Bravery."
const ZERO_BRAVERY := "When a character's Bravery reaches 0, they can't attack. They can still use items."
const PRESS_ITEMS := "Select the Items button."
const PICK_STUFFIE := "Select the Lamb Stuffie."
const PRESS_YES := "Select Yes to use it."
const PICK_BOY := "Now select the Farmer's Boy."
const BRAVERY_CHANGES := "Bravery is gained and lost in many different ways. Importantly, it slowly drains over time."
const BRAVERY_SETTINGS := "Read the Bravery description in the settings menu for more information."

@export var stuffie: BattleItemData

var _guide: Guide = Guide.NONE
var _introduced: bool = false
var _minigame_taught: bool = false
var _items_taught: bool = false

@onready var _battle: BattleController = get_parent()
@onready var _ui: BattleUI = _battle.get_node("BattleUI")
@onready var _boy: BattleActor = _battle.get_node("FarmersBoy")
@onready var _hint: BattleTutorialHint = $Hint
@onready var _banner: BattleFightBanner = $FightBanner


func _ready() -> void:
	# Missy hasn't joined the story yet.
	_battle.get_node("Missy").queue_free()
	# The Sheriff leads: all of his moves can be used on the snake.
	# Without a turn count it lasts the whole fight and doesn't show as a buff.
	(_battle.get_node("Sheriff") as BattleActor).speed_bonus = 1
	# Combos come later: one attack per turn keeps the lesson simple.
	_battle.combos_enabled = false
	# The inventory pauses the game, and its steps still need pointing at.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_banner.process_mode = Node.PROCESS_MODE_PAUSABLE
	# Hints sit where battle messages do.
	_hint.visibility_changed.connect(func() -> void: _ui.set_message_box_enabled(not _hint.visible))
	_battle.turn_started.connect(_on_turn_started)
	_battle.minigame_starting.connect(_on_minigame_starting)
	_battle.move_finished.connect(_on_move_finished)


func _process(_delta: float) -> void:
	if _hint.is_reading():
		return
	match _guide:
		Guide.ATTACK:
			_guide_attack()
		Guide.ITEM:
			_guide_item()


func _on_turn_started(actor: BattleActor, _is_player: bool) -> void:
	if not _introduced:
		_introduced = true
		_battle.wait_point.hold()
		await _banner.play()
		await _hint.read(ENEMY, _battle.enemy_actors)
		await _hint.read(TEAM, _battle.player_actors)
		_guide = Guide.ATTACK
		_battle.wait_point.release()
	elif actor == _boy and not _items_taught:
		_battle.wait_point.hold()
		_battle.party_inventory.add_item(stuffie)
		_boy.current_bp = 0
		_boy.refresh_health_bar()
		_boy.refresh_rest_pose()
		_ui.refresh_actor_status(_boy)
		await _hint.read(BRAVERY, [_ui._bp_bar])
		await _hint.read(ZERO_BRAVERY, [_ui._bp_bar])
		_guide = Guide.ITEM
		_battle.wait_point.release()


func _on_minigame_starting(_attacker: BattleActor, move: BattleMoveData) -> void:
	if _minigame_taught:
		return
	_minigame_taught = true
	_guide = Guide.NONE
	_battle.wait_point.hold()
	await _hint.read(MINIGAME)
	if move.uses_multi_shot_rings():
		# Several crosshairs come at once, so explain them before they start.
		await _hint.read(CROSSHAIR)
	else:
		var crosshair: BattleShotRingMinigame = _battle._attack_minigame.shot_ring
		crosshair.freeze_at_perfect = true
		crosshair.frozen.connect(_hint.point.bind(CROSSHAIR, []), CONNECT_ONE_SHOT)
		crosshair.completed.connect(func(_result: Dictionary) -> void: _hint.clear(), CONNECT_ONE_SHOT)
	_battle.wait_point.release()


## The snake has to last until the boy's turn has been taught.
func _on_move_finished(_attacker: BattleActor, target: BattleActor, _move: BattleMoveData, _result: Dictionary) -> void:
	if not _items_taught and target.is_defeated():
		target.current_hp = 1
		target.refresh_health_bar()


func _guide_attack() -> void:
	match _battle.menu_mode:
		"busy":
			_hint.clear()
		"moves":
			_hint.point(PICK_ATTACK, [_ui._move_list.get_child(0)])
		"targeting":
			_hint.point(PICK_SNAKE, _battle.enemy_actors)
		_:
			_hint.point(PRESS_ATTACK, [_ui._attack_button])


func _guide_item() -> void:
	if _battle.party_inventory.is_empty():
		_finish_items()
	elif _battle.menu_mode == "targeting":
		_hint.point(PICK_BOY, [_boy])
	elif _battle.menu_mode != "items":
		_hint.point(PRESS_ITEMS, [_ui._item_button])
	elif _ui._item_list.asked_item() == stuffie:
		_hint.point(PRESS_YES, [_ui._item_list.yes_button()])
	else:
		_hint.point(PICK_STUFFIE, [_ui._item_list.line_for(0)])


func _finish_items() -> void:
	_guide = Guide.NONE
	_items_taught = true
	_ui.show_status_word(_boy, "+%d Bravery" % _boy.current_bp)
	await _hint.read(BRAVERY_CHANGES, [_ui._bp_bar])
	await _hint.read(BRAVERY_SETTINGS)
