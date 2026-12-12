class_name EyeToggle
extends BaseButton
## A small eye button that shows or hides something: on the character screen,
## whether a worn helm, torso or legs item is drawn on the character (owner,
## 2026-12-12). An open eye means shown; a closed eye means hidden. Clicking
## flips it and emits BaseButton's toggled(toggled_on), true for shown.
##
## Drawn in code from a tiny pixel map at a whole-number scale, so it needs
## no art file. Its tooltip says what clicking does, in the player's language.
##
## TODO: placeholder look until UI art exists (ArtStyle.md).

## Pixel maps of the eye, open and closed ('#' drawn, '.' empty).
const OPEN_EYE: Array[String] = [
	"..###..",
	".#...#.",
	"#..#..#",
	".#...#.",
	"..###..",
]
const CLOSED_EYE: Array[String] = [
	".......",
	".......",
	"#######",
	".#.#.#.",
	".......",
]
## Screen pixels per pixel of the map.
const PIXEL_SCALE: int = 2
const BUTTON_SIZE := Vector2(18.0, 18.0)
const COLOR_SHOWN := UiStyle.COLOR_TEXT_PALE
const COLOR_HIDDEN := UiStyle.COLOR_TEXT_DIM
const COLOR_HOVER := UiStyle.COLOR_GOLD

## Tooltip while the eye is open, and while it's closed (localization keys).
var shown_tooltip_key: StringName = &"":
	set(value):
		shown_tooltip_key = value
		_update_tooltip()
var hidden_tooltip_key: StringName = &"":
	set(value):
		hidden_tooltip_key = value
		_update_tooltip()


func _init() -> void:
	toggle_mode = true
	button_pressed = true
	focus_mode = FOCUS_NONE
	custom_minimum_size = BUTTON_SIZE
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	# The tooltip is already in the player's language.
	auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	toggled.connect(_on_toggled)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var pixels := OPEN_EYE if button_pressed else CLOSED_EYE
	var color := COLOR_SHOWN if button_pressed else COLOR_HIDDEN
	if is_hovered():
		color = COLOR_HOVER
	var map_size := Vector2(pixels[0].length(), pixels.size()) * PIXEL_SCALE
	var origin := ((size - map_size) * 0.5).floor()
	for y: int in pixels.size():
		for x: int in pixels[y].length():
			if pixels[y][x] == "#":
				var corner := origin + Vector2(x, y) * PIXEL_SCALE
				draw_rect(Rect2(corner, Vector2.ONE * PIXEL_SCALE), color)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_update_tooltip()


## Shows whether the thing is shown, without emitting toggled (for following
## data that changed elsewhere).
func show_state(is_shown: bool) -> void:
	set_pressed_no_signal(is_shown)
	_update_tooltip()
	queue_redraw()


func _update_tooltip() -> void:
	tooltip_text = LocalizationDB.localize(
			shown_tooltip_key if button_pressed else hidden_tooltip_key)


func _on_toggled(_toggled_on: bool) -> void:
	_update_tooltip()
	queue_redraw()
