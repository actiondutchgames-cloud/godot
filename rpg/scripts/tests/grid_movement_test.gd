extends Node2D
## Test scene: walk and run a customised character freely over a 2D grid.
##
## Arrows, WASD or a gamepad's left stick move in any direction. Hold Shift to
## run. Press R for a random look, T to reset it. Walls of every shape (a large
## block, thin walls, pillars) show how the character slides along them. Each
## wall cell draws an edge only on sides that don't touch another wall. Walls
## and the character are y-sorted, so a wall lower on screen draws in front.
## Input is read directly so project.godot needs no input actions yet.

const TILE: int = 32
const GRID_SIZE := Vector2i(16, 10)
const COLOR_LIGHT := Color("#c9d4b0")
const COLOR_DARK := Color("#bcc8a2")
const COLOR_LINE := Color("#a7b48c")
## Test-only placeholder colours for walls: the top, the edges on exposed
## left, right and top sides, and the front face on an exposed bottom side.
const COLOR_WALL_TOP := Color("#7d8a66")
const COLOR_WALL_EDGE := Color("#5f6b4c")
const COLOR_WALL_FRONT := Color("#4a543b")
## Width of a wall's left, right and top edges, in pixels.
const WALL_EDGE_WIDTH: int = 4
## Height of a wall's front face (its bottom edge), in pixels.
const WALL_FRONT_HEIGHT: int = 8
## A character's feet are this far below its position (sprite centre, feet on
## row 30 of the 32 px frame). Walls sort at their base minus this, so the
## character draws in front of a wall exactly when its feet are below the wall's base.
const FEET_OFFSET: float = 14.0
## Wall cells: one of each shape, to try edges, sliding and draw order.
const BLOCKED: Array[Vector2i] = [
	# Large L-shaped block (has outer and inner corners).
	Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1),
	Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2),
	Vector2i(1, 3), Vector2i(2, 3),
	Vector2i(1, 4), Vector2i(2, 4),
	# Thin vertical wall.
	Vector2i(11, 2), Vector2i(11, 3), Vector2i(11, 4), Vector2i(11, 5), Vector2i(11, 6),
	# Thin horizontal wall.
	Vector2i(6, 8), Vector2i(7, 8), Vector2i(8, 8), Vector2i(9, 8), Vector2i(10, 8),
	# Pillars (single cells).
	Vector2i(14, 2), Vector2i(4, 7), Vector2i(14, 7),
]
## Left-stick values smaller than this are ignored.
const STICK_DEADZONE: float = 0.2

@export var options: CharacterOptions
@export var default_appearance: CharacterAppearance

var _appearance: CharacterAppearance

@onready var _world: Node2D = $World
@onready var _character: GridCharacter = $World/GridCharacter
@onready var _sprite: AnimatedSprite2D = $World/GridCharacter/Sprite
@onready var _camera: Camera2D = $Camera2D
@onready var _status: Label = $UI/Status


func _ready() -> void:
	# The character moves before this node's _process, so the camera follows its
	# new position instead of lagging a frame behind.
	_character.process_priority = -1
	_appearance = default_appearance.duplicate()
	_character.tile_size = TILE
	_character.can_enter = func(_from: Vector2i, target: Vector2i) -> bool:
		return Rect2i(Vector2i.ZERO, GRID_SIZE).has_point(target) and not BLOCKED.has(target)
	_character.place_at(GRID_SIZE / 2)
	for cell: Vector2i in BLOCKED:
		_world.add_child(_make_wall(cell))
	_rebake()
	_camera.position = _character.position
	queue_redraw()


func _process(_delta: float) -> void:
	_character.move_direction = _read_direction()
	_character.is_running = Input.is_physical_key_pressed(KEY_SHIFT)
	_camera.position = _character.position
	_status.text = "Position %s   cell %s   facing %s   %s" % [
		_character.position.round(), _character.cell, _character.facing, _sprite.animation]


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_R:
			_randomize()
		KEY_T:
			_appearance = default_appearance.duplicate()
			_rebake()


func _draw() -> void:
	for y: int in GRID_SIZE.y:
		for x: int in GRID_SIZE.x:
			var color: Color = COLOR_LIGHT if (x + y) % 2 == 0 else COLOR_DARK
			draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), color)
	var size: Vector2 = Vector2(GRID_SIZE * TILE)
	for x: int in GRID_SIZE.x + 1:
		draw_line(Vector2(x * TILE, 0), Vector2(x * TILE, size.y), COLOR_LINE)
	for y: int in GRID_SIZE.y + 1:
		draw_line(Vector2(0, y * TILE), Vector2(size.x, y * TILE), COLOR_LINE)


