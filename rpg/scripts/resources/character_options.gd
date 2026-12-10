class_name CharacterOptions
extends Resource
## Every part and colour a player can choose in character customization.
##
## Lives in data/characters/character_options.tres. To add an option, add a
## part or palette to the matching list; nothing else needs to change.

## Each choice in a CharacterAppearance -> the list here it picks from.
const APPEARANCE_LISTS: Dictionary[StringName, StringName] = {
	&"hair": &"hair_styles",
	&"hair_color": &"hair_colors",
	&"eyes": &"eye_styles",
	&"skin": &"skin_tones",
	&"top": &"tops",
	&"top_color": &"cloth_colors",
	&"bottoms": &"bottoms",
	&"bottoms_color": &"cloth_colors",
	&"footwear": &"footwear",
	&"footwear_color": &"leather_colors",
}

@export var body: AppearancePart

@export_group("Parts")
@export var hair_styles: Array[AppearancePart] = []
@export var eye_styles: Array[AppearancePart] = []
@export var tops: Array[AppearancePart] = []
@export var bottoms: Array[AppearancePart] = []
@export var footwear: Array[AppearancePart] = []

@export_group("Colours")
@export var hair_colors: Array[SpritePalette] = []
@export var skin_tones: Array[SpritePalette] = []
## Used for tops and bottoms.
@export var cloth_colors: Array[SpritePalette] = []
## Used for footwear.
@export var leather_colors: Array[SpritePalette] = []


## Returns the part with the given id, or null if there isn't one.
static func find_part(list: Array[AppearancePart], part_id: StringName) -> AppearancePart:
	return _find_by_id(list, part_id) as AppearancePart


## Returns the palette with the given id, or null if there isn't one.
static func find_palette(list: Array[SpritePalette], palette_id: StringName) -> SpritePalette:
	return _find_by_id(list, palette_id) as SpritePalette


## Gives every choice of an appearance a random option from its list
## (APPEARANCE_LISTS). Choices whose list is empty are left as they are.
func randomize_appearance(appearance: CharacterAppearance) -> void:
	for property: StringName in APPEARANCE_LISTS:
		var list: Array = get(APPEARANCE_LISTS[property])
		if not list.is_empty():
			appearance.set(property, list.pick_random().id)


## Returns the entry of list (parts or palettes) with the given id, or null.
static func _find_by_id(list: Array, option_id: StringName) -> Resource:
	for option: Resource in list:
		if option.get(&"id") == option_id:
			return option
	return null
