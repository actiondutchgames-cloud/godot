class_name GridCharacter
extends Node2D
## A character that moves freely, in any direction, over a square grid.
##
## Something else (player input, AI, a cutscene) sets move_direction and
## is_running each frame; this node moves the character, keeps it out of
## blocked cells and picks the animation. The sprite faces the nearest of 8
## directions.
##
## Movement isn't tied to tiles, but the grid is still there: `cell` is the
## cell under the character's feet, for spawning, pathfinding and area effects.
## The feet (feet_offset below the node's position, which is the sprite's
## centre) are what stands on the grid: collision, cell and elevation all use
## them.
##
## The world can have height levels (raised blocks, ramps, ledges). The world
## decides which moves are allowed (can_enter) and how high the ground is
## (elevation_at); this node only tracks the result in `elevation` and `level`.
## Drawing the character higher up is done by an ElevationView component.
##
## Besides blocked cells, the world can add thin solid shapes inside cells, like
## fence rails or a gate (get_solids). Something moving, like a closing gate,
## can push the character with nudge().
##
## Actions (jump, hit, crouch, climb, die) interrupt walking: play_action()
## plays one in place, and movement waits until it ends (see play_action()).
##
## Each step of movement is step(): by itself every frame (steps_itself), or,
## in a networked game, on netfox's fixed ticks (RollbackMovementComponent),
## where it may be run again for past ticks when the host corrects it. step()
## only changes state (position, facing, velocity, gait); the sprite is drawn
## from that state every frame, so replaying steps never touches it.
## Documentation/Netcode.md.
##
## While facing_target is set (a locked combat target, AutoAttackComponent), the
## character faces it whichever way it moves, like circling an enemy.
##
## Gestures (an attack's swing) play over the gait without stopping movement:
## see play_gesture(). Like the sprite, they aren't networked state.
##
## An optional DodgeComponent (dodge) adds a dodge roll that takes over from
## walking while it lasts.
##
## Expects an AnimatedSprite2D whose SpriteFrames come from
## CharacterSpriteBaker.bake_sprite_frames().

## Emitted when the character's feet move into another cell.
signal cell_changed(old_cell: Vector2i, new_cell: Vector2i)
## Emitted when the character's level (elevation rounded to a whole level)
## changes: walking up a ramp, or dropping off a ledge.
signal level_changed(old_level: int, new_level: int)
## Emitted when an action from play_action() ends: on its own (a jump or a hit
## playing out) or by stop_action().
signal action_finished(action_name: StringName)

## The animations of moving and standing; the others are actions
## (play_action()).
const LOCOMOTION: Array[StringName] = [
	CharacterSheet.IDLE,
	CharacterSheet.WALK,
	CharacterSheet.RUN,
]
## Gap kept between the collision box and a blocked cell, so touching a wall
## doesn't count as being inside it.
const _EDGE_GAP: float = 0.01

@export var sprite: AnimatedSprite2D
## Optional: the dodge roll step() starts when asked (wants_dodge).
@export var dodge: DodgeComponent
@export var tile_size: int = 32
## Pixels per second. The defaults match the old grid steps (0.25 s and 0.16 s
## per tile), which the walk and run animation speeds in
## CharacterSheet.ANIMATIONS are tuned to. Change them together.
@export var walk_speed: float = 128.0
@export var run_speed: float = 200.0
## Pixels from the node's position (the sprite's centre) down to the feet. The
## default puts them on row 30 of the 32 px frame, where the art's feet are.
@export var feet_offset: float = 14.0
## Half the size of the box, centred on the feet, that collides with blocked
## cells. Wider than tall: it's the character's footprint on the ground.
@export var collision_half_size: Vector2 = Vector2(6.0, 4.0)
## Speed of the idle (breathing) animation: 1 is normal. NPCs vary it a
## little so a crowd doesn't breathe in step.
@export var idle_speed_scale: float = 1.0

