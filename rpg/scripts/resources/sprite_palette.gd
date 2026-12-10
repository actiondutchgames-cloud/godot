class_name SpritePalette
extends Resource
## A colour ramp used to recolour grey-keyed character parts.
##
## Parts are drawn with four grey "key" shades. When a part is baked, each key
## is replaced by the matching colour here. See Documentation/ArtStyle.md.

@export var id: StringName
@export var display_name: String
## Replaces grey key 200 (main colour).
@export var base: Color
## Replaces grey key 120 (shadow on the right-hand edge).
@export var shadow: Color
## Replaces grey key 240 (hair shine, cheeks, boot cuffs).
@export var accent: Color
## Replaces grey key 60 (small details such as the mouth).
@export var detail: Color
