class_name BattleFearApply
extends RefCounted

## Afraid and Terrified sources. Terror applies Afraid at combat start.
## Fear conditions are blank for now; apply_from_fear is the hook only.

const FEAR_SOURCE := "fear"


static func terror_source(terror: BattleActor) -> String:
	if terror == null:
		return ""
	return "terror:%d" % terror.get_instance_id()


static func apply_afraid(target: BattleActor, source: String, battle_ui: BattleUI = null) -> bool:
	if target == null or target.unit_data == null or target.is_defeated():
		return false
	if not BattleFeelsSafe.can_apply_afraid(target):
		return false
	var key: String = source.strip_edges()
	if key.is_empty():
		key = "afraid"
	if target.afraid_sources.has(key):
		_sync_status(target, battle_ui)
		return true
	target.afraid_sources.append(key)
	_sync_status(target, battle_ui)
	return true


static func cleanse_afraid(target: BattleActor, battle_ui: BattleUI = null) -> void:
	if target == null:
		return
	target.afraid_sources.clear()
	_sync_status(target, battle_ui)


static func remove_source(target: BattleActor, source: String, battle_ui: BattleUI = null) -> void:
	if target == null:
		return
	target.afraid_sources.erase(source)
	_sync_status(target, battle_ui)


static func apply_terror_to_party(players: Array[BattleActor], enemies: Array[BattleActor], battle_ui: BattleUI = null) -> void:
	for enemy in enemies:
		if enemy == null or enemy.is_defeated() or enemy.unit_data == null or not enemy.unit_data.is_terror:
			continue
		var source: String = terror_source(enemy)
		for player in players:
			apply_afraid(player, source, battle_ui)


static func clear_terror(players: Array[BattleActor], terror: BattleActor, battle_ui: BattleUI = null) -> void:
	var source: String = terror_source(terror)
	if source.is_empty():
		return
	for player in players:
		remove_source(player, source, battle_ui)


static func apply_from_fear(target: BattleActor, battle_ui: BattleUI = null) -> bool:
	## Fear stats are blank. Call this when a Fear condition exists.
	return apply_afraid(target, FEAR_SOURCE, battle_ui)


static func _sync_status(target: BattleActor, battle_ui: BattleUI) -> void:
	if target == null:
		return
	var count: int = target.afraid_sources.size()
	var had_afraid: bool = target.has_status(BattleStatusCatalog.AFRAID)
	var had_terrified: bool = target.has_status(BattleStatusCatalog.TERRIFIED)
	if count <= 0:
		target.clear_status(BattleStatusCatalog.AFRAID)
		target.clear_status(BattleStatusCatalog.TERRIFIED)
	elif BattleTerrified.should_replace_afraid(count):
		target.clear_status(BattleStatusCatalog.AFRAID)
		target.set_status_turns(BattleStatusCatalog.TERRIFIED, 99)
	else:
		target.clear_status(BattleStatusCatalog.TERRIFIED)
		target.set_status_turns(BattleStatusCatalog.AFRAID, 99)
	if battle_ui != null:
		if not had_terrified and target.has_status(BattleStatusCatalog.TERRIFIED):
			battle_ui.show_status_word(target, "Terrified")
		elif not had_afraid and target.has_status(BattleStatusCatalog.AFRAID):
			battle_ui.show_status_word(target, "Afraid")
		battle_ui.refresh_actor_status(target)
	target.refresh_status_display()