## Direction to move in. Length 1 is full speed; shorter (an analog stick held
## part way) is slower; longer is cut to 1. Zero means stand still.
var move_direction: Vector2 = Vector2.ZERO
## Run instead of walk.
var is_running: bool = false
## Standing shows the combat-ready stance (CharacterSheet.READY) instead of
## idling: set while the weapons are in hand (EquipmentLook). Only changes
## what's drawn.
var is_combat_ready: bool = false
## Something to face instead of the way the character moves (a locked
## target), or null. Not networked state: every game sets it from the host's
## word (CombatReplicator), so replayed steps face the same way.
var facing_target: Node2D = null
## True: the character runs step() itself every frame from move_direction and
## is_running (and dodge's request). False: something else runs it, like
## netfox's ticks in a networked game (RollbackMovementComponent); the sprite
## still follows every frame.
var steps_itself: bool = true
## Returns whether the character may move from its current cell (from_cell)
## into to_cell: func(from_cell: Vector2i, to_cell: Vector2i) -> bool. Taking
## both cells lets the world allow one-way moves, like dropping off a ledge.
## Defaults to always true.
var can_enter: Callable = func(_from_cell: Vector2i, _to_cell: Vector2i) -> bool: return true
## Returns the ground height, in levels, at a point in the parent's space:
## func(point: Vector2) -> float. Fractions are part way up a ramp. Defaults to
## flat ground (0).
var elevation_at: Callable = func(_point: Vector2) -> float: return 0.0
## Returns the solid rectangles (in the parent's space) that may touch an area:
## func(area: Rect2) -> Array[Rect2]. The footprint can't move into them. For
## things thinner than a cell, like fences. Defaults to none.
var get_solids: Callable = func(_area: Rect2) -> Array[Rect2]: return []

## The cell under the character's feet. Updated every frame.
var cell: Vector2i = Vector2i.ZERO
## Height of the ground under the character's feet, in levels (0 = floor).
## Updated every frame.
var elevation: float = 0.0
## elevation rounded to a whole level.
var level: int = 0
## The direction the sprite faces, one of CharacterSheet.DIRECTIONS.
var facing: StringName = &"s"
## The animation playing (a CharacterSheet animation such as IDLE, WALK, RUN or
## an action), whatever the facing.
var animation: StringName = CharacterSheet.IDLE
## The action playing (see play_action()), or empty when there is none.
var action: StringName = &""
## The gesture playing (see play_gesture()), or empty when there is none.
var gesture: StringName = &""
## The movement animation the last step() chose (IDLE, WALK, RUN, or a dodge
## roll's) and its speed (1 is normal). Shown unless an action plays. Part of
## the networked state, unlike action and animation.
var gait: StringName = CharacterSheet.IDLE
var gait_scale: float = 1.0

## True when the action stays until stop_action() instead of ending with its
## animation.
var _is_action_held: bool = false
## Speed and direction actually moved last frame, after blocking.
var velocity: Vector2 = Vector2.ZERO
## Whether the sprite is in its walk or run cycle (see _play()).
var _is_stepping: bool = false


func _ready() -> void:
	if sprite != null:
		sprite.animation_finished.connect(_on_sprite_animation_finished)
	# Keep the position set in the editor; only work out which cell it's in.
	cell = position_to_cell(get_feet_position())
	elevation = elevation_at.call(get_feet_position())
	level = roundi(elevation)


func _process(delta: float) -> void:
	if steps_itself:
		# An action holds the character in place.
		var is_free: bool = action.is_empty()
		var wants_dodge: bool = dodge != null and dodge.take_request() and is_free
		step(delta, move_direction if is_free else Vector2.ZERO, is_running, wants_dodge)
	if not action.is_empty():
		return
	if not gesture.is_empty() and gait in LOCOMOTION:
		_show_gesture()
	elif is_combat_ready and gait == CharacterSheet.IDLE:
		gesture = &""
		_play(CharacterSheet.READY, 1.0)
	else:
		gesture = &""
		_play(gait, gait_scale)


