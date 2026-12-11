class_name ItemTooltip
extends PanelContainer
## A multi-line card describing one item: its name, what kind of item it is,
## its damage or armor, the stats it gives (substats once the viewer has
## unlocked them), its flavor text, and optionally what equipping it would
## change compared with the item worn now.
##
## Everything shown comes from the ItemData; this only lays it out. It's drawn
## in screen space (a CanvasLayer or an item screen), so text is sharp
## at its real size. It never takes the mouse.

## Placeholder look in the game's palette (ArtStyle.md). TODO: UI art is TBD.
const WIDTH: float = 240.0
const COLOR_BACKGROUND := Color(0.094, 0.094, 0.16, 0.96)
const COLOR_BORDER := Color("#5a5a80")
const COLOR_OUTLINE := Color("#23233d")
## Prompts' text. An item's name takes its rarity's colour instead.
const COLOR_TITLE := UiStyle.COLOR_TEXT
const COLOR_HEADER := UiStyle.COLOR_TEXT_DIM
const COLOR_KIND := UiStyle.COLOR_TEXT_PALE
const COLOR_NEUTRAL := UiStyle.COLOR_TEXT_DIM
const COLOR_FLAVOR := UiStyle.COLOR_GOLD
const COLOR_HINT := UiStyle.COLOR_TEXT_DIM
const COLOR_RULE := Color("#3a3a5c")
const FONT_SIZE_TITLE: int = 18
const FONT_SIZE_BODY: int = 14
const FONT_SIZE_SMALL: int = 12
const COMPARE_TITLE: String = "Equipping this instead changes:"
const NO_CHANGE_TEXT: String = "No stat changes"
## Weapon and armor numbers, shown under the kind and in comparisons: the
## line's name and the ItemData property it reads.
const COMBAT_LINES: Dictionary[String, StringName] = {
	"Damage": &"damage",
	"Armor": &"armor",
}
const COLOR_COMBAT := UiStyle.COLOR_TEXT
## A container's line, e.g. "+5 bag slots".
const BAG_SLOTS_TEXT: String = "+%d bag slots"
const COLOR_BAG_SLOTS := UiStyle.COLOR_TEXT

## The character the card is shown to. Its unlocked attributes are listed as
## substats ("+1 Dexterity"); the rest as attributes ("+1 Physical"). Null:
## attributes only.
var stats: StatsComponent = null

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
	_add_line(item.display_name, Rarity.COLORS[item.rarity], FONT_SIZE_TITLE)
	var kind := "%s %s" % [Rarity.NAMES[item.rarity], item.get_type_name()]
	_add_line(kind, COLOR_KIND, FONT_SIZE_BODY)
	var has_stats := false
	for line_name: String in COMBAT_LINES:
		var value := _get_combat_value(item, line_name)
		if value > 0:
			_add_line("%d %s" % [value, line_name], COLOR_COMBAT, FONT_SIZE_BODY)
			has_stats = true
	for stat: Stats.Stat in Stats.NAMES:
		if not item.lists_bonus(stat):
			continue
		has_stats = true
		if not _is_unlocked(stat):
			_add_bonus_line(Stats.NAMES[stat], item.get_bonus(stat))
			continue
		for substat: Stats.Substat in Stats.SUBSTATS[stat]:
			if item.substat_bonuses.has(substat):
				_add_bonus_line(Stats.SUBSTAT_NAMES[substat], item.get_substat_bonus(substat))
	if item.is_container():
		_add_line(BAG_SLOTS_TEXT % item.get_bag_slots(), COLOR_BAG_SLOTS, FONT_SIZE_BODY)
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
	for line_name: String in COMBAT_LINES:
		var change := _get_combat_value(item, line_name) - _get_combat_value(compare_to, line_name)
		has_change = _add_change_line(line_name, change) or has_change
	for stat: Stats.Stat in Stats.NAMES:
		if not _is_unlocked(stat):
			var change := item.get_bonus(stat) - compare_to.get_bonus(stat)
			has_change = _add_change_line(Stats.NAMES[stat], change) or has_change
			continue
		for substat: Stats.Substat in Stats.SUBSTATS[stat]:
			var change := item.get_substat_bonus(substat) - compare_to.get_substat_bonus(substat)
			has_change = _add_change_line(Stats.SUBSTAT_NAMES[substat], change) or has_change
	if not has_change:
		_add_line(NO_CHANGE_TEXT, COLOR_NEUTRAL, FONT_SIZE_BODY)


func _clear() -> void:
	NodeUtils.free_children(_lines)


## Returns an item's value for one of COMBAT_LINES.
func _get_combat_value(item: ItemData, line_name: String) -> int:
	var value: int = item.get(COMBAT_LINES[line_name])
	return value


## Returns true if the character's substats for an attribute are unlocked,
## so the card lists them instead of the attribute.
func _is_unlocked(stat: Stats.Stat) -> bool:
	return stats != null and stats.is_unlocked(stat)


## Adds a line like "+1 Physical" or "+1 Dexterity", green for a gain and red
## for a loss.
func _add_bonus_line(stat_name: String, amount: int) -> void:
	var color := UiStyle.color_for_change(amount)
	_add_line(Stats.format_bonus(stat_name, amount), color, FONT_SIZE_BODY)


## Adds a comparison line for a change, unless it's 0. Returns true if added.
func _add_change_line(stat_name: String, change: int) -> bool:
	if change == 0:
		return false
	_add_bonus_line(stat_name, change)
	return true


func _add_line(text: String, color: Color, font_size: int, is_wrapped: bool = true) -> void:
	var label := UiStyle.make_label(text, color, font_size)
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

