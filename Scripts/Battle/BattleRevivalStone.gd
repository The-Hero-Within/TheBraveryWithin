class_name BattleRevivalStone
extends RefCounted

## Revives the party member who died most recently, with full HP and Bravery.

const ITEM_ID := "revival_stone"
const SHOP_PRICE := 240
const NO_FALLEN := "No one has died."


static func is_revival(item: BattleItemData) -> bool:
	return item != null and item.id == ITEM_ID


static func fallen_actor(last_fallen: BattleActor, players: Array[BattleActor]) -> BattleActor:
	if last_fallen != null and is_instance_valid(last_fallen) and last_fallen.is_defeated():
		return last_fallen
	for actor in players:
		if actor != null and actor.is_defeated():
			return actor
	return null


static func refuse_reason(last_fallen: BattleActor, players: Array[BattleActor]) -> String:
	if fallen_actor(last_fallen, players) == null:
		return NO_FALLEN
	return ""


static func apply(target: BattleActor) -> Dictionary:
	if target == null or target.unit_data == null or not target.is_defeated():
		return {"used": false, "speed_changed": false, "reason": NO_FALLEN, "revived": null}
	target.current_hp = target.unit_data.max_hp
	BattleBravery.fill(target)
	target.visible = true
	target.clear_death_hold()
	target.play_idle()
	target.refresh_health_bar()
	return {"used": true, "speed_changed": false, "reason": "", "revived": target}
