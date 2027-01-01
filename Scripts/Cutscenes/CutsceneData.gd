extends Resource
class_name CutsceneData

## A cutscene as data: its steps in order, and what happens after it.

@export var steps: Array[CutsceneStep] = []
## Empty means the game simply carries on where it is.
@export var handoff: CutsceneHandoff
