class_name BattleArenaBounds
extends RefCounted

## Arena rectangle from editable `BattleArenaMin` / `BattleArenaMax` markers.
## Falls back to the Sand tilemap used rect when markers are missing.

const MARKER_ROOT_NAME := "BattleCameraMarkers"
const MIN_MARKER_NAME := "BattleArenaMin"
const MAX_MARKER_NAME := "BattleArenaMax"
const SAND_NODE_NAME := "Sand"


static func rect_from_scene(root: Node) -> Rect2:
	var marker_rect := _rect_from_markers(root)
	if marker_rect.size.x > 0.0 and marker_rect.size.y > 0.0:
		return marker_rect
	return _rect_from_sand(root)


static func clamp_camera_position(camera_position: Vector2, arena: Rect2) -> Vector2:
	if arena.size.x <= 0.0 or arena.size.y <= 0.0:
		return camera_position
	return Vector2(
		clampf(camera_position.x, arena.position.x, arena.end.x),
		clampf(camera_position.y, arena.position.y, arena.end.y)
	)


static func _rect_from_markers(root: Node) -> Rect2:
	if root == null:
		return Rect2()
	var marker_root: Node = root.get_node_or_null(MARKER_ROOT_NAME)
	if marker_root == null:
		return Rect2()
	var min_marker: Node2D = marker_root.get_node_or_null(MIN_MARKER_NAME) as Node2D
	var max_marker: Node2D = marker_root.get_node_or_null(MAX_MARKER_NAME) as Node2D
	if min_marker == null or max_marker == null:
		return Rect2()
	var min_pos: Vector2 = min_marker.global_position
	var max_pos: Vector2 = max_marker.global_position
	var origin := Vector2(minf(min_pos.x, max_pos.x), minf(min_pos.y, max_pos.y))
	var end := Vector2(maxf(min_pos.x, max_pos.x), maxf(min_pos.y, max_pos.y))
	return Rect2(origin, end - origin)


static func _rect_from_sand(root: Node) -> Rect2:
	if root == null:
		return Rect2()
	var sand: TileMapLayer = root.get_node_or_null(SAND_NODE_NAME) as TileMapLayer
	if sand == null or sand.tile_set == null:
		return Rect2()
	var used: Rect2i = sand.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return Rect2()
	var tile_size := Vector2(sand.tile_set.tile_size)
	var world_min: Vector2 = sand.to_global(sand.map_to_local(used.position) - tile_size * 0.5)
	var last_cell: Vector2i = used.position + used.size - Vector2i.ONE
	var world_max: Vector2 = sand.to_global(sand.map_to_local(last_cell) + tile_size * 0.5)
	return Rect2(world_min, world_max - world_min)
