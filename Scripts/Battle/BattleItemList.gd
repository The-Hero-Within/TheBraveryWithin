extends Control
class_name BattleItemList

## The inventory screen: the character's portrait, Health, Bravery and stats on the left,
## a 3x3 grid of items on the right. The game is paused while it is open.
## Clicking an item asks "Use the <item>?". Yes sends the item on to target selection.

signal item_clicked(item: BattleItemData)
signal close_pressed

const EMPTY_TEXT := "No Items Available"
const PANEL := Rect2(66, 52, 348, 204)
const GRID_POSITION := Vector2(196, 24)
const GRID_COLUMNS: int = 3
const SLOT_COUNT: int = 9
const SLOT_SIZE := Vector2(30, 30)
const SLOT_GAP := 3.0
const DETAIL_POSITION := Vector2(196, 126)
const DETAIL_WIDTH := 140.0
const STATS_POSITION := Vector2(14, 24)
const STAT_ROW := 11.0
const BAR_X := 50.0
const VALUE_X := 84.0

var _listed_items: Array[BattleItemData] = []
var _asked_item: BattleItemData
var _panel: NinePatchRect
var _stats: Control
var _lines: Control
var _detail: Control


func setup() -> void:
	name = "ItemList"
	process_mode = Node.PROCESS_MODE_ALWAYS
	scale = DustyUi.PIXEL_SCALE
	size = DustyUi.ART_SIZE
	z_index = 80
	var dim := ColorRect.new()
	dim.color = DustyUi.DIM
	dim.size = size
	add_child(dim)
	_panel = DustyUi.panel(PANEL)
	add_child(_panel)
	var title: Label = DustyUi.label("INVENTORY", DustyUi.GOLD)
	title.position = Vector2(14, 9)
	_panel.add_child(title)
	var close: Button = DustyUi.plaque("x", Vector2(13, 11))
	close.name = "CloseButton"
	close.position = Vector2(PANEL.size.x - 10.0 - close.size.x, 7)
	close.pressed.connect(func() -> void: close_pressed.emit())
	_panel.add_child(close)
	_stats = _add_area("Stats", _panel.position + STATS_POSITION)
	_lines = _add_area("ItemLines", _panel.position + GRID_POSITION)
	_detail = _add_area("Detail", _panel.position + DETAIL_POSITION)
	visible = false


## Opens the inventory for `actor` and pauses the game. `notice` is shown in place of an item's description.
func show_items(items: Array[BattleItemData], actor: BattleActor = null, notice: String = "") -> void:
	_listed_items.clear()
	for item in items:
		if item != null:
			_listed_items.append(item)
	_asked_item = null
	_fill_stats(actor)
	_fill_grid()
	_show_detail("", notice)
	visible = true
	get_tree().paused = true


## Asks whether to use `item`, with Yes and No.
func show_use(item: BattleItemData) -> void:
	_asked_item = item
	_clear(_detail)
	var question: Label = _add_detail_text("Use the %s?" % item.display_name, DustyUi.GOLD, 0.0)
	var yes: Button = DustyUi.plaque("Yes", Vector2(44, DustyUi.PLAQUE_HEIGHT))
	yes.name = "YesButton"
	yes.position = Vector2(0, question.size.y + 5.0)
	yes.pressed.connect(_on_yes_pressed)
	_detail.add_child(yes)
	var no: Button = DustyUi.plaque("No", Vector2(44, DustyUi.PLAQUE_HEIGHT))
	no.name = "NoButton"
	no.position = yes.position + Vector2(50, 0)
	no.pressed.connect(_on_no_pressed)
	_detail.add_child(no)


## The slot holding the item at `index`, for a tutorial to point at.
func line_for(index: int) -> Control:
	return _lines.get_node_or_null("ItemLine%d" % (index + 1)) as Control


## The Yes button while "Use the <item>?" is showing.
func yes_button() -> Control:
	return _detail.get_node_or_null("YesButton") as Control


func asked_item() -> BattleItemData:
	return _asked_item


func hide_items() -> void:
	if not visible:
		return
	_clear(_lines)
	_clear(_detail)
	_listed_items.clear()
	_asked_item = null
	visible = false
	get_tree().paused = false


func listed_texts() -> PackedStringArray:
	var texts: PackedStringArray = []
	if not visible:
		return texts
	for item in _listed_items:
		texts.append(item.display_name)
	if _listed_items.is_empty():
		texts.append(EMPTY_TEXT)
	return texts


func listed_items() -> Array[BattleItemData]:
	return _listed_items.duplicate()


## Uses the item at `index` straight away, skipping the question.
func click_listed(index: int) -> void:
	if index < 0 or index >= _listed_items.size():
		return
	item_clicked.emit(_listed_items[index])


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _asked_item != null:
		_on_no_pressed()
	else:
		close_pressed.emit()


func _on_yes_pressed() -> void:
	var item: BattleItemData = _asked_item
	item_clicked.emit(item)


func _on_no_pressed() -> void:
	_asked_item = null
	_show_detail("", "")


