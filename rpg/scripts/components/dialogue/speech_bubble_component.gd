class_name SpeechBubbleComponent
extends CharacterComponent
## Component: a speech bubble over a character's head that shows one page of
## dialogue, with a hint at the bottom: "F  Next page..." (gently bobbing and
## pulsing) when there is more to say, "F  End" on the last page, or a row of
## buttons to click when the conversation ends in a choice (show_choices()).
##
## show_page() shows a page (a localization key) and close() hides the bubble;
## a DialogueComponent decides which page that is. The text is rich text:
## RichText's colour tags ([quest], [item], [place]) and BBCode work. Like the interact prompt,
## it's drawn on its own CanvasLayer at screen size, so its text stays sharp
## under the camera's zoom, and it follows the character's sprite (so it
## rises with the character's height). It's hidden while the game is paused.
## The text updates when the language changes.
##
## Each page shown plays a short babble at the character (owner, 2026-12-13:
## a small sound when NPCs talk, not the words), at the speaker's
## voice_pitch.
##
## character (from CharacterComponent) is the character that speaks.

## Emitted when one of show_choices()'s buttons is clicked: its index.
signal choice_pressed(index: int)

## Same layer as the interact prompt: above the map, below the inventory.
const LAYER: int = 5
## Widest the bubble's text gets before it wraps, in screen pixels.
const MAX_TEXT_WIDTH: float = 260.0
const FONT_SIZE: int = ItemTooltip.FONT_SIZE_BODY
const COLOR_TEXT := UiStyle.COLOR_TEXT
const HINT_FONT_SIZE: int = ItemTooltip.FONT_SIZE_SMALL
const COLOR_HINT := UiStyle.COLOR_GOLD
## The hint's text: "F  Next page...", from {key} and {action}.
const HINT_FORMAT_KEY: StringName = &"ui.prompt.key_action"
const NEXT_PAGE_KEY: StringName = &"ui.dialogue.next_page"
const END_KEY: StringName = &"ui.dialogue.end"
## Gap between the text and the hint or buttons, and between buttons, in
## screen pixels.
const HINT_GAP: int = 4
const BUTTON_GAP: int = 8
const BUTTON_FONT_SIZE: int = ItemTooltip.FONT_SIZE_BODY
## Choice buttons' placeholder look in the game's palette: their fill, and
## their border at rest and under the mouse. TODO: UI art is TBD.
const COLOR_BUTTON := Color("#2a2a46")
const COLOR_BUTTON_PRESSED := Color("#1c1c30")
const COLOR_BUTTON_BORDER := ItemTooltip.COLOR_BORDER
const COLOR_BUTTON_HOVER := UiStyle.COLOR_GOLD
const BUTTON_PADDING := Vector2(12.0, 3.0)
## The "Next page" hint's animation: how far it bobs (screen pixels), how
## faint it gets at its dimmest (0-1), and how many times a second.
const HINT_BOB_HEIGHT: float = 2.0
const HINT_MIN_ALPHA: float = 0.45
const HINT_SPEED: float = 1.5
## The bubble's rounded corners, in screen pixels.
const CORNER_RADIUS: int = 12
## The curved tail under the bubble that points at the speaker, in screen
## pixels: how far its base reaches left and right of the tip, and its height.
## It leans so its base sits right of the tip, like a comic speech bubble.
const TAIL_BASE_LEFT: float = 3.0
const TAIL_BASE_RIGHT: float = 16.0
const TAIL_HEIGHT: float = 14.0
## Points along each curved side of the tail.
const TAIL_CURVE_POINTS: int = 6
## The bubble's border width; the tail's border is drawn this much wider.
const TAIL_BORDER: float = 2.0
## The babble played with each page (Sounds id).
const VOICE_SOUND: StringName = &"sfx_npc_voice"

## How far above the sprite's centre the tail's tip points, in map pixels.
## 18 is just over the head of a 32 px character.
@export var height_above_sprite: float = 18.0
## The speaker's voice: the babble's pitch, 1 is normal, lower is deeper.
@export_range(0.5, 2.0, 0.01) var voice_pitch: float = 1.0

## Key of the page shown, or empty while hidden.
var line_key: StringName = &""
## True if the page shown isn't the last one ("Next page" hint).
var has_more: bool = false

var _layer: CanvasLayer
## Holds the panel and its tail, with its origin at the tail's tip.
var _bubble: Node2D
var _panel: PanelContainer
var _label: RichTextLabel
## The choice buttons, built once and reused; more are added if needed.
var _buttons_row: HBoxContainer
var _buttons: Array[LocalizedButton] = []
## The hint sits in a holder of its own size, so it can bob inside it
## without the bubble's layout moving.
var _hint_holder: Control
var _hint: Label
## Seconds the "Next page" hint has been animating.
var _hint_time: float = 0.0


