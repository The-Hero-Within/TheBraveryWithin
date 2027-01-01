extends Resource
class_name CutsceneHandoff

## Where the game goes when a cutscene ends, played or skipped.

enum Kind { NONE, SCENE, BATTLE }

const BATTLE_SCENE := "res://Scenes/game.tscn"

@export var kind: Kind = Kind.NONE
@export_file("*.tscn") var scene_path: String = ""
## The battle's enemies. Empty uses the encounter already set in the battle scene.
@export var encounter: BattleEncounterData


func changes_scene(root: Node) -> bool:
	return kind == Kind.SCENE or (kind == Kind.BATTLE and not root is BattleController)


## Returns true when the current scene is really being replaced.
func run(root: Node) -> bool:
	match kind:
		Kind.SCENE:
			return _change_scene(root)
		Kind.BATTLE:
			return _start_battle(root)
	return false


func _change_scene(root: Node) -> bool:
	if not ResourceLoader.exists(scene_path):
		push_error("Cutscene: no scene at '%s'" % scene_path)
		return false
	return root.get_tree().change_scene_to_file(scene_path) == OK


func _start_battle(root: Node) -> bool:
	if root is BattleController:
		(root as BattleController).start_battle(-1, encounter)
		return false
	var battle: BattleController = (load(BATTLE_SCENE) as PackedScene).instantiate() as BattleController
	if encounter != null:
		battle.encounter_data = encounter
	return root.get_tree().change_scene_to_node(battle) == OK
