class_name GateView
extends PassageView
## Draws a low wooden gate: two posts and a slatted panel swinging on the first
## post. The panel is drawn standing up from its line on the ground, so it
## reads as turning in the 2.5D view. Placeholder art.

## Placeholder colours. TODO: replace with real fence art.
const COLOR_POST := Color("#5e4429")
const COLOR_RAIL := Color("#9a7448")
const COLOR_SLAT := Color("#b08a5a")
## Used when no opening_height is given.
const DEFAULT_HEIGHT: float = 14.0
const POST_WIDTH: float = 3.0
const RAIL_WIDTH: float = 2.0
const SLAT_COUNT: int = 5


func _draw() -> void:
	var height := get_height(DEFAULT_HEIGHT)
	var center := area.get_center()
	var along: Vector2 = Vector2.RIGHT if is_horizontal else Vector2.DOWN
	var half_length: float = area.size.dot(along) * 0.5 - POST_WIDTH * 0.5
	var post_height: float = height + 2.0
	for post: Vector2 in [center - along * half_length, center + along * half_length]:
		var post_rect := Rect2(
				post.x - POST_WIDTH * 0.5, post.y - post_height, POST_WIDTH, post_height
		)
		draw_rect(post_rect, COLOR_POST)


func _draw_panel(canvas: Node2D, hinge: Vector2, tip: Vector2) -> void:
	var up := Vector2(0.0, -get_height(DEFAULT_HEIGHT))
	for i: int in SLAT_COUNT:
		var foot := hinge.lerp(tip, (i + 0.5) / SLAT_COUNT)
		canvas.draw_line(foot + Vector2(0.0, -1.0), foot + up, COLOR_SLAT, RAIL_WIDTH)
	for rail_height: float in [4.0, -up.y - 3.0]:
		var lift := Vector2(0.0, -rail_height)
		canvas.draw_line(hinge + lift, tip + lift, COLOR_RAIL, RAIL_WIDTH)
