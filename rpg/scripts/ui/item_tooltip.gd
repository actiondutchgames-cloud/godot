class_name ItemTooltip
extends PanelContainer
## A multi-line card describing one item: its name, what kind of item it is,
## the stats it gives, its flavor text, and optionally what equipping it would
## change compared with the item worn now.
##
## Everything shown comes from the ItemData; this only lays it out. It's drawn
## in screen space (a CanvasLayer or the inventory screen), so text is sharp
## at its real size. It never takes the mouse.

## Placeholder look in the game's palette (ArtStyle.md). TODO: UI art is TBD.
const WIDTH: float = 240.0
const COLOR_BACKGROUND := Color(0.094, 0.094, 0.16, 0.96)
const COLOR_BORDER := Color("#5a5a80")
const COLOR_OUTLINE := Color("#23233d")
const COLOR_TITLE := Color("#fdf6e3")
const COLOR_HEADER := Color("#8a8aa8")
const COLOR_KIND := Color("#c3c9d6")
const COLOR_GAIN := Color("#7fd47f")
const COLOR_LOSS := Color("#e0605a")
const COLOR_NEUTRAL := Color("#8a8aa8")
const COLOR_FLAVOR := Color("#eac45c")
const COLOR_HINT := Color("#8a8aa8")
const COLOR_RULE := Color("#3a3a5c")
const FONT_SIZE_TITLE: int = 18
const FONT_SIZE_BODY: int = 14
const FONT_SIZE_SMALL: int = 12
const COMPARE_TITLE: String = "Equipping this instead changes:"
const NO_CHANGE_TEXT: String = "No stat changes"

var _lines: VBoxContainer


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(&"panel", make_style())
	_lines = VBoxContainer.new()
	_lines.mouse_filter = MOUSE_FILTER_IGNORE
	_lines.add_theme_constant_override(&"separation", 2)
	add_child(_lines)


## Returns the panel style shared by tooltips and prompts: a dark card with a
## light inner border and a navy outline.
static func make_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_BACKGROUND
	style.set_border_width_all(2)
	style.border_color = COLOR_BORDER
	style.shadow_color = COLOR_OUTLINE
	style.shadow_size = 2
	style.set_content_margin_all(10.0)
	style.content_margin_top = 8.0
	return style


## Fills the card with an item. compare_to, if given, is the item it would
## replace: a section lists the stat changes. header is a small tag above the
## name ("Equipped"); footer a hint at the bottom ("F  Pick up").
func show_item(
		item: ItemData,
		compare_to: ItemData = null,
		header: String = "",
		footer: String = "",
) -> void:
	_clear()
	if not header.is_empty():
		_add_line(header, COLOR_HEADER, FONT_SIZE_SMALL)
	_add_line(item.display_name, COLOR_TITLE, FONT_SIZE_TITLE)
	_add_line(item.get_type_name(), COLOR_KIND, FONT_SIZE_BODY)
	var has_stats := false
	for stat: Stats.Stat in Stats.NAMES:
		if item.stat_bonuses.has(stat):
			var amount := item.get_bonus(stat)
			_add_line(Stats.format_bonus(stat, amount), _color_for(amount), FONT_SIZE_BODY)
			has_stats = true
	if not item.description.is_empty():
		if has_stats:
			_add_rule()
		_add_line(item.description, COLOR_FLAVOR, FONT_SIZE_BODY)
	if compare_to != null and item.is_equippable():
		_add_comparison(item, compare_to)
	if not footer.is_empty():
		_add_rule()
		_add_line(footer, COLOR_HINT, FONT_SIZE_SMALL)
	reset_size()


## Fills the card with one line of text, for prompts like "F  Open".
func show_text(text: String) -> void:
	_clear()
	_add_line(text, COLOR_TITLE, FONT_SIZE_BODY, false)
	reset_size()


func _add_comparison(item: ItemData, compare_to: ItemData) -> void:
	_add_rule()
	_add_line(COMPARE_TITLE, COLOR_FLAVOR, FONT_SIZE_SMALL)
	var has_change := false
	for stat: Stats.Stat in Stats.NAMES:
		var change := item.get_bonus(stat) - compare_to.get_bonus(stat)
		if change == 0:
			continue
		_add_line(Stats.format_bonus(stat, change), _color_for(change), FONT_SIZE_BODY)
		has_change = true
	if not has_change:
		_add_line(NO_CHANGE_TEXT, COLOR_NEUTRAL, FONT_SIZE_BODY)


func _clear() -> void:
	for child: Node in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()


func _add_line(text: String, color: Color, font_size: int, is_wrapped: bool = true) -> void:
	var label := Label.new()
	label.text = text
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_font_size_override(&"font_size", font_size)
	if is_wrapped:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = WIDTH
	_lines.add_child(label)


func _add_rule() -> void:
	var rule := ColorRect.new()
	rule.color = COLOR_RULE
	rule.custom_minimum_size = Vector2(WIDTH, 2.0)
	rule.mouse_filter = MOUSE_FILTER_IGNORE
	var spacer := MarginContainer.new()
	spacer.mouse_filter = MOUSE_FILTER_IGNORE
	spacer.add_theme_constant_override(&"margin_top", 4)
	spacer.add_theme_constant_override(&"margin_bottom", 4)
	spacer.add_child(rule)
	_lines.add_child(spacer)


func _color_for(amount: int) -> Color:
	if amount > 0:
		return COLOR_GAIN
	if amount < 0:
		return COLOR_LOSS
	return COLOR_NEUTRAL
