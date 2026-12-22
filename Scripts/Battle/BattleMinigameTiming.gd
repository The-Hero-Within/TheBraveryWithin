class_name BattleMinigameTiming
extends RefCounted

## Shared attack/dodge minigame timing.
## Battle animations slow first, then the prompt starts. The player has
## COMPLETE_SECONDS to finish. Attacks also wait DECLARE_PAUSE_SECONDS
## after they are declared and before they start.

const ANIMATION_SPEED := 0.2
const COMPLETE_SECONDS := 2.8
const DECLARE_PAUSE_SECONDS := 0.15


static func wait_declare_pause(tree: SceneTree) -> void:
	if tree == null:
		return
	var started_msec: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started_msec) < DECLARE_PAUSE_SECONDS * 1000.0:
		await tree.process_frame
