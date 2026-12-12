class_name GymRoof
extends Node2D
## Draws the roof of one building in the Gym: a gabled roof of red shingles
## over the building's walls, ridge running east-west (prop_house.png). The back
## slope is in shade, the front slope lit, with a fascia board along the eave
## that throws a soft shadow on the wall below.
##
## GymMap places it so it sorts just in front of the building's front wall,
## which keeps characters inside (and behind) the building hidden while it
## shows. The InteriorView mechanic hides it while the player is inside.

## Parts of prop_house.png (tools/sprite_gen/build_tiles.py → build_house()). The
## shingles tile every way; the ridge and eave tile along the roof.
const FRONT_REGION := Rect2(0, 96, 64, 24)
const BACK_REGION := Rect2(64, 96, 64, 24)
const RIDGE_REGION := Rect2(128, 96, 32, 6)
## The fascia board (4 rows), then 2 rows of shadow that fall on the wall.
const EAVE_REGION := Rect2(128, 102, 32, 6)
const EAVE_HEIGHT: float = 4.0
## Colours used when there's no texture, and for the gable ends.
const COLOR_BACK := Color("#87402f")
const COLOR_FRONT := Color("#a8513b")
const COLOR_RIDGE := Color("#5e2a20")
const COLOR_EAVE := Color("#6b4630")
const COLOR_OUTLINE := Color("#23233d")

## The building's ground footprint, in this node's space.
var footprint: Rect2 = Rect2()
## How high the walls are, in pixels: the roof starts at this height.
var lift: float = 32.0
## How much higher the ridge is than the eaves, in pixels.
var rise: float = 12.0
## How far the roof sticks out past the walls, in pixels.
var overhang: float = 2.0
## prop_house.png, or null for plain colours.
var texture: Texture2D


func _draw() -> void:
	var base := footprint.grow(overhang)
	base.position.y -= lift
	# On whole pixels of the map (the node itself sorts at a half pixel), so
	# every tile samples its texture the same way.
	base.position = (base.position + position).round() - position
	var ridge_y: float = roundf(base.get_center().y - rise + position.y) - position.y
	var back := Rect2(base.position, Vector2(base.size.x, ridge_y - base.position.y))
	_fill(back, BACK_REGION, COLOR_BACK)
	var front := Rect2(base.position.x, ridge_y, base.size.x, base.end.y - ridge_y)
	_fill(front, FRONT_REGION, COLOR_FRONT)
	var eave := Rect2(base.position.x, base.end.y - EAVE_HEIGHT, base.size.x, EAVE_REGION.size.y)
	_fill(eave, EAVE_REGION, COLOR_EAVE)
	var ridge := Rect2(base.position.x, ridge_y - RIDGE_REGION.size.y * 0.5, base.size.x, RIDGE_REGION.size.y)
	_fill(ridge, RIDGE_REGION, COLOR_RIDGE)
	# Gable ends: an outline down each side, from the back edge to the fascia.
	var side_height: float = base.end.y - base.position.y
	for x: float in [base.position.x - 1.0, base.end.x]:
		draw_rect(Rect2(x, base.position.y, 1.0, side_height), COLOR_OUTLINE)
	draw_rect(Rect2(base.position.x - 1.0, base.position.y - 1.0, base.size.x + 2.0, 1.0), COLOR_OUTLINE)


## Fills rect with region of the texture, repeated from its top-left corner and
## cut off at its right and bottom edges, or with color if there's no texture.
func _fill(rect: Rect2, region: Rect2, color: Color) -> void:
	if texture == null:
		draw_rect(rect, color)
		return
	var y: float = rect.position.y
	while y < rect.end.y:
		var height: float = minf(region.size.y, rect.end.y - y)
		var x: float = rect.position.x
		while x < rect.end.x:
			var width: float = minf(region.size.x, rect.end.x - x)
			var part := Rect2(region.position, Vector2(width, height))
			draw_texture_rect_region(texture, Rect2(x, y, width, height), part)
			x += width
		y += height