func _ready() -> void:
	super()
	if not has_character():
		return
	_build()
	set_process(false)


func _process(delta: float) -> void:
	_place()
	if has_more:
		_animate_hint(delta)


func _notification(what: int) -> void:
	if _layer == null:
		return
	if what == NOTIFICATION_PAUSED:
		_layer.hide()
	elif what == NOTIFICATION_UNPAUSED:
		_layer.show()
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_open():
		_show_text()


## Shows a page (a localization key) over the character's head. more
## picks the hint: "Next page..." if true, "End" if it's the last page.
## Hides any choice buttons.
func show_page(key: StringName, more: bool) -> void:
	if _layer == null or key.is_empty():
		return
	line_key = key
	has_more = more
	_hint_time = 0.0
	_buttons_row.hide()
	_hint_holder.show()
	_show_text()
	_bubble.show()
	set_process(true)
	_place()
	Sounds.play_at(VOICE_SOUND, character.get_global_feet_position(), 0.0, voice_pitch)


## Shows a button for each choice (localization keys of their labels) at the
## bottom of the page shown, in place of the hint. Clicking one emits
## choice_pressed with its index. Does nothing while the bubble is hidden.
func show_choices(choice_keys: Array[StringName]) -> void:
	if not is_open():
		return
	while _buttons.size() < choice_keys.size():
		_add_button()
	for i: int in _buttons.size():
		var is_used: bool = i < choice_keys.size()
		_buttons[i].visible = is_used
		if is_used:
			_buttons[i].key = choice_keys[i]
	_hint_holder.hide()
	_buttons_row.show()
	_fit_panel()


## Hides the bubble. Does nothing if it's already hidden.
func close() -> void:
	if not is_open():
		return
	line_key = &""
	has_more = false
	_bubble.hide()
	set_process(false)


## Returns true while a page is shown.
func is_open() -> bool:
	return not line_key.is_empty()


## Builds the layer, the bubble and its labels once; show_page() fills them.
## The tail's border draws behind the panel and its fill in front, so the
## fill covers the panel's bottom border where they meet and the two read as
## one shape.
func _build() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "SpeechLayer"
	_layer.layer = LAYER
	add_child(_layer)
	_bubble = Node2D.new()
	_bubble.name = "Bubble"
	_bubble.hide()
	_layer.add_child(_bubble)
	var style := _make_bubble_style()
	var tail := _make_tail_polygon()
	_add_tail(Geometry2D.offset_polygon(tail, TAIL_BORDER)[0], style.border_color)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override(&"panel", style)
	_bubble.add_child(_panel)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override(&"separation", HINT_GAP)
	_panel.add_child(rows)
	_label = RichTextLabel.new()
	_label.bbcode_enabled = true
	_label.fit_content = true
	_label.scroll_active = false
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_color_override(&"default_color", COLOR_TEXT)
	_label.add_theme_font_size_override(&"normal_font_size", FONT_SIZE)
	rows.add_child(_label)
	_hint_holder = Control.new()
	_hint_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_holder.size_flags_horizontal = Control.SIZE_SHRINK_END
	rows.add_child(_hint_holder)
	_hint = UiStyle.make_label("", COLOR_HINT, HINT_FONT_SIZE)
	_hint_holder.add_child(_hint)
	_buttons_row = HBoxContainer.new()
	_buttons_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons_row.add_theme_constant_override(&"separation", BUTTON_GAP)
	_buttons_row.hide()
	rows.add_child(_buttons_row)
	_add_tail(tail, style.bg_color)


## Adds one more (hidden) choice button to the row.
func _add_button() -> void:
	var button := LocalizedButton.new()
	# Only the mouse picks a choice: Space and Enter are the game's keys.
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", BUTTON_FONT_SIZE)
	button.add_theme_color_override(&"font_color", COLOR_TEXT)
	button.add_theme_color_override(&"font_hover_color", COLOR_BUTTON_HOVER)
	button.add_theme_color_override(&"font_pressed_color", COLOR_BUTTON_HOVER)
	var styles: Dictionary[StringName, StyleBoxFlat] = {
		&"normal": _make_button_style(COLOR_BUTTON, COLOR_BUTTON_BORDER),
		&"hover": _make_button_style(COLOR_BUTTON, COLOR_BUTTON_HOVER),
		&"pressed": _make_button_style(COLOR_BUTTON_PRESSED, COLOR_BUTTON_HOVER),
	}
	for state: StringName in styles:
		button.add_theme_stylebox_override(state, styles[state])
	button.hide()
	button.pressed.connect(_on_button_pressed.bind(_buttons.size()))
	_buttons_row.add_child(button)
	_buttons.append(button)


