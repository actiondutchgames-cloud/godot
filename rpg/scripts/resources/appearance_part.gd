class_name AppearancePart
extends Resource
## One swappable layer of a character sprite (a hairstyle, a top, a pair of boots…).
##
## The texture is a 32×32 PNG drawn on the base character template with grey
## palette keys. Parts are stacked from the lowest draw_order to the highest.

enum Slot { BODY, HAIR, EYES, TOP, BOTTOMS, FOOTWEAR }

@export var id: StringName
@export var display_name: String
@export var slot: Slot
## Leave empty for a "none" option (e.g. no trousers); the baker skips it.
@export var texture: Texture2D
## Layering: lower numbers are drawn first (further back).
## Standard values: body 0, trousers 10, footwear 20, skirts 25, tops 30, eyes 40, hair 50.
@export var draw_order: int = 0
## Whether this part takes a colour. When false (e.g. "no trousers"), the
## character creator disables the colour picker for this slot.
@export var uses_palette: bool = true
