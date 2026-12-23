class_name BattleShopSchedule
extends RefCounted

## After waves 5, 10, 15, and so on, the next between-wave moment is a shop.


static func is_shop_after_wave(cleared_wave_number: int) -> bool:
	return cleared_wave_number > 0 and cleared_wave_number % 5 == 0
