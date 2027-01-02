class_name BattleCombatPopupQueue
extends RefCounted

## Spaces combat popups so damage and gold do not stack.

const STEP_SECONDS := 0.2


static func wait_step() -> void:
	await GamePause.wait(Engine.get_main_loop() as SceneTree, STEP_SECONDS)


static func show_gold_after_hit(battle_ui: BattleUI, target: BattleActor, amount: int) -> void:
	if battle_ui == null or target == null or amount <= 0:
		return
	await wait_step()
	battle_ui.show_gold(target, amount)
