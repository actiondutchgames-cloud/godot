class_name DoorView
extends PassageView
## Draws a wooden door in its timber frame, swinging on its hinge (art:
## prop_house.png).
##
## While open, the opening is filled with the dark of the room behind it. That
## fill sorts with the wall, in front of a character standing in the doorway,
## so they vanish into the dark as they walk through.

## The door panel in prop_house.png (tools/sprite_gen/build_tiles.py → door_panel()).
const PANEL_REGION := Rect2(0, 120, 28, 26)
const COLOR_FRAME := Color("#382114")
const COLOR_FRAME_LIT := Color("#87593b")
## Used when there's no art.
const COLOR_PANEL := Color("#b08657")
## How thick the door looks once it swings out of its frame, in pixels.
const PANEL_THICKNESS: float = 4.0
const COLOR_OPENING := Color("#1c1410")
## Used when no opening_height is given.
const DEFAULT_HEIGHT: float = 26.0
const FRAME_WIDTH: float = 2.0


func _draw() -> void:
	if not is_horizontal:
		return
	var height := get_height(DEFAULT_HEIGHT)
	var bottom := area.end.y
	var left := area.position.x
	var width := area.size.x
	if open_amount > 0.0:
		var inner := Rect2(left + FRAME_WIDTH, bottom - height, width - FRAME_WIDTH * 2.0, height)
		draw_rect(inner, COLOR_OPENING)
	# The jambs: dark timber, lit on the edge facing the light (the left).
	for x: float in [left, left + width - FRAME_WIDTH]:
		draw_rect(Rect2(x, bottom - height, FRAME_WIDTH, height), COLOR_FRAME)
		draw_rect(Rect2(x + FRAME_WIDTH - 1.0, bottom - height, 1.0, height), COLOR_FRAME_LIT)


func _draw_panel(canvas: Node2D, hinge: Vector2, tip: Vector2) -> void:
	draw_art_panel(
			canvas, hinge, tip, get_height(DEFAULT_HEIGHT), PANEL_REGION, COLOR_PANEL, PANEL_THICKNESS)
