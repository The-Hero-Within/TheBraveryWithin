extends Object
class_name GameAudioSettings

## Session audio settings for Music, Sound Effects, Ambiance, and Mute.
## Buses are created at runtime so sliders and mute have somewhere to apply.

const MASTER_BUS := "Master"
const MUSIC_BUS := "Music"
const SFX_BUS := "SoundEffects"
const AMBIANCE_BUS := "Ambiance"

static var music_volume: float = 1.0
static var sfx_volume: float = 1.0
static var ambiance_volume: float = 1.0
static var muted: bool = false


static func ensure_buses() -> void:
	_ensure_bus(MUSIC_BUS)
	_ensure_bus(SFX_BUS)
	_ensure_bus(AMBIANCE_BUS)


static func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	apply()


static func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	apply()


static func set_ambiance_volume(value: float) -> void:
	ambiance_volume = clampf(value, 0.0, 1.0)
	apply()


static func set_muted(value: bool) -> void:
	muted = value
	apply()


static func apply() -> void:
	ensure_buses()
	_set_bus_linear(MUSIC_BUS, music_volume)
	_set_bus_linear(SFX_BUS, sfx_volume)
	_set_bus_linear(AMBIANCE_BUS, ambiance_volume)
	var master_index: int = AudioServer.get_bus_index(MASTER_BUS)
	if master_index >= 0:
		AudioServer.set_bus_mute(master_index, muted)


static func bus_linear(bus_name: String) -> float:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(index))


static func is_master_muted() -> bool:
	var index: int = AudioServer.get_bus_index(MASTER_BUS)
	if index < 0:
		return false
	return AudioServer.is_bus_mute(index)


static func assign_music(player: AudioStreamPlayer) -> void:
	_assign_bus(player, MUSIC_BUS)


static func assign_sfx(player: AudioStreamPlayer) -> void:
	_assign_bus(player, SFX_BUS)


static func assign_ambiance(player: AudioStreamPlayer) -> void:
	_assign_bus(player, AMBIANCE_BUS)


static func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, MASTER_BUS)


static func _set_bus_linear(bus_name: String, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	if linear <= 0.0:
		AudioServer.set_bus_mute(index, true)
		AudioServer.set_bus_volume_db(index, linear_to_db(0.0001))
		return
	AudioServer.set_bus_mute(index, false)
	AudioServer.set_bus_volume_db(index, linear_to_db(linear))


static func _assign_bus(player: AudioStreamPlayer, bus_name: String) -> void:
	if player == null:
		return
	ensure_buses()
	apply()
	player.bus = bus_name
