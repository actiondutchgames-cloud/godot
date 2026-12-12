class_name GroundShadow
extends CharacterComponent
## Component: a soft shadow under a GridCharacter's feet.
##
## The shadow is a Sprite2D added as the character's first child, so it draws
## under the sprite and sorts with the character. With an elevation_view it
## sits on the raised ground the character stands on and stays down while the
## sprite hops off a ledge, getting a little smaller the higher the hop.
## Art: assets/sprites/effects/fx_ground_shadow.png (Documentation/CharacterArt.md
## → "Ground shadow and dust").

const TEXTURE: Texture2D = preload("res://assets/sprites/effects/fx_ground_shadow.png")
## Smallest the shadow gets during a hop, as a fraction of its size.
const MIN_HOP_SCALE: float = 0.5

## Optional. Draws the character at its height; the shadow follows the ground
## it draws, without the hop. Set in the scene, like character.
@export var elevation_view: ElevationView
## Shadow scale lost per pixel of hop: 0.03 makes it 18% smaller at a 6 px hop.
@export var shrink_per_pixel: float = 0.03

var _shadow: Sprite2D = null


func _ready() -> void:
	super()
	if not has_character():
		return
	# Deferred: the character is still setting up its children while this
	# component is ready, so a child can't be added to it yet.
	_build.call_deferred()


func _process(_delta: float) -> void:
	_update()


## Adds the shadow as the character's first child, so it draws under the sprite.
func _build() -> void:
	_shadow = Sprite2D.new()
	_shadow.name = "GroundShadow"
	_shadow.texture = TEXTURE
	character.add_child(_shadow)
	character.move_child(_shadow, 0)
	_update()


## Keeps the shadow at the feet, on the ground the character is drawn on.
func _update() -> void:
	if _shadow == null:
		return
	var ground: float = 0.0
	var hop: float = 0.0
	if elevation_view != null:
		ground = elevation_view.get_ground_offset()
		hop = elevation_view.hop_offset
	_shadow.position = Vector2(0.0, character.feet_offset + ground)
	var sprite_scale: Vector2 = character.sprite.scale if character.sprite != null else Vector2.ONE
	_shadow.scale = sprite_scale * maxf(MIN_HOP_SCALE, 1.0 - hop * shrink_per_pixel)
