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
## The art is one row of prop_trees_rustle.png per variant: the tree of
## prop_trees.png (tools/sprite_gen/build_tiles.py), then its leaves rustling
## (tools/sprite_gen/build_tree_rustle.py). Its shadow moves with the sun: the
## level's ShadowLayer draws it from get_shadow_caster()
## (Documentation/DayNight.md).
##
## Wind (Documentation/Weather.md → "Wind"): in calm weather, now and then a
## small wave runs through the leaves (the left side stays still), each tree
## at its own random times so they don't move together. When the wind gusts
## (Wind.gusts, in rain) the leaves stop and the whole crown sways from side
## to side without stopping, the trunk base staying put. Wind.speed (faster in
## rain) runs it all faster. The shadow doesn't move.

enum Variant { LEAFY, PINE }

## Size of one frame of the tree sheet, in pixels.
const FRAME_SIZE := Vector2(64, 80)
## Frames in each variant's row of the sheet: the still tree, then a small
## wave running through the crown from left to right.
const RUSTLE_FRAMES: int = 7
## How much each tree's sway period may differ from sway_period (0.15: up to
## 15% either way).
const SWAY_PERIOD_SPREAD: float = 0.15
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

@export var variant: Variant = Variant.LEAFY
## How far below this node the trunk meets the ground, in pixels: the same as a
## character's feet offset, so the two sort against each other correctly.
@export var feet_offset: float = 14.0

@export_group("Leaves")
## Seconds each rustle frame shows, at normal wind.
@export var rustle_frame_time: float = 0.1
## How many times the rustle plays in a row: a random whole number between
## these.
@export var min_rustles: int = 1
@export var max_rustles: int = 2
## Seconds of stillness between rustles, at normal wind: a random time between
## these.
@export var min_rustle_rest: float = 3.0
@export var max_rustle_rest: float = 9.0

@export_group("Sway")
## How far the top of the crown leans at most at full Wind.gusts, in pixels.
## The lean shrinks to nothing at the trunk base. Calm wind: no lean.
@export var sway_distance: float = 1.5
## Seconds for one sway there and back, at normal wind. Each tree's is a
## little different (SWAY_PERIOD_SPREAD), so they drift out of step.
@export var sway_period: float = 1.8
## Seconds for the sway to swell and ease once, at normal wind: it never
## stops, but it isn't always as wide.
@export var swell_period: float = 7.0

## The solids, worked out the first time they're asked for. A tree never
## moves, so they never change.
var _solids: Array[Rect2] = []
## Seconds of stillness left before the leaves rustle (at normal wind).
var _rustle_rest_left: float = 0.0
## How far through the rustle it is, in frames: 0 at the start,
## _rustle_frame_count at the end. Negative while still.
var _rustle_progress: float = -1.0
var _rustle_frame_count: int = 0
## How far through its sway and its swell the tree is (0 to 1), and how much
## longer than sway_period its own sway takes.
var _sway_phase: float = 0.0
var _swell_phase: float = 0.0
var _sway_period_scale: float = 1.0
var _random := RandomNumberGenerator.new()

## The tree's picture. Stays at this node's origin (its sort point), which the
## see-through shader reads, so only its offset moves the art (and a sway
## nudges it sideways, never up or down).
@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	var ground := Vector2(0.0, feet_offset)
	sprite.centered = false
	sprite.offset = ground - Vector2(FRAME_SIZE.x * 0.5, TRUNK_BASE_ROW)
	_show_rustle_frame(0)
	_random.randomize()
	# Start somewhere in a rest, so trees placed together don't move together.
	_rustle_rest_left = _random.randf_range(0.0, maxf(max_rustle_rest, min_rustle_rest))
	_sway_phase = _random.randf()
	_swell_phase = _random.randf()
	_sway_period_scale = 1.0 + _random.randf_range(-SWAY_PERIOD_SPREAD, SWAY_PERIOD_SPREAD)


func _process(delta: float) -> void:
	var step: float = delta * Wind.speed
	if step <= 0.0:
		return
	_update_rustle(step)
	_update_sway(step)


## Plays the leaves' rustle now and then, only in calm wind: in gusts the
## whole tree sways instead (a rustle under way stops at once).
func _update_rustle(step: float) -> void:
	if Wind.gusts > 0.0:
		_rustle_progress = -1.0
		_show_rustle_frame(0)
		return
	if _rustle_progress < 0.0:
		_rustle_rest_left -= step
		if _rustle_rest_left <= 0.0:
			_rustle_progress = 0.0
			var rustles: int = maxi(_random.randi_range(min_rustles, maxi(max_rustles, min_rustles)), 1)
			# Each rustle shows the moving frames (all but the still one).
			_rustle_frame_count = rustles * (RUSTLE_FRAMES - 1)
		return
	_rustle_progress += step / maxf(rustle_frame_time, 0.01)
	if _rustle_progress >= _rustle_frame_count:
		_rustle_progress = -1.0
		_rustle_rest_left = _random.randf_range(min_rustle_rest, maxf(max_rustle_rest, min_rustle_rest))
		_show_rustle_frame(0)
		return
	_show_rustle_frame(1 + int(_rustle_progress) % (RUSTLE_FRAMES - 1))


## Shows a frame of this variant's row (0: still).
func _show_rustle_frame(index: int) -> void:
	var frame: int = variant * RUSTLE_FRAMES + index
	if sprite.frame != frame:
		sprite.frame = frame


## Sways the whole crown back and forth without stopping while the wind
## gusts, as wide as Wind.gusts allows; in calm wind it stands straight.
func _update_sway(step: float) -> void:
	_sway_phase = fmod(_sway_phase + step / maxf(sway_period * _sway_period_scale, 0.01), 1.0)
	_swell_phase = fmod(_swell_phase + step / maxf(swell_period, 0.01), 1.0)
	if Wind.gusts <= 0.0:
		if sprite.skew != 0.0:
			_set_lean(0.0)
		return
	# Between 60% and 100% wide, swelling and easing slowly.
	var swell: float = 0.8 + 0.2 * sin(TAU * _swell_phase)
	_set_lean(sway_distance * Wind.gusts * swell * sin(TAU * _sway_phase))


## Returns the trunk as a solid rectangle, in the parent's space, on the ground
## where it's drawn. Don't change the returned array: it's shared.
func get_solids() -> Array[Rect2]:
	if _solids.is_empty():
		var trunk: Vector2 = TRUNK_SIZES[variant]
		var base := position + Vector2(0.0, feet_offset)
		_solids.append(Rect2(base - trunk * 0.5, trunk))
	return _solids


## Returns the tree's shadow for a ShadowLayer in the parent's space: its
## silhouette, laid down from the trunk base. Call once the tree is placed.
func get_shadow_caster() -> SpriteShadowCaster:
	var region := Rect2(Vector2(0.0, FRAME_SIZE.y * variant), FRAME_SIZE)
	var base := position + Vector2(0.0, feet_offset)
	var art_offset := -Vector2(FRAME_SIZE.x * 0.5, TRUNK_BASE_ROW)
	return SpriteShadowCaster.new(sprite.texture, region, base, art_offset)


## Leans the crown sideways: the top of the art moves distance pixels, the
## trunk base none, everything between in proportion. Done with the sprite's
## skew, which pivots at its origin, so the sprite moves sideways to keep the
## base still (its y, the sort point, never changes).
func _set_lean(distance: float) -> void:
	var lean: float = clampf(distance / TRUNK_BASE_ROW, -1.0, 1.0)
	sprite.skew = asin(lean)
	sprite.position.x = lean * feet_offset
