class_name UiStyle
extends RefCounted
## The game's shared placeholder UI look: text colours, the look of a slot
## (item slots, skill slots), and helpers that make labels and draw slots in
## it. Used by the item and skill screens, slots, tooltips and the HUD, so a
## colour or size is set in one place.
##
## TODO: UI art is still TBD (ArtStyle.md); these are placeholders in the
## game's palette.

## Bright text: names and values.
const COLOR_TEXT := Color("#fdf6e3")
## Pale text: an item's kind, section titles.
const COLOR_TEXT_PALE := Color("#c3c9d6")
## Dim text: hints, empty slot labels, unchanged values.
const COLOR_TEXT_DIM := Color("#8a8aa8")
## Gold: highlights, flavor text, stat names.
const COLOR_GOLD := Color("#eac45c")
## A stat going up, or down.
const COLOR_GAIN := Color("#7fd47f")
const COLOR_LOSS := Color("#e0605a")
## A slot: a dark square with a border that turns gold under the mouse, and
## an icon drawn at a whole-number scale so pixels stay square.
const SLOT_SIZE := Vector2(48.0, 48.0)
const SLOT_BORDER_WIDTH: float = 2.0
const COLOR_SLOT_BACKGROUND := Color("#1c1c30")
const COLOR_SLOT_BORDER := Color("#4a4a6e")
const COLOR_SLOT_BORDER_HOVER := COLOR_GOLD
const ICON_SCALE: int = 2


## Returns a label with text in a colour and font size (0 keeps the theme's
## size). It never takes the mouse.
static func make_label(text: String, color: Color, font_size: int = 0) -> Label:
	var label := Label.new()
	label.text = text
	_style_label(label, color, font_size)
	return label


## Returns a LocalizedLabel showing a localization key's text, styled like
## make_label(). It updates itself when the language changes.
static func make_localized_label(
		key: StringName,
		color: Color,
		font_size: int = 0,
) -> LocalizedLabel:
	var label := LocalizedLabel.new()
	label.key = key
	_style_label(label, color, font_size)
	return label


## Returns the colour for a stat change: gain, loss, or neutral for 0.
static func color_for_change(amount: int, neutral: Color = COLOR_TEXT_DIM) -> Color:
	if amount > 0:
		return COLOR_GAIN
	if amount < 0:
		return COLOR_LOSS
	return neutral


static func _style_label(label: Label, color: Color, font_size: int) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override(&"font_color", color)
	if font_size > 0:
		label.add_theme_font_size_override(&"font_size", font_size)


## Draws a slot's square and border filling canvas's rect (a slot's own
## _draw()).
static func draw_slot_frame(
		canvas: CanvasItem,
		rect: Rect2,
		background: Color,
		border: Color,
) -> void:
	canvas.draw_rect(rect, background)
	canvas.draw_rect(rect.grow(-SLOT_BORDER_WIDTH * 0.5), border, false, SLOT_BORDER_WIDTH)


## Draws an icon centred in rect at ICON_SCALE, tinted by modulate. Does
## nothing for null.
static func draw_slot_icon(
		canvas: CanvasItem,
		rect: Rect2,
		icon: Texture2D,
		modulate: Color = Color.WHITE,
) -> void:
	if icon == null:
		return
	var icon_size := icon.get_size() * ICON_SCALE
	var icon_rect := Rect2((rect.position + (rect.size - icon_size) * 0.5).floor(), icon_size)
	canvas.draw_texture_rect(icon, icon_rect, false, modulate)


## Returns what follows the mouse while an icon is dragged: the icon at
## ICON_SCALE, centred on the mouse (Control.set_drag_preview()).
static func make_drag_preview(icon: Texture2D) -> Control:
	var preview := TextureRect.new()
	preview.texture = icon
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.size = icon.get_size() * ICON_SCALE
	preview.position = -preview.size * 0.5
	var holder := Control.new()
	holder.add_child(preview)
	return holder
