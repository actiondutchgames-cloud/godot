class_name GridCharacter
extends Node2D
## A character that moves freely, in any direction, over a square grid.
##
## Something else (player input, AI, a cutscene) sets move_direction and
## running each frame; this node moves the character, keeps it out of blocked
## cells and picks the animation. The sprite faces the nearest of 8 directions.
##
## Movement isn't tied to tiles, but the grid is still there: `cell` is the
## cell under the character, for spawning, pathfinding and area effects.
##
## Expects an AnimatedSprite2D whose SpriteFrames come from
## CharacterSpriteBaker.bake_sprite_frames().

## Emitted when the character's centre moves into another cell.
signal cell_changed(old_cell: Vector2i, new_cell: Vector2i)

## Gap kept between the collision box and a blocked cell, so touching a wall
## doesn't count as being inside it.
const _EDGE_GAP: float = 0.01

@export var sprite: AnimatedSprite2D
@export var tile_size: int = 32
## Pixels per second. The defaults match the old grid steps (0.25 s and 0.16 s
## per tile), which the walk and run animation speeds in
## CharacterSheet.ANIMATIONS are tuned to. Change them together.
@export var walk_speed: float = 128.0
@export var run_speed: float = 200.0
## Half the size of the box, centred on the character, that collides with
## blocked cells.
@export var collision_half_size: Vector2 = Vector2(6.0, 6.0)

## Direction to move in. Length 1 is full speed; shorter (an analog stick held
## part way) is slower; longer is cut to 1. Zero means stand still.
var move_direction: Vector2 = Vector2.ZERO
## Run instead of walk.
var is_running: bool = false
## Returns whether a cell can be entered. Defaults to always true.
var can_enter: Callable = func(_cell: Vector2i) -> bool: return true

## The cell under the character's centre. Updated every frame.
var cell: Vector2i = Vector2i.ZERO
var facing: StringName = &"s"
## Speed and direction actually moved last frame, after blocking.
var velocity: Vector2 = Vector2.ZERO


func _ready() -> void:
	# Keep the position set in the editor; only work out which cell it's in.
	cell = position_to_cell(position)


func _process(delta: float) -> void:
	var input: Vector2 = move_direction.limit_length(1.0)
	if input == Vector2.ZERO or delta <= 0.0:
		velocity = Vector2.ZERO
		_play(CharacterSheet.IDLE, 1.0)
		return
	facing = CharacterSheet.nearest_direction(input)
	var start: Vector2 = position
	var motion: Vector2 = input * (run_speed if is_running else walk_speed) * delta
	# Move in pieces no longer than half a tile, so a slow frame can't skip a wall.
	var pieces: int = maxi(1, ceili(motion.length() / (tile_size * 0.5)))
	for i: int in pieces:
		_move_axis(0, motion.x / pieces)
		_move_axis(1, motion.y / pieces)
	velocity = (position - start) / delta
	_update_cell()
	if not is_moving():
		# Pushing straight into a wall: stand still, facing it.
		_play(CharacterSheet.IDLE, 1.0)
	else:
		_play(CharacterSheet.RUN if is_running else CharacterSheet.WALK, input.length())


## Puts the character at the centre of a cell immediately. Emits cell_changed
## if that is a different cell.
func place_at(new_cell: Vector2i) -> void:
	position = cell_to_position(new_cell)
	velocity = Vector2.ZERO
	_update_cell()
	_play(CharacterSheet.IDLE, 1.0)


## Returns true if the character moved last frame (after blocking).
func is_moving() -> bool:
	return not velocity.is_zero_approx()


## Centre of a cell in this node's parent space.
func cell_to_position(target: Vector2i) -> Vector2:
	return Vector2(target * tile_size) + Vector2.ONE * tile_size * 0.5


## The cell that contains a point in this node's parent space.
func position_to_cell(point: Vector2) -> Vector2i:
	return Vector2i((point / tile_size).floor())


## Moves along one axis (0 = x, 1 = y), stopping at the edge of a blocked cell.
## Moving each axis on its own lets the character slide along walls.
func _move_axis(axis: int, amount: float) -> void:
	if amount == 0.0:
		return
	var next: Vector2 = position
	next[axis] += amount
	var other: int = 1 - axis
	var leading_edge: float = next[axis] + signf(amount) * collision_half_size[axis]
	var lead_index: int = floori(leading_edge / tile_size)
	var first: int = floori((next[other] - collision_half_size[other]) / tile_size)
	var last: int = floori((next[other] + collision_half_size[other] - _EDGE_GAP) / tile_size)
	for index: int in range(first, last + 1):
		var check: Vector2i = Vector2i.ZERO
		check[axis] = lead_index
		check[other] = index
		if can_enter.call(check):
			continue
		if amount > 0.0:
			next[axis] = lead_index * tile_size - collision_half_size[axis] - _EDGE_GAP
		else:
			next[axis] = (lead_index + 1) * tile_size + collision_half_size[axis] + _EDGE_GAP
		break
	position = next


func _update_cell() -> void:
	var new_cell: Vector2i = position_to_cell(position)
	if new_cell == cell:
		return
	var old_cell: Vector2i = cell
	cell = new_cell
	cell_changed.emit(old_cell, new_cell)


## Plays an animation for the current facing. speed_scale slows the walk or run
## cycle when the stick is only pushed part way, so the feet don't slide.
func _play(animation: StringName, speed_scale: float) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	sprite.speed_scale = speed_scale
	var animation_name: StringName = CharacterSheet.animation_name(animation, facing)
	if sprite.animation != animation_name:
		# Keep the step rhythm when switching between walk and run or turning.
		var frame_ratio: float = 0.0
		var frame_count: int = sprite.sprite_frames.get_frame_count(sprite.animation)
		if sprite.is_playing() and frame_count > 1:
			frame_ratio = float(sprite.frame) / frame_count
		sprite.play(animation_name)
		sprite.frame = int(frame_ratio * sprite.sprite_frames.get_frame_count(animation_name))
	elif not sprite.is_playing():
		sprite.play(animation_name)
