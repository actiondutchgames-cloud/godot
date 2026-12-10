class_name CharacterSheet
extends RefCounted
## Layout of animated character sprite sheets.
##
## Part PNGs hold the 5 drawn directions (rows 0-4). Baked sheets add the 3
## west-facing directions (rows 5-7) by mirroring their east-facing twins.
## Every row has the same columns: idle, then walk, then run.
## See Documentation/ArtStyle.md for the drawing rules.

const FRAME_SIZE: int = 32
const COLUMNS: int = 11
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
## Animation -> [first column, frame count, frames per second].
const ANIMATIONS: Dictionary[StringName, Array] = {
	IDLE: [0, 1, 1.0],
	WALK: [1, 4, 8.0],
	RUN: [5, 6, 18.0],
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
