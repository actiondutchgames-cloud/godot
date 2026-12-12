class_name GateView
extends PassageView
## Draws a low wooden gate: two fence posts and a slatted panel swinging on the
## first post (art: prop_fence.png). The panel is drawn standing up from its line on
## the ground, so it reads as turning in the 2.5D view.

## Parts of prop_fence.png (tools/sprite_gen/build_tiles.py → build_fence()): the
## post (outline included, its foot on its bottom row) and the gate panel.
const POST_REGION := Rect2(0, 0, 7, 20)
const PANEL_REGION := Rect2(0, 20, 26, 14)
## Used when there's no art.
const COLOR_POST := Color("#5c3a22")
const COLOR_PANEL := Color("#9a6a40")
## How thick the gate looks once it swings off the fence line, in pixels.
const PANEL_THICKNESS: float = 2.0
## Used when no opening_height is given.
const DEFAULT_HEIGHT: float = 14.0
const POST_WIDTH: float = 3.0


func _draw() -> void:
	var center := area.get_center()
	var along: Vector2 = Vector2.RIGHT if is_horizontal else Vector2.DOWN
	var half_length: float = area.size.dot(along) * 0.5 - POST_WIDTH * 0.5
	var size := POST_REGION.size
	for post: Vector2 in [center - along * half_length, center + along * half_length]:
		var post_rect := Rect2(post - Vector2(size.x * 0.5, size.y - 1.0), size)
		if art == null:
			draw_rect(post_rect.grow_individual(-2.0, -4.0, -2.0, -1.0), COLOR_POST)
		else:
			draw_texture_rect_region(art, post_rect, POST_REGION)


func _draw_panel(canvas: Node2D, hinge: Vector2, tip: Vector2) -> void:
	draw_art_panel(
			canvas, hinge, tip, get_height(DEFAULT_HEIGHT), PANEL_REGION, COLOR_PANEL, PANEL_THICKNESS)
