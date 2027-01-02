extends Node
class_name BattleWaitPoint

## A hold on the battle that something outside it (a tutorial, a cutscene) can set and release.
## BattleController stops here only between steps: before a turn's menu or enemy action, before an
## attack's minigame, after a dodge, and after a move's effects. A hold set during a dodge window or a minigame takes effect
## at the next of those points, so no timer is ever stalled.

signal released

var _held: bool = false
var _waiting: bool = false


## Safe to call before the battle starts; the first turn then waits.
func hold() -> void:
	_held = true


func release() -> void:
	if not _held:
		return
	_held = false
	released.emit()


func is_held() -> bool:
	return _held


## True only once the battle has reached a point and stopped there.
func is_waiting() -> bool:
	return _waiting


func pass_through() -> void:
	while _held:
		_waiting = true
		await released
	_waiting = false
