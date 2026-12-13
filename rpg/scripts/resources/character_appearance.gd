class_name CharacterAppearance
extends Resource
## A player's chosen look, stored as option ids so it's easy to save and load.
##
## Each id refers to an entry in CharacterOptions. Turn it into a texture with
## CharacterSpriteBaker.bake(appearance, options).

## Every field below, for to_dictionary() and set_from_dictionary().
const FIELDS: Array[StringName] = [
	&"hair",
	&"hair_color",
	&"eyes",
	&"skin",
	&"top",
	&"top_color",
	&"bottoms",
	&"bottoms_color",
	&"footwear",
	&"footwear_color",
]

@export_group("Hair")
@export var hair: StringName
@export var hair_color: StringName

@export_group("Face")
@export var eyes: StringName
@export var skin: StringName

@export_group("Outfit")
@export var top: StringName
@export var top_color: StringName
@export var bottoms: StringName
@export var bottoms_color: StringName
@export var footwear: StringName
@export var footwear_color: StringName


## Returns the look as field name -> option id (as Strings), to send over the
## network or save.
func to_dictionary() -> Dictionary[String, String]:
	var fields: Dictionary[String, String] = {}
	for field: StringName in FIELDS:
		fields[String(field)] = String(get(field))
	return fields


## Sets the fields found in a to_dictionary() result. Fields that are missing
## or not text are left as they are; ids that aren't options are skipped
## when the look is baked (CharacterSpriteBaker), so data from the network
## can't break it.
func set_from_dictionary(fields: Dictionary) -> void:
	for field: StringName in FIELDS:
		var value: Variant = fields.get(String(field))
		if value is String or value is StringName:
			set(field, StringName(value))