func _fill_stats(actor: BattleActor) -> void:
	_clear(_stats)
	if actor == null or actor.unit_data == null:
		return
	var data: BattleUnitData = actor.unit_data
	var holder := TextureRect.new()
	holder.texture = DustyUi.tex("medallion")
	holder.position = Vector2(-2, 0)
	_stats.add_child(holder)
	var clip := TextureRect.new()
	clip.texture = DustyUi.tex("disc_16")
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.position = Vector2(2, 4)
	_stats.add_child(clip)
	var portrait := TextureRect.new()
	clip.add_child(portrait)
	var sprite: AnimatedSprite2D = actor.get_sprite()
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(actor.get_idle_animation_name()):
		DustyUi.fit_portrait(portrait, sprite.sprite_frames.get_frame_texture(actor.get_idle_animation_name(), 0), 32.0)
	_add_stat_text(actor.get_display_name().to_upper(), DustyUi.GOLD, Vector2(46, 16))
	var y: float = 48.0
	_add_bar("Health", "bar_hp", actor.current_hp, data.max_hp, y)
	y += STAT_ROW + 1.0
	if BattleUnitTypes.shows_bravery_points(actor):
		_add_bar("Bravery", "bar_bp", actor.current_bp, data.max_bp, y)
		y += STAT_ROW + 1.0
	y += 5.0
	var bravery: String = str(data.max_bp) if BattleUnitTypes.shows_bravery_points(actor) else "---"
	var rows: Array = [
		["Type", _or_dashes(BattleUnitTypes.type_display(actor).trim_prefix("Type: "))],
		["Max Health", str(data.max_hp)],
		["Max Bravery", bravery],
		["Speed", str(data.speed)],
		["Defense", str(data.defense)],
		["Fear", _or_dashes(data.fear)],
	]
	for row in rows:
		_add_stat_text(row[0], BraveryUITypography.FILL, Vector2(0, y))
		_add_stat_text(row[1], DustyUi.GOLD, Vector2(VALUE_X - 14.0, y))
		y += STAT_ROW


func _add_bar(title: String, fill: String, amount: int, most: int, y: float) -> void:
	_add_stat_text(title, BraveryUITypography.FILL, Vector2(0, y))
	var track := TextureRect.new()
	track.texture = DustyUi.tex("bar_track")
	track.position = Vector2(BAR_X, y + 1.0)
	_stats.add_child(track)
	var bar := TextureRect.new()
	bar.texture = DustyUi.tex(fill)
	bar.clip_contents = true
	bar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bar.stretch_mode = TextureRect.STRETCH_KEEP
	bar.size = Vector2(roundf(track.texture.get_width() * clampf(float(amount) / maxf(most, 1), 0.0, 1.0)), track.texture.get_height())
	track.add_child(bar)
	_add_stat_text("%d/%d" % [amount, most], DustyUi.GOLD, Vector2(BAR_X + track.texture.get_width() + 5.0, y))


func _add_stat_text(words: String, color: Color, at: Vector2) -> void:
	var label: Label = DustyUi.label(words, color)
	label.position = at
	_stats.add_child(label)


func _fill_grid() -> void:
	_clear(_lines)
	for i in range(SLOT_COUNT):
		var spot := Vector2(i % GRID_COLUMNS, i / GRID_COLUMNS) * (SLOT_SIZE + Vector2(SLOT_GAP, SLOT_GAP))
		if i < _listed_items.size():
			_lines.add_child(_make_item_slot(i, spot))
		else:
			var empty := TextureRect.new()
			empty.texture = DustyUi.tex("slot")
			empty.position = spot
			_lines.add_child(empty)
	if _listed_items.is_empty():
		var label: Label = DustyUi.label(EMPTY_TEXT)
		label.name = "ItemEmptyLine"
		label.position = Vector2(0, GRID_COLUMNS * (SLOT_SIZE.y + SLOT_GAP) + 3.0)
		_lines.add_child(label)


func _make_item_slot(index: int, spot: Vector2) -> Button:
	var item: BattleItemData = _listed_items[index]
	var slot := Button.new()
	slot.name = "ItemLine%d" % (index + 1)
	slot.position = spot
	slot.size = SLOT_SIZE
	slot.focus_mode = Control.FOCUS_NONE
	slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	slot.add_theme_stylebox_override("normal", DustyUi.box("slot", 4))
	slot.add_theme_stylebox_override("hover", DustyUi.box("slot_selected", 4))
	slot.add_theme_stylebox_override("pressed", DustyUi.box("slot_selected", 4))
	slot.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if item.icon != null:
		var icon := TextureRect.new()
		icon.texture = item.icon
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(3, 3)
		icon.size = SLOT_SIZE - Vector2(6, 6)
		slot.add_child(icon)
	else:
		var initials: Label = DustyUi.label(item.display_name.left(2).to_upper(), DustyUi.GOLD)
		initials.set_anchors_preset(Control.PRESET_FULL_RECT)
		initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.add_child(initials)
	slot.mouse_entered.connect(_on_slot_hovered.bind(item))
	slot.pressed.connect(show_use.bind(item))
	return slot


func _on_slot_hovered(item: BattleItemData) -> void:
	if _asked_item == null:
		_show_detail(item.display_name, item.description)


func _show_detail(title: String, words: String) -> void:
	_clear(_detail)
	var y: float = 0.0
	if not title.is_empty():
		y = _add_detail_text(title, DustyUi.GOLD, y).size.y + 2.0
	if not words.is_empty():
		_add_detail_text(words, BraveryUITypography.FILL, y)


func _add_detail_text(words: String, color: Color, y: float) -> Label:
	var label: Label = DustyUi.label(words, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.position = Vector2(0, y)
	label.size = Vector2(DETAIL_WIDTH, 0)
	_detail.add_child(label)
	label.size.y = label.get_minimum_size().y
	return label


func _add_area(area_name: String, at: Vector2) -> Control:
	var area := Control.new()
	area.name = area_name
	area.position = at
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(area)
	return area


static func _or_dashes(words: String) -> String:
	return words if not words.is_empty() else "---"


static func _clear(area: Control) -> void:
	for child in area.get_children():
		area.remove_child(child)
		child.queue_free()
