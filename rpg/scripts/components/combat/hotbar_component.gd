class_name HotbarComponent
extends Node
## Component: what's on a character's hotbar (action bar), one learned skill
## or nothing per slot. The Hotbar UI shows it; skills are dragged onto it
## from the skill book, moved between slots, and dragged off to clear a slot.
##
## Using a slot (clicking it) emits used. What a skill then does isn't
## designed yet (TODO: Documentation/Skills.md → "Open questions"). Keys
## are read by whoever owns the bar (the Gym's Hud mechanic: 1–9, 0, -, =).
##
## TODO: not saved yet; the bar starts empty.

## Emitted when a slot's skill changes.
signal changed(index: int)
## Emitted when a slot holding a skill is used.
signal used(skill: SkillData)

## How many slots the bar has. TODO: placeholder (owner to decide).
@export var slot_count: int = 12
## The character's learned skills: only those can go on the bar.
@export var skills: SkillsComponent

var _slots: Array[SkillData] = []


func _ready() -> void:
	_slots.resize(slot_count)


## Returns the entity's HotbarComponent (a direct child), or null.
static func find_on(entity: Node) -> HotbarComponent:
	return NodeUtils.find_child_of_type(entity, HotbarComponent) as HotbarComponent


## Returns the skill in a slot, or null (empty, or no such slot).
func get_slot(index: int) -> SkillData:
	return _slots[index] if _is_slot(index) else null


## Returns true if a skill may go on the bar: it's null (clearing a slot) or
## the character has learned it.
func can_hold(skill: SkillData) -> bool:
	return skill == null or skills == null or skills.has(skill)


## Puts a skill in a slot (null clears it). The same skill may sit in several
## slots. Returns false, changing nothing, for a bad slot or a skill the
## character doesn't know.
func set_slot(index: int, skill: SkillData) -> bool:
	if not _is_slot(index) or not can_hold(skill):
		return false
	if _slots[index] == skill:
		return true
	_slots[index] = skill
	changed.emit(index)
	return true


## Swaps two slots' skills.
func swap(first: int, second: int) -> void:
	if not _is_slot(first) or not _is_slot(second) or first == second:
		return
	var skill := _slots[first]
	_slots[first] = _slots[second]
	_slots[second] = skill
	changed.emit(first)
	changed.emit(second)


## Uses the skill in a slot. Does nothing for an empty slot.
func use(index: int) -> void:
	var skill := get_slot(index)
	if skill != null:
		used.emit(skill)


func _is_slot(index: int) -> bool:
	return index >= 0 and index < _slots.size()
