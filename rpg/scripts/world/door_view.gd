class_name DoorView
extends PassageView
## Draws a wooden door in its frame, swinging on its hinge. Placeholder art.
##
## While open, the opening is filled with the dark of the room behind it. That
## fill sorts with the wall, in front of a character standing in the doorway,
## so they vanish into the dark as they walk through.

## Placeholder colours. TODO: replace with real door art.
const COLOR_FRAME := Color("#3f2a17")
const COLOR_PANEL := Color("#7a4e2a")
const COLOR_PLANK := Color("#5e3b1f")
const COLOR_KNOB := Color("#d8c27a")
const COLOR_OPENING := Color("#1c1410")
## Used when no opening_height is given.
const DEFAULT_HEIGHT: float = 26.0
const FRAME_WIDTH: float = 2.0
const PLANK_COUNT: int = 4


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
	draw_rect(Rect2(left, bottom - height, FRAME_WIDTH, height), COLOR_FRAME)
	draw_rect(Rect2(left + width - FRAME_WIDTH, bottom - height, FRAME_WIDTH, height), COLOR_FRAME)


## The door: a board standing on the line from hinge to tip.
func _draw_panel(canvas: Node2D, hinge: Vector2, tip: Vector2) -> void:
	var up := Vector2(0.0, -get_height(DEFAULT_HEIGHT))
	var outline := PackedVector2Array([hinge, tip, tip + up, hinge + up])
	canvas.draw_colored_polygon(outline, COLOR_PANEL)
	for i: int in range(1, PLANK_COUNT):
		var foot := hinge.lerp(tip, float(i) / PLANK_COUNT)
		canvas.draw_line(foot, foot + up, COLOR_PLANK)
	outline.append(hinge)
	canvas.draw_polyline(outline, COLOR_FRAME)
	var knob := hinge.lerp(tip, 0.85) + up * 0.5
	canvas.draw_rect(Rect2(knob - Vector2.ONE, Vector2.ONE * 2.0), COLOR_KNOB)
