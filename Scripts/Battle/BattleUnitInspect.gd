extends RefCounted
class_name BattleUnitInspect

## Finds the living battlefield unit under the mouse for inspect clicks.


static func actor_under_mouse(
	actors: Array[BattleActor],
	mouse_pos: Vector2,
	base_radius: float
) -> BattleActor:
	var closest: BattleActor = null
	var closest_dist: float = INF
	for actor in actors:
		if actor == null or actor.is_queued_for_deletion() or actor.is_defeated():
			continue
		if actor.unit_data == null:
			continue
		var dist: float = mouse_pos.distance_to(actor.global_position)
		var radius: float = base_radius * max(0.75, actor.unit_data.unit_size_rating)
		if dist <= radius and dist < closest_dist:
			closest = actor
			closest_dist = dist
	return closest
