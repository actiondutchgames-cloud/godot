class_name Door
extends Node2D
## A door or gate: an entity built from components.
##
## Interactable (InteractableComponent) lets a character use it; Openable
## (OpenableComponent) opens and closes it; View (a PassageView) draws it. This
## root script wires them together, plays its open and close sounds, and owns
## the panel's swing: the panel turns
## on a hinge at one side of the opening, open_angle_degrees at most. A door
## swings outward (outward_swing, set by the world); a Gate overrides
## _choose_swing() to swing away from whoever opens it. In multiplayer the
## host's door decides and set_open() shows its answer on the other games.
##
## The panel is solid while it's at rest, fully open or fully shut
## (get_solids()), and not while it swings. When it comes to rest on someone,
## get_rest_push() says how far to move them out to one side. The world that
## places a Door hands its solids and pushes to characters, and may also block
## the door's cell while it's closed; get_area_push() then says how far to move
## someone still in the cell out of it.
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

## Prompt shown while closed, and while open (localization keys).
@export var open_prompt: StringName = &"ui.prompt.open"
@export var close_prompt: StringName = &"ui.prompt.close"
## Sounds of it starting to open and starting to close (Sounds ids). A gate
## has its own (gate.tscn), so doors and gates never sound alike.
@export var open_sound: StringName = &"sfx_door_open"
@export var close_sound: StringName = &"sfx_door_close"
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
## The panel's hinge and tip on the ground (parent's space), and its solids
## at rest. Worked out when the panel moves (open_amount changes) or the
## passage is placed, not every time a character asks.
var _panel: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var _rest_solids: Array[Rect2] = []
## Solids that never move (a gate's posts). Set in place().
var _fixed_solids: Array[Rect2] = []
## True during a set_open() that plays no sound.
var _is_silent: bool = false


func _ready() -> void:
	# Lets the panel (a child of the view) sort on its own, among the world.
	y_sort_enabled = true
	view.y_sort_enabled = true
	interactable.interacted.connect(_on_interactable_interacted)
	openable.open_amount_changed.connect(_on_openable_open_amount_changed)
	openable.opening_started.connect(_update_prompt)
	openable.closing_started.connect(_update_prompt)
	openable.opening_started.connect(_play_sound.bind(open_sound))
	openable.closing_started.connect(_play_sound.bind(close_sound))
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
	_fixed_solids = _get_fixed_solids()
	_update_panel()


## Opens it swinging to a side (1 or -1), or closes it, as if someone had
## used it. For the multiplayer host's answer on the other games, where the
## door doesn't decide itself. is_silent: plays no sound (a state that was
## already so, like the world a joining player is sent).
func set_open(is_now_open: bool, swing: int, is_silent: bool = false) -> void:
	_is_silent = is_silent
	if is_now_open and not openable.is_open:
		_swing = 1 if swing >= 0 else -1
		openable.open()
	elif not is_now_open:
		openable.close()
	_is_silent = false


## Returns the side (1 or -1) the panel swings to while it's open.
func get_swing() -> int:
	return _swing


## Returns the panel's hinge and tip on the ground, in the parent's space.
func get_panel() -> PackedVector2Array:
	return _panel


## Returns the solid parts, in the parent's space: the panel as a row of small
## boxes along it while it's at rest, and nothing of it while it swings (plus
## any parts that never move, like a gate's posts). Don't change the returned
## array: it's shared.
func get_solids() -> Array[Rect2]:
	return _fixed_solids if openable.is_moving() else _rest_solids


## Returns how far to move an actor whose footprint overlaps the panel, out to
## one side of it, at right angles to the panel. prefer_side picks the side:
## 1 or -1 along the panel's normal, 0 for the side the actor's feet are on.
## Zero when the panel is swinging or doesn't touch the actor.
func get_rest_push(actor: GridCharacter, prefer_side: int = 0) -> Vector2:
	if openable.is_moving():
		return Vector2.ZERO
	var hinge := _panel[0]
	var length: float = hinge.distance_to(_panel[1])
	if length <= 0.0:
		return Vector2.ZERO
	var direction := (_panel[1] - hinge) / length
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


