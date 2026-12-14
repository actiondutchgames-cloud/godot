class_name TargetMarker
extends Node2D
## Shows that something is the player's target: a ring on the ground around
## it, a health bar over it, and a wider circle for the player's attack range
## (set_range(): within it the player's attacks reach).
## The bar also shows for a moment after a hit,
## so hits on something that isn't targeted still read.
##
## A child of the entity, placed where it stands (its position is the middle
## of the ring). The ring is drawn by this node, so it should be the entity's
## first child (under its sprite); the bar by a child of its own drawn above
## the world (z_index), so characters in front never hide it.
## TargetableComponent tells it what to show. Only ever shown locally: it's
## this player's choice of target (Documentation/Combat.md).

## The ring and bar's colours. TODO: placeholder look; a hostile/friendly
## colour once enemies exist (owner).
const RING_COLOR := Color(1.0, 0.84, 0.3, 0.9)
const BAR_BACK_COLOR := Color(0.08, 0.06, 0.06, 0.85)
const BAR_FILL_COLOR := Color(0.85, 0.2, 0.16)
## Seconds the bar stays after a hit on something that isn't targeted.
const BAR_LINGER: float = 2.5
## Points per ring (an ellipse drawn as a polyline).
const RING_POINTS: int = 24
## The attack range circle: faint while the player is out of reach, green
## within it. TODO: placeholder look.
const RANGE_COLOR := Color(1.0, 1.0, 1.0, 0.35)
const IN_RANGE_COLOR := Color(0.55, 0.95, 0.45, 0.7)
const RANGE_POINTS: int = 64

## Width and height of the ring on the ground, in pixels.
@export var ring_size := Vector2(22.0, 9.0)
## Where the bar's middle is, from this node (above the entity's head).
@export var bar_offset := Vector2(0.0, -40.0)
## Bar size in pixels.
@export var bar_size := Vector2(20.0, 3.0)

var _is_selected: bool = false
var _fraction: float = 1.0
## Seconds the bar still shows after a hit (when not selected).
var _linger_left: float = 0.0
var _bar: Node2D
var _ring: PackedVector2Array = PackedVector2Array()
## The attack range circle's radius (0: hidden) and whether the player is
## within it.
var _range_radius: float = 0.0
var _is_in_range: bool = false


func _ready() -> void:
	_bar = Node2D.new()
	_bar.name = "Bar"
	_bar.z_index = 1
	_bar.draw.connect(_on_bar_draw)
	add_child(_bar)
	for index: int in RING_POINTS + 1:
		var angle := TAU * index / RING_POINTS
		_ring.append(Vector2(cos(angle), sin(angle)) * ring_size * 0.5)
	set_process(false)
	_update()


## Counts down the bar's linger after a hit; off otherwise.
func _process(delta: float) -> void:
	_linger_left -= delta
	if _linger_left <= 0.0:
		set_process(false)
		_update()


func _draw() -> void:
	if not _is_selected:
		return
	draw_polyline(_ring, RING_COLOR, 1.0)
	if _range_radius > 0.0:
		draw_arc(Vector2.ZERO, _range_radius, 0.0, TAU, RANGE_POINTS,
				IN_RANGE_COLOR if _is_in_range else RANGE_COLOR, 1.0)


## Shows or hides the ring and bar: this is the player's target, or not.
func set_selected(is_selected: bool) -> void:
	_is_selected = is_selected
	_update()


## Shows the attack range circle: radius pixels from where the entity
## stands (0 hides it), green while the player is within it. Shown only while
## selected.
func set_range(radius: float, is_in_range: bool) -> void:
	if is_equal_approx(radius, _range_radius) and is_in_range == _is_in_range:
		return
	_range_radius = radius
	_is_in_range = is_in_range
	queue_redraw()


## Sets how full the bar is (0 to 1). A drop (a hit) shows the bar for a
## moment even when not selected.
func set_fraction(fraction: float) -> void:
	if fraction < _fraction:
		_linger_left = BAR_LINGER
		set_process(true)
	_fraction = clampf(fraction, 0.0, 1.0)
	_update()


func _update() -> void:
	queue_redraw()
	if _bar == null:
		return
	_bar.visible = _is_selected or _linger_left > 0.0
	_bar.queue_redraw()


func _on_bar_draw() -> void:
	var box := Rect2(bar_offset - bar_size * 0.5, bar_size)
	_bar.draw_rect(box.grow(1.0), BAR_BACK_COLOR)
	_bar.draw_rect(Rect2(box.position, Vector2(box.size.x * _fraction, box.size.y)),
			BAR_FILL_COLOR)
