extends Node
class_name BattleShopSkipHotkey

## Temporary playtest hotkey. Shift+4 jumps to the next shop wave.
## Remove this node and script when the shop no longer needs a skip.


func _ready() -> void:
	set_process_unhandled_input(true)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode != KEY_4 and key_event.physical_keycode != KEY_4:
		return
	if not key_event.shift_pressed:
		return
	skip_to_next_shop()
	get_viewport().set_input_as_handled()


func skip_to_next_shop() -> void:
	var battle: BattleController = get_parent() as BattleController
	if battle == null or battle.wave_manager == null:
		return
	var shop: BattleShopEncounter = battle.get_node_or_null("BattleShopEncounter") as BattleShopEncounter
	if shop != null and shop.is_open():
		return
	var transition: BattleWaveTransition = battle.get_node_or_null("BattleWaveTransition") as BattleWaveTransition
	if transition != null and transition.is_playing():
		return
	if not battle.battle_active:
		return
	var current_wave: int = battle.wave_manager.current_wave_number
	var shop_wave: int = _next_shop_wave(current_wave)
	battle.wave_manager.current_wave_number = shop_wave
	for enemy in battle.enemy_actors:
		if enemy == null:
			continue
		enemy.current_hp = 0
		enemy.visible = false
	battle.handle_wave_won()


func _next_shop_wave(current_wave: int) -> int:
	if current_wave <= 0:
		return 5
	if current_wave % 5 == 0:
		return current_wave
	return current_wave + (5 - (current_wave % 5))
