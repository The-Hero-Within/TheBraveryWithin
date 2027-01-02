extends CanvasLayer
class_name QuestJournal

## The book in the bottom right corner and its "Quests and Information" page.
## Tab 1 lists active quests, tab 2 tutorial information, and tab 3 will be the catalog of
## teammates, items and enemies met across playthroughs. The game is paused while it is open.

signal entry_read(entry: JournalEntry)

const TITLE := "QUESTS AND INFORMATION"
const TABS: PackedStringArray = ["Quests", "Information", "Bestiary"]
const EMPTY: PackedStringArray = ["No active quests.", "Nothing learned yet.", "Nothing catalogued yet."]
const BOOK: Texture2D = preload("res://Assets/UI/Dusty/journal_book.png")
const BOOK_MARGIN := 5.0
const BOOK_PADDING := Vector2(5, 4)
const PANEL := Rect2(66, 40, 348, 204)
const TAB_SIZE := Vector2(104, DustyUi.PLAQUE_HEIGHT)
const LIST_POSITION := Vector2(14, 50)
const LIST_WIDTH := 124.0
const DETAIL_POSITION := Vector2(150, 52)
const DETAIL_WIDTH := 184.0

@export var quests: Array[JournalEntry] = []
@export var information: Array[JournalEntry] = []

var _book: Button
var _page: Control
var _panel: NinePatchRect
var _tabs: Array[Button] = []
var _list: Control
var _detail: Control
var _close: Button


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.scale = DustyUi.PIXEL_SCALE
	root.size = DustyUi.ART_SIZE
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# On a plaque, so it reads as a button and not as part of the scenery.
	_book = DustyUi.plaque("", BOOK.get_size() + BOOK_PADDING * 2.0)
	_book.name = "Book"
	_book.position = DustyUi.ART_SIZE - _book.size - Vector2(BOOK_MARGIN, BOOK_MARGIN)
	_book.pressed.connect(open)
	var picture := TextureRect.new()
	picture.texture = BOOK
	picture.position = BOOK_PADDING
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.add_child(picture)
	root.add_child(_book)
	_page = Control.new()
	_page.size = DustyUi.ART_SIZE
	_page.visible = false
	root.add_child(_page)
	var dim := ColorRect.new()
	dim.color = DustyUi.DIM
	dim.size = DustyUi.ART_SIZE
	_page.add_child(dim)
	_panel = DustyUi.panel(PANEL)
	_page.add_child(_panel)
	var title: Label = DustyUi.label(TITLE, DustyUi.GOLD)
	title.position = Vector2(14, 9)
	_panel.add_child(title)
	_close = DustyUi.plaque("x", Vector2(13, 11))
	_close.position = Vector2(PANEL.size.x - 10.0 - _close.size.x, 7)
	_close.pressed.connect(close)
	_panel.add_child(_close)
	for index in range(TABS.size()):
		var tab: Button = DustyUi.plaque(TABS[index], TAB_SIZE)
		tab.position = Vector2(14.0 + index * (TAB_SIZE.x + 4.0), 26)
		# The open tab can't be clicked again, and looks pressed in.
		tab.add_theme_stylebox_override("disabled", DustyUi.box("plaque_pressed", 8))
		tab.pressed.connect(show_tab.bind(index))
		_panel.add_child(tab)
		_tabs.append(tab)
	_list = _add_area(LIST_POSITION)
	_detail = _add_area(DETAIL_POSITION)


func set_shown(shown: bool) -> void:
	visible = shown


func is_open() -> bool:
	return _page.visible


func open() -> void:
	# Something else, like an inventory, has the game paused.
	if get_tree().paused:
		return
	_page.visible = true
	_book.visible = false
	get_tree().paused = true
	show_tab(0)


func close() -> void:
	if not is_open():
		return
	_page.visible = false
	_book.visible = true
	get_tree().paused = false


func show_tab(index: int) -> void:
	for tab_index in range(_tabs.size()):
		_tabs[tab_index].disabled = tab_index == index
	_clear(_list)
	_clear(_detail)
	var entries: Array[JournalEntry] = []
	if index == 0:
		entries = quests
	elif index == 1:
		entries = information
	if entries.is_empty():
		_add_text(_list, EMPTY[index], BraveryUITypography.FILL, LIST_WIDTH, 0.0)
	for entry_index in range(entries.size()):
		var entry: JournalEntry = entries[entry_index]
		var line: Button = DustyUi.plaque(entry.title, Vector2(LIST_WIDTH, DustyUi.PLAQUE_HEIGHT))
		line.position = Vector2(0, entry_index * (DustyUi.PLAQUE_HEIGHT + 3.0))
		line.set_meta("entry", entry)
		line.pressed.connect(_show_entry.bind(entry))
		_list.add_child(line)


## The book itself, its close button and an entry's line, for a tutorial to point at.
func book_button() -> Control:
	return _book


func close_button() -> Control:
	return _close


func line_for(entry: JournalEntry) -> Control:
	for line in _list.get_children():
		if line.get_meta("entry", null) == entry:
			return line
	return null


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _show_entry(entry: JournalEntry) -> void:
	_clear(_detail)
	var heading: Label = _add_text(_detail, entry.title, DustyUi.GOLD, DETAIL_WIDTH, 0.0)
	_add_text(_detail, entry.text, BraveryUITypography.FILL, DETAIL_WIDTH, heading.size.y + 6.0)
	entry_read.emit(entry)


func _add_area(at: Vector2) -> Control:
	var area := Control.new()
	area.position = at
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(area)
	return area


func _add_text(area: Control, text: String, color: Color, width: float, top: float) -> Label:
	var label: Label = DustyUi.label(text, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.position = Vector2(0, top)
	label.size = Vector2(width, 0)
	label.size.y = label.get_minimum_size().y
	area.add_child(label)
	return label


func _clear(area: Control) -> void:
	for child in area.get_children():
		area.remove_child(child)
		child.queue_free()
