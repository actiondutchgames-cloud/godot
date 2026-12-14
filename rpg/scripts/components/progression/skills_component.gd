class_name SkillsComponent
extends Node
## Component: the skills a character has learned, in the order they were
## learned, and where each came from (shown in the skill book: "Starting
## skill", later "Learned from: Swordsman"). It doesn't care what granted a
## skill; classes, weapon use and quests each call learn()
## (Documentation/Classes.md → "Skills").
##
## TODO: not saved or sent over the network yet. Every character starts with
## starting_skills.

## Emitted when a new skill is learned.
signal learned(skill: SkillData)

## Where starting skills come from (localization key of the source line).
const STARTING_SOURCE_KEY: StringName = &"skill_source.starting"

## Skills the character knows from the start. TODO: placeholder until
## classes grant skills (Classes.md).
@export var starting_skills: Array[SkillData] = []

var _skills: Array[SkillData] = []
## Skill -> the localization key of where it came from. Also the set of
## learned skills, for has().
var _sources: Dictionary[SkillData, StringName] = {}


func _ready() -> void:
	for skill: SkillData in starting_skills:
		learn(skill, STARTING_SOURCE_KEY)


## Returns the entity's SkillsComponent (a direct child), or null.
static func find_on(entity: Node) -> SkillsComponent:
	return NodeUtils.find_child_of_type(entity, SkillsComponent) as SkillsComponent


## Learns a skill. source_key names where it came from (a localization key).
## Returns false for null or a skill already known.
func learn(skill: SkillData, source_key: StringName) -> bool:
	if skill == null or has(skill):
		return false
	_skills.append(skill)
	_sources[skill] = source_key
	learned.emit(skill)
	return true


## Returns true if the skill has been learned.
func has(skill: SkillData) -> bool:
	return _sources.has(skill)


## Returns how many skills have been learned.
func get_count() -> int:
	return _skills.size()


## Returns the skill learned index-th (from 0), or null past the end.
func get_skill(index: int) -> SkillData:
	return _skills[index] if index >= 0 and index < _skills.size() else null


## Returns the localization key of where a skill came from, or &"" if it
## isn't known.
func get_source_key(skill: SkillData) -> StringName:
	return _sources.get(skill, &"")
