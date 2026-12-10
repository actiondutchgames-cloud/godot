class_name CharacterAppearance
extends Resource
## A player's chosen look, stored as option ids so it's easy to save and load.
##
## Each id refers to an entry in CharacterOptions. Turn it into a texture with
## CharacterSpriteBaker.bake(appearance, options).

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
