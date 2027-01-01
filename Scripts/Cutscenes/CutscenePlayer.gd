extends Node
class_name CutscenePlayer

## Plays a CutsceneData in the scene it sits in, on a free roam map or in the battle scene.
## CutsceneManager turns a tap into `advance_cutscene` and a hold into `skip_cutscene`.
## The handoff runs once either way.

signal finished(skipped: bool)

@export var cutscene: CutsceneData
@export var autoplay: bool = false
## The scene root that actor and marker paths start from.
@export var stage_root: NodePath = ^".."

var _root: Node
var _stage: CutsceneStage
var _waiting_steps: Array[CutsceneStep] = []
var _running_steps: Array[CutsceneStep] = []
var _handoff: CutsceneHandoff


func _ready() -> void:
	set_process(false)
	if autoplay:
		play.call_deferred()


func _exit_tree() -> void:
	if is_playing():
		CutsceneManager.unregister_cutscene(self)


func is_playing() -> bool:
	return _stage != null


func play(data: CutsceneData = cutscene) -> void:
	if data == null or is_playing():
		push_warning("Cutscene: nothing to play, or already playing")
		return
	_root = get_node(stage_root)
	_stage = CutsceneStage.new(_root, self)
	_handoff = data.handoff
	_waiting_steps.clear()
	for step in data.steps:
		if step != null:
			_waiting_steps.append(step.duplicate() as CutsceneStep)
	_lock_controls(true)
	CutsceneManager.register_cutscene(self)
	set_process(true)
	_start_next_steps()


func advance_cutscene() -> void:
	if not is_playing():
		return
	for step in _running_steps:
		step.finish()
	_start_next_steps()


func skip_cutscene() -> void:
	if not is_playing():
		return
	for step in _running_steps:
		step.finish()
	for step in _waiting_steps:
		step.skip(_stage)
	_stage.stop_sounds()
	_end(true)


func _process(delta: float) -> void:
	_tick(delta)
	if _running_steps.is_empty():
		_start_next_steps()


func _tick(delta: float) -> void:
	_running_steps = _running_steps.filter(func(step: CutsceneStep) -> bool: return not step.tick(delta))


## Steps that take no time run back to back in the same frame.
func _start_next_steps() -> void:
	_running_steps.clear()
	while _running_steps.is_empty():
		if _waiting_steps.is_empty():
			_end(false)
			return
		var together: bool = true
		while together and not _waiting_steps.is_empty():
			var step: CutsceneStep = _waiting_steps.pop_front()
			step.begin(_stage)
			_running_steps.append(step)
			together = step.with_next
		_tick(0.0)


func _end(skipped: bool) -> void:
	var stage: CutsceneStage = _stage
	_stage = null
	_running_steps.clear()
	_waiting_steps.clear()
	set_process(false)
	CutsceneManager.unregister_cutscene(self)
	stage.restore_battle_facing()
	finished.emit(skipped)
	if _handoff != null:
		if _handoff.changes_scene(_root):
			stage.fade.keep_for_next_scene()
		if _handoff.run(_root):
			return
	stage.fade.clear()
	_lock_controls(false)


func _lock_controls(locked: bool) -> void:
	if _root is FreeRoamController:
		(_root as FreeRoamController).set_controls_locked(locked)
