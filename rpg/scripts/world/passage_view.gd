class_name PassageView
extends Node2D
## Base for drawing a door or gate (see Door). Variants (DoorView, GateView)
## draw the frame or posts in _draw(), and the panel in _draw_panel().
##
## The panel is drawn on its own child node, which the Door moves down to the
## panel's front end so it sorts there (the Door and this view are y-sorted,
## so the child sorts among the world's nodes).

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


func _on_panel_canvas_draw() -> void:
	if _panel.size() != 2:
		return
	var offset := _panel_canvas.position
	_draw_panel(_panel_canvas, _panel[0] - offset, _panel[1] - offset)
