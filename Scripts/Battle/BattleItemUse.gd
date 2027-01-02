class_name BattleItemUse
extends RefCounted

## Applies battle items to a living friendly target.
## A refused use does not consume the item.

const HEALING_POTION := "healing_potion"
const BRAVE_JUICE := "brave_juice"
const SUGAR_CUBE := "sugar_cube"
const LAMB_STUFFIE := "lamb_stuffie"
const HEAL_AMOUNT := 25
const BRAVERY_AMOUNT := 40
const STUFFIE_BRAVERY_AMOUNT := 15
const SUGAR_BUFF_NAME := "Sugar Rush"
const SUGAR_SPEED_BONUS := 7
const SUGAR_TURNS := 3


static func can_use(item: BattleItemData, target: BattleActor) -> bool:
	return refuse_reason(item, target).is_empty()


static func refuse_reason(item: BattleItemData, target: BattleActor) -> String:
	if item == null or target == null or target.unit_data == null or target.is_defeated():
		return "That item cannot be used."
	if not target.is_in_group("battle_players"):
		return "Items can only target a living friendly unit."
	match item.id:
		HEALING_POTION:
			if target.current_hp >= target.unit_data.max_hp:
				return "Already at max health."
		BRAVE_JUICE, LAMB_STUFFIE:
			if target.current_bp >= target.unit_data.max_bp:
				return "Already at max Bravery."
		SUGAR_CUBE:
			return ""
		BattleRevivalStone.ITEM_ID:
			return "Revival Stone revives the most recently fallen ally."
		_:
			return "That item cannot be used."
	return ""


static func apply(item: BattleItemData, target: BattleActor) -> Dictionary:
	var reason: String = refuse_reason(item, target)
	if not reason.is_empty():
		return {"used": false, "speed_changed": false, "reason": reason}
	match item.id:
		HEALING_POTION:
			target.current_hp = min(target.current_hp + HEAL_AMOUNT, target.unit_data.max_hp)
			target.refresh_health_bar()
		BRAVE_JUICE:
			BattleBravery.gain(target, BRAVERY_AMOUNT)
		LAMB_STUFFIE:
			BattleBravery.gain(target, STUFFIE_BRAVERY_AMOUNT)
		SUGAR_CUBE:
			target.apply_speed_bonus(SUGAR_SPEED_BONUS, SUGAR_TURNS)
			return {"used": true, "speed_changed": true, "reason": ""}
	return {"used": true, "speed_changed": false, "reason": ""}
