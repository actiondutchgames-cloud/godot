class_name PassageView
extends Node2D
## Base for drawing a door or gate (see Door). Variants (DoorView, GateView)
## draw the frame or posts in _draw(), and the panel in _draw_panel().
##
## The panel is drawn on its own child node, which the Door moves down to the
## panel's front end so it sorts there (the Door and this view are y-sorted,
## so the child sorts among the world's nodes).
##
## The panel is drawn as a solid board (draw_art_panel()): its art is stacked
## a pixel at a time through its thickness, the layers behind the front one in
## a darker tone. As it swings, the front narrows and the board's top and edge
## come into view, so it reads as a thick board turning rather than a flat
## card. Slatted art (a gate) gets thickness on every slat and rail.

const COLOR_OUTLINE := Color("#23233d")
## The front face goes into its shadow tone when its normal points further
## right than this (x of the unit normal): the light comes from the left
## (ArtStyle.md).
const SHADE_THRESHOLD: float = 0.3
## Tints the front face into its shadow tone when it faces away from the light.
const FACE_SHADOW_TINT := Color(0.86, 0.84, 0.82)
## Tints the layers behind the front face: the board's top and edges.
const DEPTH_TINT := Color(0.74, 0.7, 0.68)
## How far through the swing (open_amount) the panel's thickness takes to
## show fully. Shut, the panel sits flat in its frame or fence line, as drawn
## in the art.
const THICKNESS_FADE: float = 0.2

## The sheet the variant draws its panel (and frame or posts) from.
@export var art: Texture2D

## The ground the passage fills, in this node's space. Its bottom edge is the
## front of the wall the passage sits in.
var area: Rect2 = Rect2()
## True when the passage sits in a wall running east-west.
var is_horizontal: bool = true
## How tall the opening is, in pixels (0 lets a view use its own height).
var opening_height: float = 0.0
## 0 closed, 1 open.
var open_amount: float = 0.0:
	set(value):
		open_amount = value
		queue_redraw()

## The panel's hinge and tip on the ground, in this node's space.
var _panel: PackedVector2Array = PackedVector2Array()
var _panel_canvas: Node2D


func _ready() -> void:
	_panel_canvas = Node2D.new()
	_panel_canvas.name = "Panel"
	add_child(_panel_canvas)
	_panel_canvas.draw.connect(_on_panel_canvas_draw)


## Sets the panel's hinge and tip (this node's space) and how far in front of
## this node it sorts, in pixels.
func set_panel(hinge_and_tip: PackedVector2Array, sort_offset: float) -> void:
	_panel = hinge_and_tip
	if _panel_canvas == null:
		return
	_panel_canvas.position = Vector2(0.0, sort_offset)
	_panel_canvas.queue_redraw()


## Returns how tall the opening is, using fallback if none was given.
func get_height(fallback: float) -> float:
	return opening_height if opening_height > 0.0 else fallback


## Draws the panel on canvas, between hinge and tip on the ground (canvas
## space). Override in variants.
func _draw_panel(_canvas: Node2D, _hinge: Vector2, _tip: Vector2) -> void:
	pass


## Draws region of art as a solid panel standing on the line from hinge to tip
## (the middle of its thickness), height px tall overall, thickness px thick
## once it swings, with the outline round it. The face turned toward the
## camera is drawn in front (mirrored when it's the back of the panel), with
## the layers behind it showing as the top and edges. Without art the panel is
## filled with color.
func draw_art_panel(
		canvas: Node2D,
		hinge: Vector2,
		tip: Vector2,
		height: float,
		region: Rect2,
		color: Color,
		thickness: float,
) -> void:
	var length: float = hinge.distance_to(tip)
	if length <= 0.0:
		return
	var along := (tip - hinge) / length
	# The side of the panel facing the camera (south, +y).
	var toward_camera := along.rotated(PI * 0.5)
	var flip := toward_camera.y < 0.0
	if flip:
		toward_camera = -toward_camera
	var layers: int = int(roundf(thickness * clampf(open_amount / THICKNESS_FADE, 0.0, 1.0)))
	# The top layer shows layers px above the front's top edge when shut, so
	# the panel is that much shorter: overall it stays height tall.
	var up := Vector2(0.0, -(height - layers * 0.5))
	var back := toward_camera * (-layers * 0.5)

	var uv := PackedVector2Array()
	if art != null:
		# Polygon UVs are fractions of the texture's size.
		var size := art.get_size()
		var left: float = region.end.x if flip else region.position.x
		var right: float = region.position.x if flip else region.end.x
		uv = PackedVector2Array([
			Vector2(left, region.end.y) / size,
			Vector2(right, region.end.y) / size,
			Vector2(right, region.position.y) / size,
			Vector2(left, region.position.y) / size,
		])
	var front_tint := FACE_SHADOW_TINT if toward_camera.x > SHADE_THRESHOLD else Color.WHITE
	# Back to front, a layer a pixel apart.
	for i: int in layers + 1:
		var offset := back + toward_camera * i
		var quad := PackedVector2Array([
			hinge + offset, tip + offset, tip + offset + up, hinge + offset + up,
		])
		var tint := front_tint if i == layers else DEPTH_TINT
		if art == null:
			canvas.draw_colored_polygon(quad, color * tint)
		else:
			canvas.draw_colored_polygon(quad, tint, uv, art)

	var corners := PackedVector2Array([hinge + back, tip + back, tip - back, hinge - back])
	for i: int in 4:
		corners.append(corners[i] + up)
	canvas.draw_polyline(Geometry2D.convex_hull(corners), COLOR_OUTLINE)


func _on_panel_canvas_draw() -> void:
	if _panel.size() != 2:
		return
	var offset := _panel_canvas.position
	_draw_panel(_panel_canvas, _panel[0] - offset, _panel[1] - offset)

