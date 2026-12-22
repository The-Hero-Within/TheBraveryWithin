extends Node
class_name BattleWaveTransition

## Between-wave walk and banner. Starts the next wave when the banner leaves.

var _battle: BattleController
var _walk: BattleWaveWalk
var _banner: BattleWaveBanner
var _playing: bool = false


func _ready() -> void:
	_battle = get_parent() as BattleController
	_walk = BattleWaveWalk.new()
	_walk.name = "BattleWaveWalk"
	add_child(_walk)
	_banner = BattleWaveBanner.new()
	_banner.name = "BattleWaveBanner"
	add_child(_banner)


func play(next_wave_number: int) -> void:
	if _playing or _battle == null:
		return
	_playing = true
	_walk.start_walk(_battle)
	await _banner.play(next_wave_number)
	_walk.stop_walk()
	_playing = false
	if _battle.wave_manager != null and _battle.wave_manager.waiting_for_wave_start:
		_battle.start_next_wave()


func is_playing() -> bool:
	return _playing


func walk() -> BattleWaveWalk:
	return _walk


func banner() -> BattleWaveBanner:
	return _banner
