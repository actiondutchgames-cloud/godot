class_name ElevationView
extends CharacterComponent
## Component: draws a GridCharacter at its height.
##
## Raises the character's sprite by its elevation, scales it up slightly on
## higher levels, and turns a sudden drop (stepping off a ledge) into a short
## hop. Movement and draw order are untouched: the character still sorts by its
## feet on the ground (see Documentation/World.md → "Height levels").
##
## character (from CharacterComponent) is the character to draw; its sprite is
## moved and scaled.

## Emitted when the character steps off a ledge and starts hopping down.
signal dropped
## Emitted when a hop down a ledge touches the ground.
signal landed

## Shortest drop, in seconds, so a zero drop_duration can't divide by zero.
const MIN_DURATION: float = 0.001

## Pixels one level rises on screen. Must match the map's level height.
@export var level_height: float = 16.0
## Extra sprite size per level above the floor: 0.05 is 5% bigger per level.
## Makes lower areas look further away. 0 turns it off.
@export_range(0.0, 0.5, 0.01) var scale_per_level: float = 0.05
## Seconds a drop of one level takes. Longer drops take a little longer.
@export var drop_duration: float = 0.22
## How high the hop arcs above the straight line down, in pixels.
@export var hop_height: float = 6.0

## The elevation the character is drawn at, in levels. Follows
## character.elevation, but eases down during a drop.
var shown_elevation: float = 0.0
## Pixels the sprite is lifted above shown_elevation by a hop right now (0 when
## not hopping). The ground shadow stays down while the sprite is up.
var hop_offset: float = 0.0

## The drop in progress, if any: where it started and how far along it is (0-1).
var _drop_from: float = 0.0
var _drop_progress: float = 1.0


func _ready() -> void:
	super()
	if not has_character():
		return
	shown_elevation = character.elevation
	_apply(0.0)


func _process(delta: float) -> void:
	var target: float = character.elevation
	if target < shown_elevation - 0.5 and _drop_progress >= 1.0:
		# Fell more than half a level in one frame: a ledge drop, so hop down.
		_drop_from = shown_elevation
		_drop_progress = 0.0
		dropped.emit()
	var arc: float = 0.0
	if _drop_progress < 1.0:
		var duration: float = drop_duration * sqrt(maxf(1.0, _drop_from - target))
		_drop_progress = minf(1.0, _drop_progress + delta / maxf(duration, MIN_DURATION))
		# Ease in, like falling, plus a small arc at the start of the hop.
		var fall: float = _drop_progress * _drop_progress
		shown_elevation = lerpf(_drop_from, target, fall)
		arc = sin(_drop_progress * PI) * hop_height
		if _drop_progress >= 1.0:
			landed.emit()
	else:
		shown_elevation = target
	_apply(arc)


## Pixels the ground under the character is drawn above the floor right now
## (negative is up, like a position). Unlike the sprite's offset it leaves out
## a hop, so things on the ground (the shadow, dust) stay down during one.
func get_ground_offset() -> float:
	return -shown_elevation * level_height


## Moves and scales the sprite for shown_elevation, plus arc pixels of hop.
func _apply(arc: float) -> void:
	hop_offset = arc
	var sprite := character.sprite
	if sprite == null:
		return
	sprite.position.y = get_ground_offset() - arc
	sprite.scale = Vector2.ONE * (1.0 + maxf(0.0, shown_elevation) * scale_per_level)
