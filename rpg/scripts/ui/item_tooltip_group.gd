class_name ItemTooltipGroup
extends HBoxContainer
## An item's tooltip, with the tooltip of the item it would replace beside it
## (tagged "Equipped") when there is one. Used by the item screens and by the
## prompt over items on the ground.
##
## The caller decides where it goes: place_beside() puts it next to a rect,
## place_above() over a point; both keep it on screen.

## Localization key of the tag over the worn item's card.
const EQUIPPED_HEADER_KEY: StringName = &"ui.tooltip.equipped"
## Gap between the group and what it's placed next to, in pixels.
const GAP: float = 8.0

## The character the cards are shown to: decides whether they list
## attributes or unlocked substats (ItemTooltip.stats).
var stats: StatsComponent:
	set(value):
		stats = value
		_equipped.stats = value
		_hovered.stats = value

var _equipped: ItemTooltip
var _hovered: ItemTooltip


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 6)
	_equipped = ItemTooltip.new()
	_equipped.size_flags_vertical = SIZE_SHRINK_BEGIN
	_hovered = ItemTooltip.new()
	_hovered.size_flags_vertical = SIZE_SHRINK_BEGIN
	add_child(_equipped)
	add_child(_hovered)


## Shows item, and equipped (if not null) beside it for comparison. footer is
## a hint under the item, e.g. "Right-click to equip", already in the
## player's language.
func show_items(item: ItemData, equipped: ItemData = null, footer: String = "") -> void:
	_hovered.show_item(item, equipped, "", footer)
	_equipped.visible = equipped != null
	if equipped != null:
		_equipped.show_item(equipped, null, LocalizationDB.localize(EQUIPPED_HEADER_KEY))
	reset_size()
	show()


## Places the group to the right of rect, or to its left if there's no room,
## top-aligned with it and kept inside bounds. All in the parent's space.
func place_beside(rect: Rect2, bounds: Rect2) -> void:
	var group_size := get_combined_minimum_size()
	var x := rect.end.x + GAP
	if x + group_size.x > bounds.end.x:
		x = rect.position.x - GAP - group_size.x
	position = ShapeUtils.keep_inside(Vector2(x, rect.position.y), group_size, bounds)


## Places the group centred above point, kept inside bounds.
func place_above(point: Vector2, bounds: Rect2) -> void:
	var group_size := get_combined_minimum_size()
	var top_left := point - Vector2(group_size.x * 0.5, group_size.y + GAP)
	position = ShapeUtils.keep_inside(top_left, group_size, bounds)
