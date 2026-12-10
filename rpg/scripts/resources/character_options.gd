class_name CharacterOptions
extends Resource
## Every part and colour a player can choose in character customization.
##
## Lives in data/characters/character_options.tres. To add an option, add a
## part or palette to the matching list; nothing else needs to change.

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
	for part: AppearancePart in list:
		if part.id == part_id:
			return part
	return null


## Returns the palette with the given id, or null if there isn't one.
static func find_palette(list: Array[SpritePalette], palette_id: StringName) -> SpritePalette:
	for palette: SpritePalette in list:
		if palette.id == palette_id:
			return palette
	return null
