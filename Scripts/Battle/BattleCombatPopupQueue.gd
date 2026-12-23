class_name BattleCombatPopupQueue
extends RefCounted

## Spaces combat popups so damage, status words, and gold do not stack.

const STEP_SECONDS := 0.2


static func status_word(status: String) -> String:
	if status.is_empty():
		return ""
	return status.substr(0, 1).to_upper() + status.substr(1)


static func applied_status_words(move: BattleMoveData, result: Dictionary) -> PackedStringArray:
	var words: PackedStringArray = []
	if move == null:
		return words
	if move.on_hit_apply_status == "" or result.get("status_resisted", false):
		return words
	var word: String = status_word(move.on_hit_apply_status)
	if word != "":
		words.append(word)
	return words


static func wait_step() -> void:
	var started_msec: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started_msec) < STEP_SECONDS * 1000.0:
		await Engine.get_main_loop().process_frame


static func show_status_words(battle_ui: BattleUI, target: BattleActor, words: PackedStringArray) -> void:
	if battle_ui == null or target == null:
		return
	for word in words:
		if word == "":
			continue
		await wait_step()
		battle_ui.show_status_word(target, word)


static func show_gold_after_hit(battle_ui: BattleUI, target: BattleActor, amount: int) -> void:
	if battle_ui == null or target == null or amount <= 0:
		return
	await wait_step()
	battle_ui.show_gold(target, amount)
