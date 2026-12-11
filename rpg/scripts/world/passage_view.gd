class_name PassageView
extends Node2D
## Base for drawing a door or gate (see Door). Variants (DoorView, GateView)
## draw the frame or posts in _draw(), and the panel in _draw_panel().
##
## The panel is drawn on its own child node, which the Door moves down to the
## panel's front end so it sorts there (the Door and this view are y-sorted,
## so the child sorts among the world's nodes).

const COLOR_OUTLINE := Color("#23233d")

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


## Draws region of art as a panel standing on the line from hinge to tip,
## height px tall, with the outline round it: as the panel swings, the art
## narrows, so it reads as turning. Without art the panel is filled with color.
func draw_art_panel(
		canvas: Node2D,
		hinge: Vector2,
		tip: Vector2,
		height: float,
		region: Rect2,
		color: Color,
) -> void:
	var up := Vector2(0.0, -height)
	var outline := PackedVector2Array([hinge, tip, tip + up, hinge + up])
	if art == null:
		canvas.draw_colored_polygon(outline, color)
	else:
		# Polygon UVs are fractions of the texture's size.
		var size := art.get_size()
		var uv := PackedVector2Array([
			(region.position + Vector2(0.0, region.size.y)) / size,
			region.end / size,
			Vector2(region.end.x, region.position.y) / size,
			region.position / size,
		])
		canvas.draw_colored_polygon(outline, Color.WHITE, uv, art)
	outline.append(hinge)
	canvas.draw_polyline(outline, COLOR_OUTLINE)


func _on_panel_canvas_draw() -> void:
	if _panel.size() != 2:
		return
	var offset := _panel_canvas.position
	_draw_panel(_panel_canvas, _panel[0] - offset, _panel[1] - offset)
