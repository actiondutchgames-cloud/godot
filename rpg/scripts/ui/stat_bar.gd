class_name StatBar
extends Control
## A filled bar with "current / max" written over it, for health and mana on
## the player frame (PlayerFrame). Draws itself; set_values() redraws it only
## when the numbers change.

## Localization key of the text over the bar: {current}, {max}.
const VALUE_KEY: StringName = &"ui.player_frame.bar_value"
## Placeholder look. TODO: UI art is TBD (ArtStyle.md).
const COLOR_BACKGROUND := Color("#121220")
const COLOR_BORDER := Color("#23233d")
const COLOR_TEXT := UiStyle.COLOR_TEXT
const COLOR_TEXT_SHADOW := Color(0.0, 0.0, 0.0, 0.7)
const BORDER_WIDTH: float = 1.0

## The fill's colour.
@export var fill_color := Color("#3f9a5c")
## Font size of the numbers; 0 hides them.
@export var font_size: int = 11

var _current: int = 0
var _maximum: int = 0
## The numbers in the player's language, worked out when they or the
## language change rather than on every draw.
var _text: String = ""


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, COLOR_BACKGROUND)
	var fraction := clampf(float(_current) / _maximum, 0.0, 1.0) if _maximum > 0 else 0.0
	draw_rect(Rect2(box.position, Vector2(box.size.x * fraction, box.size.y)), fill_color)
	draw_rect(box.grow(-BORDER_WIDTH * 0.5), COLOR_BORDER, false, BORDER_WIDTH)
	if font_size <= 0 or _text.is_empty():
		return
	var font := get_theme_default_font()
	var baseline_y := (size.y - font.get_height(font_size)) * 0.5 + font.get_ascent(font_size)
	var baseline := Vector2(0.0, roundf(baseline_y))
	draw_string(font, baseline + Vector2.ONE, _text, HORIZONTAL_ALIGNMENT_CENTER, size.x,
			font_size, COLOR_TEXT_SHADOW)
	draw_string(font, baseline, _text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, COLOR_TEXT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_update_text()


## Shows current out of maximum.
func set_values(current: int, maximum: int) -> void:
	if current == _current and maximum == _maximum:
		return
	_current = current
	_maximum = maximum
	_update_text()


func _update_text() -> void:
	_text = LocalizationDB.localize_format(VALUE_KEY, {"current": _current, "max": _maximum})
	queue_redraw()
