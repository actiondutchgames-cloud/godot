class_name AppearancePart
extends Resource
## One swappable layer of a character sprite (a hairstyle, a top, a pair of boots…).
##
## The texture is a part sheet (CharacterSheet layout) drawn on the base
## character template with grey palette keys. Worn equipment is drawn the same
## way, in fixed colours (EquipmentLook builds those parts from ItemData).
## Parts are stacked from the lowest draw_order to the highest.

enum Slot { BODY, HAIR, EYES, TOP, BOTTOMS, FOOTWEAR }

@export var id: StringName
@export var display_name: String
@export var slot: Slot
## Leave empty for a "none" option (e.g. no trousers); the baker skips it.
@export var texture: Texture2D
## Layering: lower numbers are drawn first (further back).
## Standard values: body 0, trousers 10, footwear 20, skirts 25, tops 30, eyes 40, hair 50.
## Worn equipment goes between them (EquipmentLook.DRAW_ORDERS).
@export var draw_order: int = 0
## Whether this part takes a colour. When false (e.g. "no trousers"), the
## character creator disables the colour picker for this slot.
@export var uses_palette: bool = true
## Whether the texture has pure magenta pixels (CharacterSpriteBaker.KEY_CLEAR)
## that erase what the parts under it drew, like a cap hiding hair that would
## stick out over it. Only parts with this set are checked, to keep baking
## fast.
@export var has_clear_pixels: bool = false
