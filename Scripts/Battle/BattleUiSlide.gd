extends Node
class_name BattleUiSlide

## Slides the battle HUD pieces for Q hide/restore.
## Bottom chrome leaves through the bottom edge; the turn-order piece leaves left.
## Settings stays put. Saved home positions come from the current HUD layout.

const SLIDE_SECONDS: float = 0.28
const LEFT_NODE_NAMES: Array[String] = ["TurnHolsterDecor", "TurnOrderStrip"]
const BOTTOM_NODE_NAMES: Array[String] = [
	"BottomBarDecor",
	"Portrait",
	"HpBar",
	"HpValueLabel",
	"BpBar",
	"BpValueLabel",
	"TypeLabel",
	"NameLabel",
	"DescriptionLabel",
	"MoveList",
	"ItemList",
	"ShopList",
	"ItemButton",
	"AttackButton",
	"FleeButton",
]

var _hud_root: Control
var _home_positions: Dictionary = {}
var _tween: Tween = null
var _away: bool = false


func setup(hud_root: Control) -> void:
	_hud_root = hud_root
	_capture_home_positions()


func is_away() -> bool:
	return _away


func is_sliding() -> bool:
	return _tween != null and _tween.is_valid()


func slide_out(on_finished: Callable = Callable()) -> void:
	_capture_home_if_needed()
	_away = true
	_tween_to(_hidden_positions(), on_finished)


func slide_in(on_finished: Callable = Callable()) -> void:
	_capture_home_if_needed()
	_away = false
	_tween_to(_home_positions, on_finished)


func snap_home() -> void:
	_kill_tween()
	_away = false
	_apply_positions(_home_positions)


func snap_away() -> void:
	_kill_tween()
	_capture_home_if_needed()
	_away = true
	_apply_positions(_hidden_positions())


func _capture_home_if_needed() -> void:
	if _home_positions.is_empty():
		_capture_home_positions()


func _capture_home_positions() -> void:
	_home_positions.clear()
	if _hud_root == null:
		return
	for node_name in _all_slide_names():
		var control: Control = _hud_root.get_node_or_null(node_name) as Control
		if control != null:
			_home_positions[node_name] = control.position


func _hidden_positions() -> Dictionary:
	var hidden: Dictionary = {}
	var left_delta: float = _left_slide_distance()
	var bottom_delta: float = _bottom_slide_distance()
	for node_name in LEFT_NODE_NAMES:
		if _home_positions.has(node_name):
			var home: Vector2 = _home_positions[node_name]
			hidden[node_name] = home + Vector2(-left_delta, 0.0)
	for node_name in BOTTOM_NODE_NAMES:
		if _home_positions.has(node_name):
			var home: Vector2 = _home_positions[node_name]
			hidden[node_name] = home + Vector2(0.0, bottom_delta)
	return hidden


func _left_slide_distance() -> float:
	var right_edge: float = 0.0
	for node_name in LEFT_NODE_NAMES:
		var control: Control = _control(node_name)
		if control == null or not _home_positions.has(node_name):
			continue
		var home: Vector2 = _home_positions[node_name]
		right_edge = maxf(right_edge, home.x + control.size.x * control.scale.x)
	return right_edge + 8.0


func _bottom_slide_distance() -> float:
	var top_edge: float = UILayoutConstants.DESIGN_SIZE.y
	for node_name in BOTTOM_NODE_NAMES:
		if not _home_positions.has(node_name):
			continue
		var home: Vector2 = _home_positions[node_name]
		top_edge = minf(top_edge, home.y)
	return UILayoutConstants.DESIGN_SIZE.y - top_edge + 8.0


func _tween_to(targets: Dictionary, on_finished: Callable) -> void:
	_kill_tween()
	if _hud_root == null or targets.is_empty():
		if on_finished.is_valid():
			on_finished.call()
		return
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.set_ease(Tween.EASE_IN_OUT)
	for node_name in targets.keys():
		var control: Control = _control(String(node_name))
		if control == null:
			continue
		_tween.tween_property(control, "position", targets[node_name], SLIDE_SECONDS)
	_tween.finished.connect(func() -> void:
		_tween = null
		if on_finished.is_valid():
			on_finished.call()
	, CONNECT_ONE_SHOT)


func _apply_positions(targets: Dictionary) -> void:
	for node_name in targets.keys():
		var control: Control = _control(String(node_name))
		if control != null:
			control.position = targets[node_name]


func _kill_tween() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null


func _control(node_name: String) -> Control:
	if _hud_root == null:
		return null
	return _hud_root.get_node_or_null(node_name) as Control


func _all_slide_names() -> Array[String]:
	var names: Array[String] = []
	names.append_array(LEFT_NODE_NAMES)
	names.append_array(BOTTOM_NODE_NAMES)
	return names
