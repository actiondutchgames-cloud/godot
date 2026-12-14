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


## Returns the top-left corner for a box of box_size that is as close to
## top_left as possible while staying inside bounds, in whole pixels. A box
## bigger than bounds sticks to bounds' top-left corner. For pop-ups, tooltips
## and windows that must stay on screen.
static func keep_inside(top_left: Vector2, box_size: Vector2, bounds: Rect2) -> Vector2:
	var high := (bounds.end - box_size).max(bounds.position)
	return top_left.clamp(bounds.position, high).round()


## Returns the top-left corner for a box of box_size placed gap pixels to the
## right of rect, or to its left if there's no room, top-aligned with it and
## kept inside bounds. For tooltips beside a slot.
static func place_beside(rect: Rect2, box_size: Vector2, bounds: Rect2, gap: float) -> Vector2:
	var x := rect.end.x + gap
	if x + box_size.x > bounds.end.x:
		x = rect.position.x - gap - box_size.x
	return keep_inside(Vector2(x, rect.position.y), box_size, bounds)


## Returns the top-left corner for a box of box_size centred gap pixels above
## point, kept inside bounds. For tooltips over a slot or a thing in the world.
static func place_above(point: Vector2, box_size: Vector2, bounds: Rect2, gap: float) -> Vector2:
	var top_left := point - Vector2(box_size.x * 0.5, box_size.y + gap)
	return keep_inside(top_left, box_size, bounds)


## Returns how far a point is from a rect: 0 inside it.
static func distance_to_rect(point: Vector2, rect: Rect2) -> float:
	return point.distance_to(point.clamp(rect.position, rect.end))
