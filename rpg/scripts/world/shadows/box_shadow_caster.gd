class_name BoxShadowCaster
extends ShadowCaster
## The shadow of a solid box standing on the ground (a raised block, a
## building): its footprint swept along the light as far as its top reaches.
## A block shades its own footprint too, since its art seldom covers all of it
## (a cliff's grassy foot stops a little above the cell's edge). A building
## leaves its footprint out: inside it is the indoor floor, seen from inside.

## Below this reach, in pixels, there's no shadow to draw.
const MIN_REACH: float = 0.5

## The box's ground footprint, in the ShadowLayer's space.
var footprint: Rect2
## How tall the box is, in pixels.
var height: float
## True: the footprint is shaded along with the shadow. False: it's left out.
var is_footprint_shaded: bool


func _init(new_footprint: Rect2, new_height: float, new_is_footprint_shaded: bool = true) -> void:
	footprint = new_footprint
	height = new_height
	is_footprint_shaded = new_is_footprint_shaded


func draw_shadow(canvas: CanvasItem, offset: Vector2, _across: Vector2) -> void:
	var reach: Vector2 = offset * height
	if reach.length() < MIN_REACH:
		return
	var base := ShapeUtils.rect_points(footprint)
	var corners := PackedVector2Array(base)
	for corner: Vector2 in base:
		corners.append(corner + reach)
	var hull := Geometry2D.convex_hull(corners)
	# The hull comes back closed (its first point repeated at the end).
	if hull.size() > 1 and hull[0] == hull[hull.size() - 1]:
		hull.remove_at(hull.size() - 1)
	if is_footprint_shaded:
		canvas.draw_colored_polygon(hull, Color.WHITE)
		return
	# The footprint is on the hull's edge, so cutting it out leaves no hole.
	for part: PackedVector2Array in Geometry2D.clip_polygons(hull, base):
		if part.size() >= 3:
			canvas.draw_colored_polygon(part, Color.WHITE)
