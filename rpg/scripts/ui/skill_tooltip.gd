class_name SkillTooltip
extends PanelContainer
## A card describing one skill: its name, where it came from, its
## description and a hint ("Drag to the hotbar"). Shown by the skill book and
## the hotbar. Looks like the item tooltips (ItemTooltip.make_style()).
##
## Text is filled in the player's language each time it's shown. It never
## takes the mouse.

## Placeholder look. TODO: UI art is TBD (ArtStyle.md).
const WIDTH: float = ItemTooltip.WIDTH
const COLOR_TITLE := UiStyle.COLOR_GOLD
const COLOR_SOURCE := UiStyle.COLOR_TEXT_DIM
const COLOR_DESCRIPTION := UiStyle.COLOR_TEXT
const COLOR_HINT := UiStyle.COLOR_TEXT_DIM
const FONT_SIZE_TITLE: int = ItemTooltip.FONT_SIZE_TITLE
const FONT_SIZE_BODY: int = ItemTooltip.FONT_SIZE_BODY
const FONT_SIZE_SMALL: int = ItemTooltip.FONT_SIZE_SMALL
## Gap between the card and what it's placed next to, in pixels.
const GAP: float = ItemTooltipGroup.GAP

var _title: Label
var _source: Label
var _description: Label
var _hint: Label


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(&"panel", ItemTooltip.make_style())
	var lines := VBoxContainer.new()
	lines.mouse_filter = MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override(&"separation", 2)
	_title = UiStyle.make_label("", COLOR_TITLE, FONT_SIZE_TITLE)
	_source = UiStyle.make_label("", COLOR_SOURCE, FONT_SIZE_SMALL)
	_description = _make_wrapped_label(COLOR_DESCRIPTION, FONT_SIZE_BODY)
	_hint = _make_wrapped_label(COLOR_HINT, FONT_SIZE_SMALL)
	for label: Label in [_title, _source, _description, _hint]:
		lines.add_child(label)
	add_child(lines)


## Fills the card with a skill. source and hint are shown as given (already
## in the player's language); empty hides them.
func show_skill(skill: SkillData, source: String = "", hint: String = "") -> void:
	_title.text = skill.get_display_name()
	_set_line(_source, source)
	_set_line(_description, skill.get_description())
	_set_line(_hint, hint)
	reset_size()
	show()


## Places the card right of rect (left if there's no room), kept inside
## bounds. All in the parent's space.
func place_beside(rect: Rect2, bounds: Rect2) -> void:
	position = ShapeUtils.place_beside(rect, get_combined_minimum_size(), bounds, GAP)


## Places the card centred above point, kept inside bounds.
func place_above(point: Vector2, bounds: Rect2) -> void:
	position = ShapeUtils.place_above(point, get_combined_minimum_size(), bounds, GAP)


func _set_line(label: Label, text: String) -> void:
	label.text = text
	label.visible = not text.is_empty()


func _make_wrapped_label(color: Color, font_size: int) -> Label:
	var label := UiStyle.make_label("", color, font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = WIDTH
	return label
