class_name BattleShopRest
extends RefCounted

## Every shop visit restores 10 HP and 10 Bravery, capped at max.

const HEAL_AMOUNT := 10
const BRAVERY_AMOUNT := 10


static func apply(players: Array[BattleActor], battle_ui: BattleUI = null) -> void:
	for actor in players:
		if actor == null or actor.unit_data == null or actor.is_defeated():
			continue
		actor.current_hp = mini(actor.current_hp + HEAL_AMOUNT, actor.unit_data.max_hp)
		if BattleBravery.is_friendly(actor):
			BattleBravery.gain(actor, BRAVERY_AMOUNT, battle_ui)
		else:
			actor.refresh_health_bar()
