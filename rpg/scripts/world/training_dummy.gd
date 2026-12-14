class_name TrainingDummy
extends Node2D
## A straw training dummy on a wooden post: something to walk up to and
## engage, and to right-click and auto attack, for trying out combat
## (Documentation/Combat.md).
##
## It stands like a tree (TreeProp): the node sits feet_offset above the point
## where the post meets the ground, so it y-sorts with characters by its base.
## Only the post's foot is solid (get_solids()). The level hooks it up: in the
## Gym, the Combat mechanic makes it one of the player's combat targets and
## the map makes its foot solid and casts its shadow.
##
## The art is prop_training_dummy.png (tools/sprite_gen/build_training_dummy.py).
## It has health (Health) and can be targeted (Targetable, with a Marker for
## the selection ring and health bar). A hit flashes it, rocks it on its post
## and thumps; it never dies: when its health runs out it's full again. Every
## game shows hits the same way, from its HealthComponent's damaged signal.

## Size of the art, in pixels.
const FRAME_SIZE := Vector2(32, 48)
## The row of the art where the post meets the ground: its lowest pixels are
## on the row above.
const BASE_ROW: float = 46.0
## Width and depth of the solid foot, in pixels, centred on the base. A little
## narrower than the drawn stand, so characters can get close.
const FOOT_SIZE := Vector2(8.0, 5.0)
## A hit: how bright the flash starts (1 is normal) and how long it fades,
## how far the dummy rocks (skew, radians) and how long it takes to settle.
const HIT_FLASH: float = 2.2
const HIT_FLASH_TIME: float = 0.15
const HIT_ROCK: float = 0.3
const HIT_ROCK_TIME: float = 0.5
const HIT_SOUND: StringName = &"sfx_hit_straw"

## How far below this node the post meets the ground, in pixels: the same as a
## character's feet offset, so the two sort against each other correctly.
@export var feet_offset: float = 14.0

var _hit_tween: Tween

@onready var sprite: Sprite2D = $Sprite
@onready var health: HealthComponent = $Health


func _ready() -> void:
	sprite.centered = false
	# The sprite's origin is the base, so rocking it (skew) keeps the foot
	# planted.
	sprite.position = Vector2(0.0, feet_offset)
	sprite.offset = -Vector2(FRAME_SIZE.x * 0.5, BASE_ROW)
	health.damaged.connect(_on_health_damaged)
	health.depleted.connect(health.refill)


## Returns the point where the post meets the ground, in the parent's space.
func get_base() -> Vector2:
	return position + Vector2(0.0, feet_offset)


## Returns the solid foot, in the parent's space.
func get_solids() -> Array[Rect2]:
	return [Rect2(get_base() - FOOT_SIZE * 0.5, FOOT_SIZE)]


## Returns the dummy's shadow for a ShadowLayer in the parent's space: its
## silhouette, laid down from the base. Call once the dummy is placed.
func get_shadow_caster() -> SpriteShadowCaster:
	var art_offset := -Vector2(FRAME_SIZE.x * 0.5, BASE_ROW)
	var region := Rect2(Vector2.ZERO, FRAME_SIZE)
	return SpriteShadowCaster.new(sprite.texture, region, get_base(), art_offset)


func _on_health_damaged(_amount: int) -> void:
	Sounds.play_at(HIT_SOUND, global_position)
	if _hit_tween != null:
		_hit_tween.kill()
	sprite.modulate = Color(HIT_FLASH, HIT_FLASH, HIT_FLASH)
	sprite.skew = HIT_ROCK
	_hit_tween = create_tween().set_parallel()
	_hit_tween.tween_property(sprite, ^"modulate", Color.WHITE, HIT_FLASH_TIME)
	_hit_tween.tween_property(sprite, ^"skew", 0.0, HIT_ROCK_TIME).set_trans(
			Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
