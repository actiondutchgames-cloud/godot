class_name SkillEntry
extends HBoxContainer
## One spot on a skill book page: the skill's icon (a SkillSlot that can be
## dragged to the hotbar), its name and, under it, where it came from. Built
## once by SkillScreen and refilled when the page changes; an empty spot
## keeps its size so the page never changes shape.

## Placeholder look. TODO: UI art is TBD (ArtStyle.md).
const ENTRY_SIZE := Vector2(196.0, 48.0)
const COLOR_NAME := UiStyle.COLOR_GOLD
const COLOR_SOURCE := UiStyle.COLOR_TEXT_DIM
const FONT_SIZE_NAME: int = 15
const FONT_SIZE_SOURCE: int = 12

## The icon; SkillScreen connects to its signals.
var slot: SkillSlot

var _name: Label
var _source: Label


func _init() -> void:
	custom_minimum_size = ENTRY_SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 8)
	slot = SkillSlot.new()
	slot.kind = SkillSlot.Kind.BOOK
	slot.size_flags_vertical = SIZE_SHRINK_CENTER
	var text := VBoxContainer.new()
	text.mouse_filter = MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override(&"separation", 0)
	_name = UiStyle.make_label("", COLOR_NAME, FONT_SIZE_NAME)
	_source = UiStyle.make_label("", COLOR_SOURCE, FONT_SIZE_SOURCE)
	for label: Label in [_name, _source]:
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.add_child(label)
	add_child(slot)
	add_child(text)


## Shows a skill and where it came from (in the player's language), or
## nothing for null. The spot keeps its size either way.
func show_skill(skill: SkillData, source: String) -> void:
	slot.skill = skill
	slot.visible = skill != null
	_name.text = skill.get_display_name() if skill != null else ""
	_source.text = source if skill != null else ""
