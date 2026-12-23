extends Object
class_name GameClickSounds

## Keeps click and interact sounds exclusive.
## A new click stops every other click sound, then plays only itself.

static var _players: Array[AudioStreamPlayer] = []


static func register(player: AudioStreamPlayer) -> void:
	_prune()
	if player == null or _players.has(player):
		return
	_players.append(player)


static func play_exclusive(player: AudioStreamPlayer) -> void:
	if player == null or player.stream == null:
		return
	register(player)
	for other in _players:
		if other != null and other != player and other.playing:
			other.stop()
	if player.playing:
		player.stop()
	player.play()


static func playing_count() -> int:
	_prune()
	var count: int = 0
	for player in _players:
		if player != null and player.playing:
			count += 1
	return count


static func _prune() -> void:
	var kept: Array[AudioStreamPlayer] = []
	for player in _players:
		if player != null and is_instance_valid(player):
			kept.append(player)
	_players = kept