## Moves the character for delta seconds, steered by direction (length 1 is
## full speed, see move_direction) at a run or a walk. wants_dodge starts a
## dodge roll if there's a dodge and it's ready; while one lasts it moves the
## character instead. Sets facing, velocity and gait; doesn't touch the
## sprite. Doesn't look at action: whoever steps the character passes no
## steering while one plays.
func step(delta: float, direction: Vector2, running: bool, wants_dodge: bool = false) -> void:
	if delta <= 0.0:
		return
	if dodge != null and dodge.step(delta, direction, wants_dodge):
		return
	var input: Vector2 = direction.limit_length(1.0)
	_update_facing(input)
	if input == Vector2.ZERO:
		velocity = Vector2.ZERO
		_set_gait(CharacterSheet.IDLE, idle_speed_scale)
		return
	var start: Vector2 = position
	_move_by(input * (run_speed if running else walk_speed) * delta)
	velocity = (position - start) / delta
	if not is_moving():
		# Pushing straight into a wall: stand still, facing it.
		_set_gait(CharacterSheet.IDLE, idle_speed_scale)
	else:
		_set_gait(CharacterSheet.RUN if running else CharacterSheet.WALK, input.length())


## Moves the character by offset for a step that takes delta seconds,
## stopping at blocked cells and solids like walking, and sets velocity. For
## movements that take over from walking (a DodgeComponent's roll).
func step_by(offset: Vector2, delta: float) -> void:
	var start: Vector2 = position
	_move_by(offset)
	velocity = (position - start) / delta if delta > 0.0 else Vector2.ZERO


## Plays an action animation (CharacterSheet.JUMP, HIT, CROUCH, CLIMB, DIE) in
## place, facing the way the character faces now. The character doesn't move
## until it ends. Without hold it ends when its animation does (looping ones,
## like climbing, never do). With hold it stays (on its last frame, or looping)
## until stop_action(): crouching while a key is held, lying dead. Starting
## another action replaces the current one.
func play_action(action_name: StringName, hold: bool = false) -> void:
	action = action_name
	_is_action_held = hold
	animation = action_name
	velocity = Vector2.ZERO
	var animation_name: StringName = CharacterSheet.animation_name(action_name, facing)
	if not _has_animation(animation_name):
		return
	sprite.speed_scale = 1.0
	sprite.stop()   # so playing the same action again starts it over
	sprite.play(animation_name)
	_is_stepping = false
	gesture = &""


## Plays a gesture (CharacterSheet.ATTACK) once, facing the way the character
## faces. Unlike an action it doesn't hold the character: it shows instead of
## standing or walking while the character keeps moving and turning, then the
## gait comes back. Skipped during an action or a dodge roll; an action or a
## roll that starts ends it. Playing it again starts it over.
func play_gesture(gesture_name: StringName) -> void:
	if not action.is_empty() or not gait in LOCOMOTION:
		return
	var animation_name: StringName = CharacterSheet.animation_name(gesture_name, facing)
	if not _has_animation(animation_name):
		return
	gesture = gesture_name
	animation = gesture_name
	sprite.speed_scale = 1.0
	sprite.stop()   # so a second swing starts over
	sprite.play(animation_name)
	_is_stepping = false


## Ends the action playing, if any; walking and idling take over again.
func stop_action() -> void:
	if action.is_empty():
		return
	var finished: StringName = action
	action = &""
	animation = CharacterSheet.IDLE
	action_finished.emit(finished)


## Puts the character's feet at the centre of a cell immediately. Emits
## cell_changed if that is a different cell.
func place_at(new_cell: Vector2i) -> void:
	position = cell_to_position(new_cell) - Vector2(0.0, feet_offset)
	velocity = Vector2.ZERO
	_update_ground()
	_set_gait(CharacterSheet.IDLE, idle_speed_scale)
	_play(gait, gait_scale)


## Moves the character by offset right away, stopping at blocked cells and
## solids like normal movement. For being pushed, e.g. by a closing gate.
func nudge(offset: Vector2) -> void:
	if offset == Vector2.ZERO:
		return
	_move_by(offset)


## Returns true if the character moved last frame (after blocking).
func is_moving() -> bool:
	return not velocity.is_zero_approx()


