class_name Door
extends Node2D
## A door or gate: an entity built from components.
##
## Interactable (InteractableComponent) lets a character use it; Openable
## (OpenableComponent) opens and closes it; View (a PassageView) draws it. This
## root script wires them together and owns the panel's swing: the panel turns
## on a hinge at one side of the opening, open_angle_degrees at most. A door
## swings outward (outward_swing, set by the world); a Gate overrides
## _choose_swing() to swing away from whoever opens it.
##
## The panel is solid while it's at rest, fully open or fully shut
## (get_solids()), and not while it swings. When it comes to rest on someone,
## get_rest_push() says how far to move them out to one side. The world that
## places a Door hands its solids and pushes to characters, and may also block
## the door's cell while it's closed.
##
## The node sorts like a wall's front face (its position is set by the world).
## The panel sorts by its front end, so characters beside a panel swung toward
## the camera draw behind it.

## Thickness of the panel as a solid, in pixels.
const PANEL_THICKNESS: float = 2.0
## How many boxes the panel is split into as a solid. More follow a slanted
## panel more closely.
const PANEL_SOLID_COUNT: int = 8
## Extra distance a push moves past the panel, so the next frame starts clear.
const PUSH_GAP: float = 0.5

## Prompt shown while closed, and while open.
@export var open_prompt: String = "Open"
@export var close_prompt: String = "Close"
## How far the panel turns when fully open, in degrees from closed.
@export_range(0.0, 180.0, 1.0) var open_angle_degrees: float = 80.0
## Gap between the side of the opening and the hinge (and the tip), in pixels:
## the door frame or the gate post.
@export var hinge_inset: float = 2.0
@export var interactable: InteractableComponent
@export var openable: OpenableComponent
@export var view: PassageView

## The ground the passage fills, in the parent's space. Set by place().
var area: Rect2 = Rect2()
## True when it sits in a wall running east-west. Set by place().
var is_horizontal: bool = true
## Which side is outward (1 or -1): 1 is south for a door in an east-west wall,
## west for one in a north-south wall. Set by place().
var outward_swing: int = 1

## The side the panel swings to this time (1 or -1).
var _swing: int = 1


func _ready() -> void:
	# Lets the panel (a child of the view) sort on its own, among the world.
	y_sort_enabled = true
	view.y_sort_enabled = true
	interactable.interacted.connect(_on_interactable_interacted)
	openable.open_amount_changed.connect(_on_openable_open_amount_changed)
	openable.opening_started.connect(_update_prompt)
	openable.closing_started.connect(_update_prompt)
	_update_prompt()


## Sets where the passage is. new_area is the cell it fills, in the parent's
## space. new_is_horizontal: it sits in a wall running east-west (you walk
## through it north-south). opening_height is how tall the opening is, in
## pixels. level is the height level it stands on. outward is the side it
## swings to (see outward_swing).
func place(
		new_area: Rect2,
		new_is_horizontal: bool,
		opening_height: float,
		level: int,
		outward: int = 1,
) -> void:
	area = new_area
	is_horizontal = new_is_horizontal
	outward_swing = outward
	_swing = outward
	interactable.area = new_area
	interactable.level = level
	view.area = Rect2(new_area.position - position, new_area.size)
	view.is_horizontal = is_horizontal
	view.opening_height = opening_height
	_update_view()


## Returns the panel's hinge and tip on the ground, in the parent's space.
func get_panel() -> PackedVector2Array:
	var closed_direction := _get_closed_direction()
	var half_length: float = area.size.dot(closed_direction.abs()) * 0.5
	var line_center := _get_line_center()
	var hinge := line_center - closed_direction * (half_length - hinge_inset)
	var length: float = (half_length - hinge_inset) * 2.0
	var angle: float = openable.open_amount * deg_to_rad(open_angle_degrees) * _swing
	var tip := hinge + closed_direction.rotated(angle) * length
	return PackedVector2Array([hinge, tip])


## Returns the solid parts, in the parent's space: the panel as a row of small
## boxes along it while it's at rest, nothing while it swings.
func get_solids() -> Array[Rect2]:
	var solids: Array[Rect2] = []
	if _is_moving():
		return solids
	var panel := get_panel()
	for i: int in PANEL_SOLID_COUNT:
		var start := panel[0].lerp(panel[1], float(i) / PANEL_SOLID_COUNT)
		var end := panel[0].lerp(panel[1], float(i + 1) / PANEL_SOLID_COUNT)
		var box := Rect2(start, Vector2.ZERO).expand(end)
		solids.append(box.grow(PANEL_THICKNESS * 0.5))
	return solids


## Returns how far to move an actor whose footprint overlaps the panel, out to
## one side of it, at right angles to the panel. prefer_side picks the side:
## 1 or -1 along the panel's normal, 0 for the side the actor's feet are on.
## Zero when the panel is swinging or doesn't touch the actor.
func get_rest_push(actor: GridCharacter, prefer_side: int = 0) -> Vector2:
	if _is_moving():
		return Vector2.ZERO
	var panel := get_panel()
	var hinge := panel[0]
	var length: float = hinge.distance_to(panel[1])
	if length <= 0.0:
		return Vector2.ZERO
	var direction := (panel[1] - hinge) / length
	var normal := direction.rotated(PI * 0.5)
	var half := actor.collision_half_size
	var offset := actor.get_feet_position() - hinge
	var along: float = offset.dot(direction)
	var extent_along: float = absf(direction.x) * half.x + absf(direction.y) * half.y
	if along + extent_along < 0.0 or along - extent_along > length:
		return Vector2.ZERO
	var across: float = offset.dot(normal)
	var reach: float = absf(normal.x) * half.x + absf(normal.y) * half.y + PANEL_THICKNESS * 0.5
	if absf(across) >= reach:
		return Vector2.ZERO
	var side: float = float(prefer_side)
	if side == 0.0:
		side = 1.0 if across >= 0.0 else -1.0
	return normal * side * (reach - across * side + PUSH_GAP)


## Returns the side (1 or -1) to swing to when the actor opens it. A door
## always swings outward.
func _choose_swing(_actor: GridCharacter) -> int:
	return outward_swing


## Returns the middle of the line the closed panel stands on, in the parent's
## space. For a door: the outward edge of its cell, so it swings out clear of
## the walls.
func _get_line_center() -> Vector2:
	var outward_direction := _get_closed_direction().rotated(PI * 0.5) * outward_swing
	var half_depth: float = area.size.dot(outward_direction.abs()) * 0.5
	return area.get_center() + outward_direction * (half_depth - PANEL_THICKNESS * 0.5)


## Returns the direction from the hinge to the tip when closed.
func _get_closed_direction() -> Vector2:
	return Vector2.RIGHT if is_horizontal else Vector2.DOWN


func _is_moving() -> bool:
	var target: float = 1.0 if openable.is_open else 0.0
	return openable.open_amount != target


func _update_prompt() -> void:
	interactable.prompt = close_prompt if openable.is_open else open_prompt


## Gives the view the panel and how far its front end is in front of the line
## it closes on, which is where it sorts.
func _update_view() -> void:
	var panel := get_panel()
	var line_y: float = _get_line_center().y
	var front: float = maxf(0.0, maxf(panel[0].y, panel[1].y) - line_y)
	view.open_amount = openable.open_amount
	view.set_panel(
			PackedVector2Array([panel[0] - position, panel[1] - position]),
			front,
	)


func _on_interactable_interacted(actor: GridCharacter) -> void:
	if not openable.is_open:
		_swing = _choose_swing(actor)
	openable.toggle()


func _on_openable_open_amount_changed(_amount: float) -> void:
	_update_view()
