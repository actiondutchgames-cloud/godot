class_name TreeProp
extends Node2D
## A tree standing in the world: a trunk you bump into and a crown that
## characters walk behind.
##
## It y-sorts with characters by its trunk base, like every sorted piece of
## the map (Documentation/World.md → "Draw order"): the node sits feet_offset
## above the point where the trunk meets the ground, the same way a character
## sits above its feet. So a character south of the trunk draws in front of
## the whole tree, and one north of it is hidden behind the crown. Only the
## trunk is solid (get_solids()); the crown overhangs the cells around it.
##
## The art is one frame of trees.png per variant (tools/sprite_gen/build_tiles.py),
## with its shadow drawn on the ground under everything that stands.

enum Variant { LEAFY, PINE }

## Size of one frame of the tree sheet, in pixels.
const FRAME_SIZE := Vector2(64, 80)
## The row of a frame where the trunk meets the ground: its lowest pixels are
## on the row above.
const TRUNK_BASE_ROW: float = 77.0
## Width and depth of each variant's solid trunk, in pixels, centred on the
## trunk base. A little narrower than the drawn trunk, so characters can get
## close.
const TRUNK_SIZES: Dictionary[Variant, Vector2] = {
	Variant.LEAFY: Vector2(10.0, 6.0),
	Variant.PINE: Vector2(6.0, 5.0),
}
## Shadow z_index relative to the tree: under every standing thing (0) but
## over the floor and the grid lines (GymMap.FLOOR_Z_INDEX + 1).
const SHADOW_Z_INDEX: int = -1

@export var variant: Variant = Variant.LEAFY
## How far below this node the trunk meets the ground, in pixels: the same as a
## character's feet offset, so the two sort against each other correctly.
@export var feet_offset: float = 14.0

## The solids, worked out the first time they're asked for. A tree never
## moves, so they never change.
var _solids: Array[Rect2] = []

## The tree's picture. Stays at this node's origin (its sort point), which the
## see-through shader reads, so only its offset moves the art.
@onready var sprite: Sprite2D = $Sprite
@onready var _shadow: Sprite2D = $Shadow


func _ready() -> void:
	var ground := Vector2(0.0, feet_offset)
	sprite.centered = false
	sprite.frame = variant
	sprite.offset = ground - Vector2(FRAME_SIZE.x * 0.5, TRUNK_BASE_ROW)
	_shadow.z_index = SHADOW_Z_INDEX
	_shadow.offset = ground


## Returns the trunk as a solid rectangle, in the parent's space, on the ground
## where it's drawn. Don't change the returned array: it's shared.
func get_solids() -> Array[Rect2]:
	if _solids.is_empty():
		var trunk: Vector2 = TRUNK_SIZES[variant]
		var base := position + Vector2(0.0, feet_offset)
		_solids.append(Rect2(base - trunk * 0.5, trunk))
	return _solids
