extends Node
class_name FreeRoamHud

## The battle's corner HUD for walking around: the leader's portrait, Health and Bravery.
## The Items button shows while the cursor is on the corner, and clicking a teammate opens
## that teammate's inventory. `Party` holds a hidden battle actor for each teammate, named
## after the map character it belongs to. The first one is the leader.

## The corner's radius on screen.
const CORNER_RADIUS := 216.0
## What counts as clicking a map character, measured from its feet.
const CHARACTER_RECT := Rect2(-16, -58, 32, 62)

var inventory := BattlePartyInventory.new()

var _items_offered: bool = false

@onready var _ui: BattleUI = $BattleUI
@onready var _party: Node = $Party


func _ready() -> void:
	_ui.item_pressed.connect(_open_inventory)
	_ui.menu_closed.connect(_show_leader)
	set_shown(false)


func set_shown(shown: bool) -> void:
	_ui.set_battle_hud_visible(shown)
	set_process(shown)
	set_process_unhandled_input(shown)
	if shown:
		_ui.hide_turn_order()
		_ui.set_flee_enabled(false)
		_show_leader()


func leader() -> BattleActor:
	return _party.get_child(0) as BattleActor


func is_items_offered() -> bool:
	return _items_offered


func _process(_delta: float) -> void:
	var viewport: Viewport = get_viewport()
	var from_corner: Vector2 = viewport.get_mouse_position() - Vector2(0, viewport.get_visible_rect().size.y)
	var offered: bool = from_corner.length() <= CORNER_RADIUS
	if offered != _items_offered:
		_items_offered = offered
		_ui.show_roam_hud(offered)


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	for actor: BattleActor in _party.get_children():
		var character: Node2D = get_parent().get_node(String(actor.name))
		if CHARACTER_RECT.has_point(character.get_local_mouse_position()):
			get_viewport().set_input_as_handled()
			_open_inventory(actor)
			return


func _open_inventory(actor: BattleActor = leader()) -> void:
	_ui.set_active_actor(actor)
	_ui.show_item_list(inventory)


func _show_leader() -> void:
	_items_offered = false
	_ui.set_active_actor(leader())
	_ui.show_roam_hud(false)
