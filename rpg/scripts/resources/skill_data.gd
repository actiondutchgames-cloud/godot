class_name SkillData
extends Resource
## One skill a character can learn: its name, description, icon and tags.
## Each skill is a .tres in data/skills/, named by its id (kick.tres).
##
## A character's learned skills are kept by SkillsComponent; the skill book
## (SkillScreen, K) lists them and they can be put on the hotbar
## (HotbarComponent). What a skill does when used is not designed yet
## (TODO: Documentation/Skills.md → "Open questions"); for now using one
## plays its use_sound.

## Stable id, the same as the file's name: &"kick".
@export var id: StringName = &""
## Localization keys of the name and description (data/localization/
## skills.csv): &"skill.kick.name".
@export var name_key: StringName = &""
@export var description_key: StringName = &""
## 16×16 icon (assets/sprites/skills/skill_<id>.png).
@export var icon: Texture2D
## Tags for the activity log and class conditions (Documentation/Classes.md):
## &"melee", &"physical".
@export var tags: Array[StringName] = []
## Sound played where the character is when the skill is used (Sounds id,
## Documentation/Audio.md): &"sfx_skill_kick".
@export var use_sound: StringName = &""


## Returns the skill's name in the player's language.
func get_display_name() -> String:
	return LocalizationDB.localize(name_key)


## Returns the skill's description in the player's language.
func get_description() -> String:
	return LocalizationDB.localize(description_key)
