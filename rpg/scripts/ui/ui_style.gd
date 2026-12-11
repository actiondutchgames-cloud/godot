class_name UiStyle
extends RefCounted
## The game's shared placeholder UI look: text colours, and helpers that make
## labels in it. Used by the inventory screen, item slots and tooltips, so a
## colour or font size is set in one place.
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
