class_name GymRoof
extends Node2D
## Draws the roof of one building in the Gym: a simple gabled roof over the
## building's walls, ridge running east-west. Placeholder art.
##
## GymMap places it so it sorts just in front of the building's front wall,
## which keeps characters inside (and behind) the building hidden while it
## shows. The InteriorView mechanic hides it while the player is inside.

## Placeholder colours. TODO: replace with real roof art.
const COLOR_BACK := Color("#6e2c22")
const COLOR_FRONT := Color("#9c4535")
const COLOR_SHINGLE := Color("#86392c")
const COLOR_RIDGE := Color("#4f1f18")
const COLOR_EAVE := Color("#55241b")
const SHINGLE_SPACING: float = 6.0
const EAVE_HEIGHT: float = 3.0
const RIDGE_WIDTH: float = 2.0

## The building's ground footprint, in this node's space.
var footprint: Rect2 = Rect2()
## How high the walls are, in pixels: the roof starts at this height.
var lift: float = 32.0
## How much higher the ridge is than the eaves, in pixels.
var rise: float = 12.0
## How far the roof sticks out past the walls, in pixels.
var overhang: float = 2.0


func _draw() -> void:
	var base := footprint.grow(overhang)
	base.position.y -= lift
	var ridge_y: float = base.get_center().y - rise
	var back := Rect2(base.position, Vector2(base.size.x, ridge_y - base.position.y))
	draw_colored_polygon(ShapeUtils.rect_points(back), COLOR_BACK)
	var front := Rect2(base.position.x, ridge_y, base.size.x, base.end.y - ridge_y)
	draw_colored_polygon(ShapeUtils.rect_points(front), COLOR_FRONT)
	var y: float = ridge_y + SHINGLE_SPACING
	while y < base.end.y - EAVE_HEIGHT:
		draw_line(Vector2(base.position.x, y), Vector2(base.end.x, y), COLOR_SHINGLE)
		y += SHINGLE_SPACING
	var eave := Rect2(base.position.x, base.end.y - EAVE_HEIGHT, base.size.x, EAVE_HEIGHT)
	draw_rect(eave, COLOR_EAVE)
	var ridge_start := Vector2(base.position.x, ridge_y)
	draw_line(ridge_start, Vector2(base.end.x, ridge_y), COLOR_RIDGE, RIDGE_WIDTH)