## Returns how far to move an actor whose footprint overlaps the passage's
## cell out of it, at right angles to the closed panel, to the side of the
## panel's line their feet are on. For a world that blocks the cell while the
## passage is shut. Zero when the footprint doesn't overlap the cell.
func get_area_push(actor: GridCharacter) -> Vector2:
	var footprint := actor.get_footprint()
	if not footprint.intersects(area):
		return Vector2.ZERO
	var feet := actor.get_feet_position()
	var normal := _get_swing_normal()
	var side: float = 1.0 if (feet - _get_line_center()).dot(normal) >= 0.0 else -1.0
	var direction := normal * side
	var area_reach: float = area.size.dot(normal.abs()) * 0.5
	var actor_reach: float = actor.collision_half_size.dot(normal.abs())
	var edge: float = (area.get_center() + direction * area_reach).dot(direction)
	return direction * (edge - feet.dot(direction) + actor_reach + PUSH_GAP)


## Returns the side (1 or -1) to swing to when the actor opens it. A door
## always swings outward.
func _choose_swing(_actor: GridCharacter) -> int:
	return outward_swing


## Returns the solids that never move, in the parent's space. A door has none.
func _get_fixed_solids() -> Array[Rect2]:
	return []


## Returns the middle of the line the closed panel stands on, in the parent's
## space. For a door: the outward edge of its cell, so it swings out clear of
## the walls.
func _get_line_center() -> Vector2:
	var outward_direction := _get_swing_normal() * outward_swing
	var half_depth: float = area.size.dot(outward_direction.abs()) * 0.5
	return area.get_center() + outward_direction * (half_depth - PANEL_THICKNESS * 0.5)


## Returns the direction from the hinge to the tip when closed.
func _get_closed_direction() -> Vector2:
	return Vector2.RIGHT if is_horizontal else Vector2.DOWN


## Returns the direction a swing of 1 turns the panel's tip toward (at right
## angles to the closed panel).
func _get_swing_normal() -> Vector2:
	return _get_closed_direction().rotated(PI * 0.5)


## Returns half the width of the opening, along the closed panel, in pixels.
func _get_half_length() -> float:
	return area.size.dot(_get_closed_direction().abs()) * 0.5


## Works out the panel's hinge and tip for the current open_amount, and its
## solids at rest, then redraws the view.
func _update_panel() -> void:
	var closed_direction := _get_closed_direction()
	var half_length := _get_half_length()
	var hinge := _get_line_center() - closed_direction * (half_length - hinge_inset)
	var length: float = (half_length - hinge_inset) * 2.0
	var angle: float = openable.open_amount * deg_to_rad(open_angle_degrees) * _swing
	var tip := hinge + closed_direction.rotated(angle) * length
	_panel = PackedVector2Array([hinge, tip])
	_rest_solids = _fixed_solids.duplicate()
	for i: int in PANEL_SOLID_COUNT:
		var start := hinge.lerp(tip, float(i) / PANEL_SOLID_COUNT)
		var end := hinge.lerp(tip, float(i + 1) / PANEL_SOLID_COUNT)
		_rest_solids.append(ShapeUtils.segment_box(start, end, PANEL_THICKNESS))
	_update_view()


func _update_prompt() -> void:
	interactable.prompt = close_prompt if openable.is_open else open_prompt


## Gives the view the panel and how far its front end is in front of the line
## it closes on, which is where it sorts.
func _update_view() -> void:
	var line_y: float = _get_line_center().y
	var front: float = maxf(0.0, maxf(_panel[0].y, _panel[1].y) - line_y)
	view.open_amount = openable.open_amount
	view.set_panel(
			PackedVector2Array([_panel[0] - position, _panel[1] - position]),
			front,
	)


## Plays a sound from the middle of the doorway. On every game: the host's
## answer opens the door on the others too (set_open()).
func _play_sound(id: StringName) -> void:
	if _is_silent:
		return
	Sounds.play_at(id, NodeUtils.get_parent_transform(self) * area.get_center())


func _on_interactable_interacted(actor: GridCharacter) -> void:
	if not openable.is_open:
		_swing = _choose_swing(actor)
	openable.toggle()


func _on_openable_open_amount_changed(_amount: float) -> void:
	_update_panel()