## Works out cell and elevation again from where the feet are now, after the
## position was set directly (netfox restoring or smoothing it). Emits
## cell_changed and level_changed if they changed.
func refresh_ground() -> void:
	_update_ground()


## Returns where the feet are, in the parent's space.
func get_feet_position() -> Vector2:
	return position + Vector2(0.0, feet_offset)


## Returns where the feet are, in global coordinates.
func get_global_feet_position() -> Vector2:
	return NodeUtils.get_parent_transform(self) * get_feet_position()


## Returns the collision box around the feet, in the parent's space.
func get_footprint() -> Rect2:
	return _get_footprint(get_feet_position())


## Centre of a cell in this node's parent space.
func cell_to_position(target: Vector2i) -> Vector2:
	return Vector2(target * tile_size) + Vector2.ONE * tile_size * 0.5


## The cell that contains a point in this node's parent space.
func position_to_cell(point: Vector2) -> Vector2i:
	return Vector2i((point / tile_size).floor())


## Moves by offset, stopping at blocked cells and solids, then updates the cell
## and elevation. The move is made in pieces no longer than half a tile, so a
## slow frame or a long push can't skip a wall.
func _move_by(offset: Vector2) -> void:
	var pieces: int = maxi(1, ceili(offset.length() / (tile_size * 0.5)))
	for i: int in pieces:
		_move_axis(0, offset.x / pieces)
		_move_axis(1, offset.y / pieces)
	_update_ground()


## Moves along one axis (0 = x, 1 = y), stopping at the edge of a blocked cell.
## Moving each axis on its own lets the character slide along walls.
func _move_axis(axis: int, amount: float) -> void:
	if amount == 0.0:
		return
	var feet: Vector2 = get_feet_position()
	var next: Vector2 = feet
	next[axis] += amount
	var lead_index: int = _leading_cell_index(next, axis, amount)
	if lead_index == _leading_cell_index(feet, axis, amount):
		# The box only moves further into cells it already overlaps. Only newly
		# entered cells are checked, so standing across a ledge or ramp edge
		# (allowed when it was entered) never snaps the character back.
		_set_feet(_stop_at_solids(feet, next, axis, amount))
		return
	var other: int = 1 - axis
	var first: int = floori((next[other] - collision_half_size[other]) / tile_size)
	var last: int = floori((next[other] + collision_half_size[other] - _EDGE_GAP) / tile_size)
	# Moves are judged from the cell under the feet, which may have changed
	# since `cell` was last updated (a long move is split into pieces).
	var from_cell: Vector2i = position_to_cell(feet)
	for index: int in range(first, last + 1):
		var check: Vector2i = Vector2i.ZERO
		check[axis] = lead_index
		check[other] = index
		if can_enter.call(from_cell, check):
			continue
		if amount > 0.0:
			next[axis] = lead_index * tile_size - collision_half_size[axis] - _EDGE_GAP
		else:
			next[axis] = (lead_index + 1) * tile_size + collision_half_size[axis] + _EDGE_GAP
		break
	_set_feet(_stop_at_solids(feet, next, axis, amount))


## Returns the grid index, along axis, of the cell the footprint's leading
## edge is in when the feet are at feet and moving by amount.
func _leading_cell_index(feet: Vector2, axis: int, amount: float) -> int:
	return floori((feet[axis] + signf(amount) * collision_half_size[axis]) / tile_size)


## Returns next (the feet after moving along one axis), pulled back so the
## footprint stops at the first solid in the way. The whole path is checked,
## so a fast move can't skip a thin solid. If the footprint already overlaps a
## solid (something moved into it), it may only move out of it on the side it
## is on, never through it.
func _stop_at_solids(feet: Vector2, next: Vector2, axis: int, amount: float) -> Vector2:
	var old_box := _get_footprint(feet)
	var path := old_box.merge(_get_footprint(next))
	var solids: Array[Rect2] = get_solids.call(path)
	var reach: float = collision_half_size[axis] + _EDGE_GAP
	for solid: Rect2 in solids:
		if not path.intersects(solid):
			continue
		if old_box.intersects(solid):
			var away: float = feet[axis] - solid.get_center()[axis]
			if signf(away) != signf(amount):
				next[axis] = feet[axis]
			continue
		if amount > 0.0:
			next[axis] = minf(next[axis], solid.position[axis] - reach)
		else:
			next[axis] = maxf(next[axis], solid.end[axis] + reach)
		path = old_box.merge(_get_footprint(next))
	return next


