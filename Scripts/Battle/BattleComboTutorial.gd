extends Node
class_name BattleComboTutorial

## Teaches the second fight: combos on the party's first turn, dodging on the first cow
## attack, and status effects when a cow's hit leaves the Sheriff Dazed. The cows go for
## the Sheriff until then, and his chosen Fan The Hammer shot cannot miss. The wording is
## a first draft.

const COMBO := "Succeed at an attack's minigame and the next attack in your list can follow it right away. That's a combo."
const COMBO_ENDS := "Fail a minigame and the combo ends."
const DODGE := "When an enemy attacks, a key can appear above your teammate: W, A, S or D."
const DODGE_PRESS := "Press that key quickly to dodge the attack."
const DODGE_NOW := "Press the key shown to dodge."
const DAZED := "That hit left the Sheriff Dazed. Dazed is a status effect: it makes attacks 15% less likely to hit."
const STATUS := "Status effects show as a red symbol under the unit."
const STATUS_HOVER := "Hover over a symbol to read what it does."

var _started: bool = false
var _combos_taught: bool = false
var _dodge_taught: bool = false
var _statuses_taught: bool = false

@onready var _battle: BattleController = get_parent()
@onready var _ui: BattleUI = _battle.get_node("BattleUI")
@onready var _hint: BattleTutorialHint = $Hint
@onready var _banner: BattleFightBanner = $FightBanner


func _ready() -> void:
	# Missy hasn't joined the story yet.
	_battle.get_node("Missy").queue_free()
	# Hints sit where battle messages do.
	_hint.visibility_changed.connect(func() -> void: _ui.set_message_box_enabled(not _hint.visible))
	_battle.turn_started.connect(_on_turn_started)
	_battle.move_finished.connect(_on_move_finished)


func _on_turn_started(_actor: BattleActor, is_player: bool) -> void:
	if not _started:
		# The battle adds this node after this script is ready, so it is found here.
		(_battle.get_node("BattleFanShotAttack") as BattleFanShotAttack).first_shot_always_hits = true
	var lines: PackedStringArray = []
	if is_player and not _combos_taught:
		_combos_taught = true
		lines = [COMBO, COMBO_ENDS]
	elif not is_player and not _dodge_taught:
		_dodge_taught = true
		lines = [DODGE, DODGE_PRESS]
		_battle.enemy_target_override = _sheriff()
		_teach_next_dodge()
	if _started and lines.is_empty():
		return
	_battle.wait_point.hold()
	if not _started:
		_started = true
		await _banner.play()
	for line in lines:
		await _hint.read(line)
	_battle.wait_point.release()


## The next attack on a teammate shows a key that waits to be pressed.
func _teach_next_dodge() -> void:
	# The battle adds this node after this script is ready, so it is found here.
	var dodge: BattleDefenseMinigame = _battle.get_node("BattleDefenseMinigame")
	dodge.teach_next = true
	# No arrow: it would cover the key above the teammate.
	dodge.waiting_for_key.connect(func(_target: BattleActor) -> void: _hint.point(DODGE_NOW, []), CONNECT_ONE_SHOT)
	dodge.finished.connect(func(_success: bool) -> void: _hint.clear(), CONNECT_ONE_SHOT)


func _on_move_finished(attacker: BattleActor, target: BattleActor, _move: BattleMoveData, result: Dictionary) -> void:
	if _statuses_taught or not _battle.enemy_actors.has(attacker):
		return
	# The first cow hit that lands on the Sheriff. Dodged attacks don't count.
	if not result["landed_hit"] or target != _sheriff() or target.is_defeated():
		return
	_statuses_taught = true
	_battle.enemy_target_override = null
	BattleStatusCatalog.effects_enabled = true
	BattleStatusApply.apply(target, BattleDazed.STATUS_ID)
	_ui.refresh_actor_status(target)
	_ui.show_status_word(target, "Dazed")
	_battle.wait_point.hold()
	await _hint.read(DAZED, [target])
	await _hint.read(STATUS, [target])
	await _hint.read(STATUS_HOVER, [target])
	_battle.wait_point.release()


func _sheriff() -> BattleActor:
	for actor in _battle.player_actors:
		if actor.unit_data != null and actor.unit_data.id == "sheriff":
			return actor
	return null
