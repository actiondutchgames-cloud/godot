class_name GymFence
extends Node2D
## One cell of fence in the Gym: a post in the middle and rails toward each
## neighbouring fence (or gate). Draws itself (prop_fence.png) and gives the same
## post and rails as solids, so what's drawn is what blocks.
##
## GymMap places it so it sorts at the middle of its cell, so characters north
## of it draw behind it and characters south of it in front.

## Parts of prop_fence.png (tools/sprite_gen/build_tiles.py → build_fence()): the
## post, outline included, its foot on its bottom row; both east-west rails
## from the post to the cell's side; one north-south rail, seen from above.
const POST_REGION := Rect2(0, 0, 7, 20)
const RAILS_REGION := Rect2(8, 0, 16, 10)
const RAIL_ALONG_REGION := Rect2(24, 0, 4, 16)
## Colours used when there's no texture.
const COLOR_POST := Color("#5c3a22")
const COLOR_RAIL := Color("#9a6a40")
## Size of the post and rails as solids, in pixels.
const POST_WIDTH: float = 3.0
const RAIL_WIDTH: float = 2.0
## Heights of the two rails above the ground, in pixels.
const RAIL_HEIGHTS: Array[float] = [5.0, 11.0]
## How far above a rail's height its art starts (its outline and lit edge).
const RAIL_ART_INSET: float = 2.0
## The sides a fence can connect on.
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

## Cell size in pixels.
var tile: float = 32.0
## Where the ground in the middle of the cell is, in this node's space. The
## node itself sits higher, at the point it sorts by (see GymMap.make_piece()).
var ground: Vector2 = Vector2.ZERO
## Directions (Vector2i.LEFT, RIGHT, UP, DOWN) that connect to another fence.
var connections: Array[Vector2i] = []
## prop_fence.png, or null for plain colours.
var texture: Texture2D

## The solids, worked out the first time they're asked for. A fence never
## moves, so they never change.
var _solids: Array[Rect2] = []


## Draws back to front: the rails going north, then east and west, the post,
## and the rails coming south over it.
func _draw() -> void:
	for side: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
		if side in connections:
			_draw_rails(side)
	var post_size := POST_REGION.size
	var post := Rect2(ground - Vector2(post_size.x * 0.5, post_size.y - 1.0), post_size)
	if texture == null:
		draw_rect(post.grow_individual(-2.0, -4.0, -2.0, -1.0), COLOR_POST)
	else:
		draw_texture_rect_region(texture, post, POST_REGION)
	if Vector2i.DOWN in connections:
		_draw_rails(Vector2i.DOWN)


func _draw_rails(side: Vector2i) -> void:
	var reach := _get_rail_reach(side)
	if texture == null:
		for rail_height: float in RAIL_HEIGHTS:
			var start := ground - Vector2(0.0, rail_height)
			draw_line(start, start + reach, COLOR_RAIL, RAIL_WIDTH)
		return
	if side.y == 0:
		var top := ground.y - RAIL_HEIGHTS[1] - RAIL_ART_INSET
		var rails := Rect2(minf(ground.x, ground.x + reach.x), top, absf(reach.x), RAILS_REGION.size.y)
		draw_texture_rect_region(texture, rails, RAILS_REGION)
		return
	var width := RAIL_ALONG_REGION.size.x
	for rail_height: float in RAIL_HEIGHTS:
		var start := ground - Vector2(width * 0.5, rail_height)
		var top: float = minf(start.y, start.y + reach.y)
		draw_texture_rect_region(texture, Rect2(start.x, top, width, absf(reach.y)), RAIL_ALONG_REGION)


## Returns the post and a rail toward each connection as solid rectangles, in
## the parent's space, on the ground line where they're drawn. Don't change
## the returned array: it's shared.
func get_solids() -> Array[Rect2]:
	if not _solids.is_empty():
		return _solids
	var center := position + ground
	var post := Vector2.ONE * POST_WIDTH
	_solids.append(Rect2(center - post * 0.5, post))
	for side: Vector2i in connections:
		_solids.append(ShapeUtils.segment_box(center, center + _get_rail_reach(side), RAIL_WIDTH))
	return _solids


## Returns the rail from the middle of the cell to its side, as an offset.
func _get_rail_reach(side: Vector2i) -> Vector2:
	return Vector2(side) * tile * 0.5
