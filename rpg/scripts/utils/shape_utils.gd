class_name ShapeUtils
extends RefCounted
## Static helpers for 2D shapes, shared by the world, characters and UI.
##
## Not instanced: call the functions on the class, e.g.
## ShapeUtils.rect_points(rect).


## Returns a rect's four corners, clockwise from the top-left.
static func rect_points(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])


## Returns the box around a line from start to end, grown by half of thickness
## on every side. For thin solids like fence rails and door panels.
static func segment_box(start: Vector2, end: Vector2, thickness: float) -> Rect2:
	return Rect2(start, Vector2.ZERO).expand(end).grow(thickness * 0.5)


## Returns how far a point is from a rect: 0 inside it.
static func distance_to_rect(point: Vector2, rect: Rect2) -> float:
	return point.distance_to(point.clamp(rect.position, rect.end))