## Returns the bubble's panel: the tooltip's look with round corners.
func _make_bubble_style() -> StyleBoxFlat:
	var style := ItemTooltip.make_style()
	style.set_border_width_all(int(TAIL_BORDER))
	style.set_corner_radius_all(CORNER_RADIUS)
	style.anti_aliasing = true
	return style


## Returns the tail's outline, its tip at the bubble's origin and its base
## TAIL_HEIGHT above: two sides that curve in toward the tip, like a hook.
func _make_tail_polygon() -> PackedVector2Array:
	var base_left := Vector2(-TAIL_BASE_LEFT, -TAIL_HEIGHT)
	var base_right := Vector2(TAIL_BASE_RIGHT, -TAIL_HEIGHT)
	# Where each side bends toward, so the tail narrows quickly to its tip.
	var bend_left := Vector2(-TAIL_BASE_LEFT, -TAIL_HEIGHT * 0.3)
	var bend_right := Vector2(TAIL_BASE_RIGHT * 0.35, -TAIL_HEIGHT * 0.4)
	var points := PackedVector2Array()
	for i: int in TAIL_CURVE_POINTS:
		var t: float = float(i) / TAIL_CURVE_POINTS
		points.append(base_left.bezier_interpolate(bend_left, bend_left, Vector2.ZERO, t))
	for i: int in TAIL_CURVE_POINTS + 1:
		var t: float = float(i) / TAIL_CURVE_POINTS
		points.append(Vector2.ZERO.bezier_interpolate(bend_right, bend_right, base_right, t))
	return points


## Adds a tail shape with this outline and colour to the bubble.
func _add_tail(outline: PackedVector2Array, color: Color) -> void:
	var tail := Polygon2D.new()
	tail.polygon = outline
	tail.color = color
	tail.antialiased = true
	_bubble.add_child(tail)


## Returns a choice button's panel: a fill with a thin border.
func _make_button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.content_margin_left = BUTTON_PADDING.x
	style.content_margin_right = BUTTON_PADDING.x
	style.content_margin_top = BUTTON_PADDING.y
	style.content_margin_bottom = BUTTON_PADDING.y
	return style


## Puts the page's text and hint in the player's language (the text as wide
## as it needs, wrapping at MAX_TEXT_WIDTH) and sizes the panel.
func _show_text() -> void:
	_label.text = RichText.to_bbcode(LocalizationDB.localize(line_key))
	var width := ceilf(minf(_measure_text_width(), MAX_TEXT_WIDTH))
	_label.custom_minimum_size.x = width
	# Lay the text out at its final width now: until the panel sorts its
	# children the label keeps its old width (0 the first time, which wraps
	# every word onto its own line and makes a giant bubble).
	_label.size.x = width
	_label.update_minimum_size()
	_hint.text = LocalizationDB.localize_format(HINT_FORMAT_KEY, {
		"key": InteractorComponent.KEY_NAME,
		"action": LocalizationDB.localize(NEXT_PAGE_KEY if has_more else END_KEY),
	})
	_hint.reset_size()
	# Room to bob in, so the bubble keeps its size while the hint moves.
	_hint_holder.custom_minimum_size = _hint.size + Vector2(0.0, HINT_BOB_HEIGHT)
	_hint.position = Vector2(0.0, HINT_BOB_HEIGHT)
	_hint.modulate.a = 1.0
	_fit_panel()


## Returns how wide the label's text is on one line, without its BBCode, in
## screen pixels.
func _measure_text_width() -> float:
	var font := _label.get_theme_font(&"normal_font")
	var text := _label.get_parsed_text()
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x


## Shrinks the panel to its content and puts it over the tail, its middle
## over the middle of the tail's base.
func _fit_panel() -> void:
	_panel.reset_size()
	var panel_size := _panel.get_combined_minimum_size()
	# The panel's bottom border overlaps the tail's base.
	var bottom: float = -TAIL_HEIGHT + TAIL_BORDER
	var middle: float = (TAIL_BASE_RIGHT - TAIL_BASE_LEFT) * 0.5
	_panel.position = Vector2(middle - panel_size.x * 0.5, bottom - panel_size.y).round()


## Bobs the "Next page" hint up and down and pulses its brightness.
func _animate_hint(delta: float) -> void:
	_hint_time += delta
	# 0 to 1 and back, HINT_SPEED times a second.
	var wave: float = 0.5 - 0.5 * cos(_hint_time * TAU * HINT_SPEED)
	_hint.position.y = roundf(HINT_BOB_HEIGHT * (1.0 - wave))
	_hint.modulate.a = lerpf(HINT_MIN_ALPHA, 1.0, wave)


func _on_button_pressed(index: int) -> void:
	choice_pressed.emit(index)


## Keeps the bubble over the character's head as it and the camera move.
func _place() -> void:
	var anchor := character.sprite.global_position - Vector2(0.0, height_above_sprite)
	_bubble.position = (get_viewport().get_canvas_transform() * anchor).round()
