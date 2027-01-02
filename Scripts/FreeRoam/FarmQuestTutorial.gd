extends Node
class_name FarmQuestTutorial

## The farm after its opening cutscene: the Farmer joins, the HUD and the quest book appear,
## and the player is shown how to read "Crazed Cows". After that only walking right does
## anything, and it leads into the cows' cutscene.

const JOINED := "The Farmer has joined your team."
const OPEN_BOOK := "Click the book to open your Quests and Information."
const PICK_QUEST := "Select the quest to read it."
const CLOSE_BOOK := "Close the book when you're done reading."
const WALK := "Walk right to face the cows."

@export var quest: JournalEntry

var _quest_read: bool = false

@onready var _farm: FreeRoamController = get_parent()
@onready var _hud: FreeRoamHud = _farm.get_node("Hud")
@onready var _journal: QuestJournal = _farm.get_node("Journal")
@onready var _hint: BattleTutorialHint = $Hint


func _ready() -> void:
	# The journal pauses the game, and its steps still need pointing at.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	_journal.set_shown(false)
	_journal.entry_read.connect(func(entry: JournalEntry) -> void: _quest_read = _quest_read or entry == quest)
	(_farm.get_node("Opening") as CutscenePlayer).finished.connect(_begin)
	(_farm.get_node("CowsTrigger") as Area2D).body_entered.connect(_on_cows_reached)


func _process(_delta: float) -> void:
	if _hint.is_reading():
		return
	if _journal.is_open():
		if _quest_read:
			_hint.point(CLOSE_BOOK, [_journal.close_button()])
		else:
			_hint.point(PICK_QUEST, [_journal.line_for(quest)])
	elif _quest_read:
		_let_go()
	else:
		_hint.point(OPEN_BOOK, [_journal.book_button()])


func _begin(_skipped: bool) -> void:
	# The cutscene hands the controls back as it ends, so take them after that.
	await get_tree().process_frame
	_farm.set_controls_locked(true)
	_hud.set_shown(true)
	_journal.set_shown(true)
	await _hint.read(JOINED)
	set_process(true)


func _let_go() -> void:
	set_process(false)
	await _hint.read(WALK)
	_farm.right_only = true
	_farm.set_controls_locked(false)


func _on_cows_reached(_body: Node2D) -> void:
	_hud.set_shown(false)
	_journal.set_shown(false)
	(_farm.get_node("Cows") as CutscenePlayer).play()