## Returns the collision box for feet at a point.
func _get_footprint(feet: Vector2) -> Rect2:
	return Rect2(feet - collision_half_size, collision_half_size * 2.0)


func _set_feet(feet: Vector2) -> void:
	position = feet - Vector2(0.0, feet_offset)


## Updates cell and elevation (and level) from where the feet are now,
## emitting cell_changed and level_changed when they change.
func _update_ground() -> void:
	var feet := get_feet_position()
	var new_cell: Vector2i = position_to_cell(feet)
	if new_cell != cell:
		var old_cell: Vector2i = cell
		cell = new_cell
		cell_changed.emit(old_cell, new_cell)
	elevation = elevation_at.call(feet)
	var new_level: int = roundi(elevation)
	if new_level != level:
		var old_level: int = level
		level = new_level
		level_changed.emit(old_level, new_level)


func _on_sprite_animation_finished() -> void:
	if not action.is_empty():
		if not _is_action_held:
			stop_action()
		return
	gesture = &""


## Returns true if the sprite has baked frames with this animation. Before the
## look is baked it has none, or only the scene's empty placeholder frames
## (which keep the editor from warning about a sprite without frames).
func _has_animation(animation_name: StringName) -> bool:
	return (
			sprite != null and sprite.sprite_frames != null
			and sprite.sprite_frames.has_animation(animation_name)
	)


## Faces facing_target if there's one (and it isn't right on top of the
## character), else the way input steers, else keeps the facing.
func _update_facing(input: Vector2) -> void:
	if is_instance_valid(facing_target):
		var toward: Vector2 = facing_target.global_position - global_position
		if not toward.is_zero_approx():
			facing = CharacterSheet.nearest_direction(toward)
			return
	if input != Vector2.ZERO:
		facing = CharacterSheet.nearest_direction(input)


## Keeps the gesture playing in the current facing: turning mid-swing goes on
## from the same frame in the new direction.
func _show_gesture() -> void:
	var animation_name: StringName = CharacterSheet.animation_name(gesture, facing)
	if sprite.animation == animation_name or not _has_animation(animation_name):
		return
	var frame: int = sprite.frame
	var progress: float = sprite.frame_progress
	sprite.play(animation_name)
	sprite.set_frame_and_progress(frame, progress)


## Sets the gait step() chose.
func _set_gait(new_gait: StringName, speed_scale: float) -> void:
	gait = new_gait
	gait_scale = speed_scale


## Plays an animation for the current facing. speed_scale slows the walk or run
## cycle when the stick is only pushed part way, so the feet don't slide. A
## looping animation that stopped (after an action) starts again; one that
## doesn't loop (a dodge roll's) plays once.
func _play(new_animation: StringName, speed_scale: float) -> void:
	var was_stepping: bool = _is_stepping
	animation = new_animation
	var animation_name: StringName = CharacterSheet.animation_name(new_animation, facing)
	if not _has_animation(animation_name):
		return
	_is_stepping = new_animation == CharacterSheet.WALK or new_animation == CharacterSheet.RUN
	sprite.speed_scale = speed_scale
	if sprite.animation != animation_name:
		# Keep the step rhythm when switching between walk and run or turning.
		# Starting or stopping begins the new cycle at its first frame.
		var frame_ratio: float = 0.0
		var frame_count: int = sprite.sprite_frames.get_frame_count(sprite.animation)
		if was_stepping and _is_stepping and sprite.is_playing() and frame_count > 1:
			frame_ratio = float(sprite.frame) / frame_count
		sprite.play(animation_name)
		sprite.frame = int(frame_ratio * sprite.sprite_frames.get_frame_count(animation_name))
	elif not sprite.is_playing() and sprite.sprite_frames.get_animation_loop(animation_name):
		sprite.play(animation_name)
