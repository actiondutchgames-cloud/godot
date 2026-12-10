class_name GymFence
extends Node2D
## Draws one cell of fence in the Gym: a post in the middle and rails toward
## each neighbouring fence (or gate). Placeholder art.
##
## GymMap places it so it sorts at the middle of its cell, so characters north
## of it draw behind it and characters south of it in front.

## Placeholder colours. TODO: replace with real fence art.
const COLOR_POST := Color("#5e4429")
const COLOR_RAIL := Color("#9a7448")
const POST_WIDTH: float = 3.0
const POST_HEIGHT: float = 16.0
## Heights of the two rails above the ground, in pixels.
const RAIL_HEIGHTS: Array[float] = [5.0, 11.0]
const RAIL_WIDTH: float = 2.0
## The sides a fence can connect on.
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

## Cell size in pixels.
var tile: float = 32.0
## Where the ground in the middle of the cell is, in this node's space. The
## node itself sits higher, at the point it sorts by (see GymMap._make_piece).
var ground: Vector2 = Vector2.ZERO
## Directions (Vector2i.LEFT, RIGHT, UP, DOWN) that connect to another fence.
var connections: Array[Vector2i] = []


func _draw() -> void:
	for side: Vector2i in connections:
		var reach := Vector2(side) * tile * 0.5
		for rail_height: float in RAIL_HEIGHTS:
			var start := ground - Vector2(0.0, rail_height)
			draw_line(start, start + reach, COLOR_RAIL, RAIL_WIDTH)
	var post := Rect2(-POST_WIDTH * 0.5, -POST_HEIGHT, POST_WIDTH, POST_HEIGHT)
	draw_rect(Rect2(post.position + ground, post.size), COLOR_POST)
