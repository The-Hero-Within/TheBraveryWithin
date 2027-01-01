extends CutsceneStep
class_name CutsceneFaceStep

## Turns an actor. Battle sprites only have side views, so up and down leave them as they are.

@export var actor: NodePath
@export var direction: CutsceneActor.Facing = CutsceneActor.Facing.RIGHT


func begin(stage: CutsceneStage) -> void:
	var found: CutsceneActor = stage.actor(actor)
	if found != null:
		found.face(direction)
		found.stand()
