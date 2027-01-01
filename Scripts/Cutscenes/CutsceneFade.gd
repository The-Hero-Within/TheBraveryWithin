extends CanvasLayer
class_name CutsceneFade

## The black cover used by fade steps.

const RELEASE_SECONDS := 0.45

var _cover: ColorRect


func _init() -> void:
	layer = 250
	_cover = ColorRect.new()
	_cover.color = Color.BLACK
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)
	set_darkness(0.0)


func darkness() -> float:
	return _cover.color.a


func set_darkness(amount: float) -> void:
	_cover.color.a = amount
	_cover.visible = amount > 0.0


## Moves the cover out of a scene that is about to close, so what comes next starts from black.
func keep_for_next_scene() -> void:
	reparent(get_tree().root)
	get_tree().scene_changed.connect(clear, CONNECT_ONE_SHOT)


## Fades away whatever darkness is left and removes the cover, so a cutscene can't leave it behind.
func clear() -> void:
	if darkness() <= 0.0:
		queue_free()
		return
	var tween: Tween = create_tween()
	tween.tween_method(set_darkness, darkness(), 0.0, RELEASE_SECONDS)
	tween.tween_callback(queue_free)
