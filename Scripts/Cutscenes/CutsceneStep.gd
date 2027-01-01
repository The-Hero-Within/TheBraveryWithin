extends Resource
class_name CutsceneStep

## One step of a cutscene. CutscenePlayer runs a copy, so a step may keep its progress in itself.

## Run at the same time as the next step instead of before it.
@export var with_next: bool = false


func begin(_stage: CutsceneStage) -> void:
	pass


## Returns true once the step is done.
func tick(_delta: float) -> bool:
	return true


## Jumps straight to the step's end state.
func finish() -> void:
	pass


## Applies the end state of a step that never got to play.
func skip(stage: CutsceneStage) -> void:
	begin(stage)
	finish()
