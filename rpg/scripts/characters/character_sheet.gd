class_name CharacterSheet
extends RefCounted
## Layout of animated character sprite sheets.
##
## Part PNGs hold the 5 drawn directions (rows 0-4). Baked sheets add the 3
## west-facing directions (rows 5-7) by mirroring their east-facing twins.
## Every row has the same columns, one block per animation (ANIMATIONS). The generator
## (tools/sprite_gen/build_parts.py, ANIMS) writes the same layout.
## See Documentation/ArtStyle.md for the drawing rules.

const FRAME_SIZE: int = 32
const COLUMNS: int = 50
## Rows in a part PNG.
const DRAWN_ROWS: int = 5
## Row order of a baked sheet. The first DRAWN_ROWS are drawn, the rest mirrored.
const DIRECTIONS: Array[StringName] = [&"s", &"se", &"e", &"ne", &"n", &"nw", &"w", &"sw"]
## Mirrored row -> the drawn row it is flipped from.
const MIRROR_OF: Dictionary[int, int] = {5: 3, 6: 2, 7: 1}
## Grid step for each direction (y grows downward, so south is +y).
const DIRECTION_VECTORS: Dictionary[StringName, Vector2i] = {
	&"s": Vector2i(0, 1),
	&"se": Vector2i(1, 1),
	&"e": Vector2i(1, 0),
	&"ne": Vector2i(1, -1),
	&"n": Vector2i(0, -1),
	&"nw": Vector2i(-1, -1),
	&"w": Vector2i(-1, 0),
	&"sw": Vector2i(-1, 1),
}

const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
const RUN: StringName = &"run"
const JUMP: StringName = &"jump"
const HIT: StringName = &"hit"
const CROUCH: StringName = &"crouch"
## Climbing always shows the back view, whatever the facing.
const CLIMB: StringName = &"climb"
const DIE: StringName = &"die"
## The dodge roll (DodgeComponent): a squat, a tumble, a landing. Added at the
## end of the sheet (columns 44-49), so the older columns kept their places.
const ROLL: StringName = &"roll"
## Animation -> [first column, frame count, frames per second, loops].
## One walk cycle (8 frames at 16 fps) and one run cycle (8 at 24 fps) each
## cover two tiles at GridCharacter's default speeds; change them together.
## Animations that don't loop stop on their last frame (GridCharacter actions).
const ANIMATIONS: Dictionary[StringName, Array] = {
	IDLE: [0, 4, 4.0, true],
	WALK: [4, 8, 16.0, true],
	RUN: [12, 8, 24.0, true],
	JUMP: [20, 8, 12.0, false],
	HIT: [28, 3, 10.0, false],
	CROUCH: [31, 3, 12.0, false],
	CLIMB: [34, 4, 6.0, true],
	DIE: [38, 6, 8.0, false],
	ROLL: [44, 6, 20.0, false],
}
## Animation -> the frames on which a foot lands (for dust and, later, footstep
## sounds). The same in every direction. A jump lands on frame 6.
const STEP_FRAMES: Dictionary[StringName, Array] = {
	WALK: [0, 4],
	RUN: [0, 4],
	JUMP: [6],
}

## Animation -> direction -> its name in the baked SpriteFrames. Built once,
## because characters ask for a name every frame and building a StringName
## from text each time adds up with many characters.
static var _names: Dictionary[StringName, Dictionary] = {}


static func _static_init() -> void:
	for animation: StringName in ANIMATIONS:
		var by_direction: Dictionary[StringName, StringName] = {}
		for direction: StringName in DIRECTIONS:
			by_direction[direction] = StringName("%s_%s" % [animation, direction])
		_names[animation] = by_direction


## Name of an animation in the baked SpriteFrames, e.g. "walk_ne".
static func animation_name(animation: StringName, direction: StringName) -> StringName:
	var by_direction: Dictionary = _names.get(animation, {})
	if by_direction.has(direction):
		return by_direction[direction]
	return StringName("%s_%s" % [animation, direction])


## Returns the row of a part sheet (0 to DRAWN_ROWS - 1) that shows a
## direction. West-facing directions use their east-facing twin's row, drawn
## flipped (is_mirrored()). For sheets drawn over a character, like a held
## umbrella or a weapon being taken out.
static func get_drawn_row(direction: StringName) -> int:
	var row: int = maxi(DIRECTIONS.find(direction), 0)
	return MIRROR_OF.get(row, row)


## Returns true if a direction is drawn as a flipped copy of another
## (get_drawn_row()).
static func is_mirrored(direction: StringName) -> bool:
	return MIRROR_OF.has(DIRECTIONS.find(direction))


## Direction id for a grid step, or an empty StringName for Vector2i.ZERO.
static func direction_from_vector(step: Vector2i) -> StringName:
	var clamped := Vector2i(signi(step.x), signi(step.y))
	for direction: StringName in DIRECTION_VECTORS:
		if DIRECTION_VECTORS[direction] == clamped:
			return direction
	return &""


## Nearest of the 8 directions to any vector, such as analog stick input or a
## free-movement velocity. Returns an empty StringName for Vector2.ZERO.
static func nearest_direction(vector: Vector2) -> StringName:
	if vector.is_zero_approx():
		return &""
	var snapped_angle: float = snappedf(vector.angle(), PI / 4.0)
	return direction_from_vector(Vector2i(Vector2.from_angle(snapped_angle).round()))
