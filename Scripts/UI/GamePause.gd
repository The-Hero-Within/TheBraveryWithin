class_name GamePause
extends RefCounted

## Waits that stop while the game is paused, such as when Settings is open.
## SceneTree keeps emitting `process_frame` during a pause, and `create_timer`
## keeps counting unless its second argument is false.


static func wait(tree: SceneTree, seconds: float) -> void:
	if tree == null:
		return
	var remaining_msec: float = seconds * 1000.0
	var last_msec: int = Time.get_ticks_msec()
	while remaining_msec > 0.0:
		await tree.process_frame
		var now_msec: int = Time.get_ticks_msec()
		if not tree.paused:
			remaining_msec -= float(now_msec - last_msec)
		last_msec = now_msec