## Keyboard gives 8 directions; the left stick gives any angle and speed.
func _read_direction() -> Vector2:
	var direction := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		direction.x -= 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		direction.x += 1.0
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W):
		direction.y -= 1.0
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S):
		direction.y += 1.0
	if direction != Vector2.ZERO:
		return direction.normalized()
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if stick.length() < STICK_DEADZONE:
		return Vector2.ZERO
	return stick.limit_length(1.0)


## A wall block for one cell. Its position is its sort point: the bottom of the
## cell, raised by FEET_OFFSET so it compares with the character's feet.
##
## Each side gets an edge only if the neighbour on that side isn't a wall, so
## connected cells read as one shape: a large block gets edges around its
## outside, a thin wall along both long sides plus its end caps, and a pillar
## on all four sides. Inner corners of a large block get a small corner edge.
func _make_wall(cell: Vector2i) -> Node2D:
	var wall := Node2D.new()
	wall.name = "Wall_%d_%d" % [cell.x, cell.y]
	wall.position = Vector2(cell.x * TILE, (cell.y + 1) * TILE - FEET_OFFSET)
	# The cell in the wall's own space, so the block covers exactly its cell.
	var area := Rect2(0.0, FEET_OFFSET - TILE, TILE, TILE)
	var edge: float = WALL_EDGE_WIDTH
	var front: float = WALL_FRONT_HEIGHT
	var left_open: bool = not _is_wall(cell + Vector2i.LEFT)
	var right_open: bool = not _is_wall(cell + Vector2i.RIGHT)
	var top_open: bool = not _is_wall(cell + Vector2i.UP)
	var bottom_open: bool = not _is_wall(cell + Vector2i.DOWN)

	wall.add_child(_make_rect(area, COLOR_WALL_TOP))
	if left_open:
		wall.add_child(_make_rect(Rect2(area.position.x, area.position.y, edge, TILE), COLOR_WALL_EDGE))
	if right_open:
		wall.add_child(_make_rect(Rect2(area.end.x - edge, area.position.y, edge, TILE), COLOR_WALL_EDGE))
	if top_open:
		wall.add_child(_make_rect(Rect2(area.position.x, area.position.y, TILE, edge), COLOR_WALL_EDGE))
	# Inner corners: both neighbours on a corner are walls, but the diagonal isn't.
	for corner: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		if not _is_wall(cell + Vector2i(corner.x, 0)) or not _is_wall(cell + Vector2i(0, corner.y)):
			continue
		if _is_wall(cell + corner):
			continue
		var is_bottom: bool = corner.y > 0
		var size := Vector2(edge, front if is_bottom else edge)
		var x: float = area.position.x if corner.x < 0 else area.end.x - size.x
		var y: float = area.end.y - size.y if is_bottom else area.position.y
		wall.add_child(_make_rect(Rect2(Vector2(x, y), size), COLOR_WALL_FRONT if is_bottom else COLOR_WALL_EDGE))
	if bottom_open:
		wall.add_child(_make_rect(Rect2(area.position.x, area.end.y - front, TILE, front), COLOR_WALL_FRONT))
	return wall


func _is_wall(cell: Vector2i) -> bool:
	return BLOCKED.has(cell)


func _make_rect(rect: Rect2, color: Color) -> Polygon2D:
	var polygon := Polygon2D.new()
	polygon.color = color
	polygon.polygon = PackedVector2Array([
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y),
	])
	return polygon


func _rebake() -> void:
	var animation: StringName = _sprite.animation
	_sprite.sprite_frames = CharacterSpriteBaker.bake_sprite_frames(_appearance, options)
	if _sprite.sprite_frames.has_animation(animation):
		_sprite.play(animation)
	else:
		_sprite.play(CharacterSheet.animation_name(CharacterSheet.IDLE, _character.facing))


func _randomize() -> void:
	_appearance.hair = options.hair_styles.pick_random().id
	_appearance.hair_color = options.hair_colors.pick_random().id
	_appearance.eyes = options.eye_styles.pick_random().id
	_appearance.skin = options.skin_tones.pick_random().id
	_appearance.top = options.tops.pick_random().id
	_appearance.top_color = options.cloth_colors.pick_random().id
	_appearance.bottoms = options.bottoms.pick_random().id
	_appearance.bottoms_color = options.cloth_colors.pick_random().id
	_appearance.footwear = options.footwear.pick_random().id
	_appearance.footwear_color = options.leather_colors.pick_random().id
	_rebake()
