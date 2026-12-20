extends Node2D
class_name BattleSpawnPoints

## Editable battle spawn markers. Move `PlayerPoint1-3` and `EnemyPoint1-5`
## in `game.tscn`; runtime places assigned actors on these points.

const PLAYER_POINT_NAMES: Array[String] = ["PlayerPoint1", "PlayerPoint2", "PlayerPoint3"]
const ENEMY_POINT_NAMES: Array[String] = [
	"EnemyPoint1",
	"EnemyPoint2",
	"EnemyPoint3",
	"EnemyPoint4",
	"EnemyPoint5",
]


func player_points() -> Array[Node2D]:
	return _points_named(PLAYER_POINT_NAMES)


func enemy_points() -> Array[Node2D]:
	return _points_named(ENEMY_POINT_NAMES)


func player_point(index: int) -> Node2D:
	return _point_at(player_points(), index)


func enemy_point(index: int) -> Node2D:
	return _point_at(enemy_points(), index)


func place_players(root: Node) -> void:
	_place_actors(_actors_in_group(root, "battle_players"), player_points())


func place_enemies(actors: Array[BattleActor]) -> void:
	_place_actors(actors, enemy_points())


func place_enemy(actor: Node2D, index: int) -> void:
	var point: Node2D = enemy_point(index)
	if actor == null or point == null:
		return
	actor.global_position = point.global_position


func _place_actors(actors: Array[BattleActor], points: Array[Node2D]) -> void:
	var count: int = mini(actors.size(), points.size())
	for i in range(count):
		var actor: BattleActor = actors[i]
		var point: Node2D = points[i]
		if actor == null or point == null:
			continue
		actor.global_position = point.global_position


func _actors_in_group(root: Node, group_name: String) -> Array[BattleActor]:
	var result: Array[BattleActor] = []
	if root == null:
		return result
	for node in get_tree().get_nodes_in_group(group_name):
		if node == null or node.is_queued_for_deletion():
			continue
		if not node is BattleActor:
			continue
		if root != node and not root.is_ancestor_of(node):
			continue
		result.append(node as BattleActor)
	return result


func _points_named(names: Array[String]) -> Array[Node2D]:
	var result: Array[Node2D] = []
	for point_name in names:
		var point: Node2D = get_node_or_null(point_name) as Node2D
		if point != null:
			result.append(point)
	return result


func _point_at(points: Array[Node2D], index: int) -> Node2D:
	if index < 0 or index >= points.size():
		return null
	return points[index]
