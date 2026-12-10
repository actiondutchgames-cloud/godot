class_name GymMap
extends Node2D
## The Gym's level: a grid read from a text layout, with a floor and walls.
##
## Each character in the layout is one cell: "#" is a wall, "P" is where the
## player starts, anything else is floor. Edit the layout in the Inspector to
## reshape the room. Walls draw an edge only on sides that don't touch another
## wall (see Documentation/World.md → "Wall shapes").
##
## This node is y-sorted: walls and anything added as a child (the player,
## later enemies or props) draw in order of their feet.

## Pixels per cell.
const TILE: int = 32
## A character's feet are this far below its position (sprite centre, feet on
## row 30 of the 32 px frame). Walls sort at their base minus this, so a
## character draws in front of a wall exactly when its feet are below the base.
const FEET_OFFSET: float = 14.0
const WALL_CHAR: String = "#"
const PLAYER_START_CHAR: String = "P"
const DEFAULT_LAYOUT: String = """
########################
#......................#
#..P...................#
#......####............#
#......####.....#......#
#......##.......#...#..#
#......##.......#......#
#...............#......#
#..#.......#...........#
#......................#
#....######............#
#..................#...#
#......................#
########################
"""
## Placeholder floor and wall colours. TODO: replace with real tile art.
const COLOR_FLOOR_LIGHT := Color("#c9d4b0")
const COLOR_FLOOR_DARK := Color("#bcc8a2")
const COLOR_WALL_TOP := Color("#7d8a66")
const COLOR_WALL_EDGE := Color("#5f6b4c")
const COLOR_WALL_FRONT := Color("#4a543b")
## Width of a wall's left, right and top edges, in pixels.
const WALL_EDGE_WIDTH: float = 4.0
## Height of a wall's front face (its bottom edge), in pixels.
const WALL_FRONT_HEIGHT: float = 8.0
const CORNERS: Array[Vector2i] = [
	Vector2i(-1, -1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
	Vector2i(1, 1),
]

## The room, one text character per cell. See the class description.
@export_multiline var layout: String = DEFAULT_LAYOUT

## Width and height of the map, in cells.
var size := Vector2i.ZERO
## Where the "P" is in the layout. If there is none, the first floor cell.
var player_start := Vector2i.ZERO

var _walls: Dictionary[Vector2i, bool] = {}


func _ready() -> void:
	_parse_layout()
	for cell: Vector2i in _walls:
		add_child(_make_wall(cell))
	queue_redraw()


func _draw() -> void:
	for y: int in size.y:
		for x: int in size.x:
			var color: Color = COLOR_FLOOR_LIGHT if (x + y) % 2 == 0 else COLOR_FLOOR_DARK
			draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), color)


## Returns true if the cell is a wall.
func is_wall(cell: Vector2i) -> bool:
	return _walls.has(cell)


## Returns true if a character may stand in the cell: inside the map and not a wall.
## Pass this as GridCharacter.can_enter.
func can_enter(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell) and not is_wall(cell)


func _parse_layout() -> void:
	_walls.clear()
	var has_player_start: bool = false
	var rows := _get_layout_rows()
	size = Vector2i(0, rows.size())
	for y: int in rows.size():
		var row := rows[y]
		size.x = maxi(size.x, row.length())
		for x: int in row.length():
			var symbol := row[x]
			if symbol == WALL_CHAR:
				_walls[Vector2i(x, y)] = true
			elif symbol == PLAYER_START_CHAR:
				player_start = Vector2i(x, y)
				has_player_start = true
	if not has_player_start:
		player_start = _find_first_floor()
		push_warning("GymMap: no \"%s\" in the layout, starting the player at %s."
				% [PLAYER_START_CHAR, player_start])


## Returns the layout's rows without blank lines before or after the room.
## Spaces inside a row are kept, since every character is a cell.
func _get_layout_rows() -> Array[String]:
	var rows: Array[String] = []
	for line: String in layout.split("\n"):
		rows.append(line.trim_suffix("\r"))
	while not rows.is_empty() and rows[0].strip_edges().is_empty():
		rows.pop_front()
	while not rows.is_empty() and rows[-1].strip_edges().is_empty():
		rows.pop_back()
	return rows


## Returns the first cell, row by row, that isn't a wall, or (0, 0) if the map is
## all walls.
func _find_first_floor() -> Vector2i:
	for y: int in size.y:
		for x: int in size.x:
			if can_enter(Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i.ZERO


## Builds the block for one wall cell. Its position is its sort point: the bottom
## of the cell, raised by FEET_OFFSET so it compares with a character's feet.
## Each side gets an edge only if the neighbour on that side isn't a wall; inner
## corners of a large block get a small corner edge.
func _make_wall(cell: Vector2i) -> Node2D:
	var wall := Node2D.new()
	wall.name = "Wall_%d_%d" % [cell.x, cell.y]
	wall.position = Vector2(cell.x * TILE, (cell.y + 1) * TILE - FEET_OFFSET)
	# The cell in the wall's own space, so the block covers exactly its cell.
	var area := Rect2(0.0, FEET_OFFSET - TILE, TILE, TILE)
	var edge := WALL_EDGE_WIDTH
	var front := WALL_FRONT_HEIGHT

	wall.add_child(_make_rect(area, COLOR_WALL_TOP))
	if not is_wall(cell + Vector2i.LEFT):
		wall.add_child(_make_rect(Rect2(area.position, Vector2(edge, TILE)), COLOR_WALL_EDGE))
	if not is_wall(cell + Vector2i.RIGHT):
		var right := Rect2(area.end.x - edge, area.position.y, edge, TILE)
		wall.add_child(_make_rect(right, COLOR_WALL_EDGE))
	if not is_wall(cell + Vector2i.UP):
		wall.add_child(_make_rect(Rect2(area.position, Vector2(TILE, edge)), COLOR_WALL_EDGE))
	for corner: Vector2i in CORNERS:
		if _is_inner_corner(cell, corner):
			wall.add_child(_make_corner(area, corner))
	if not is_wall(cell + Vector2i.DOWN):
		var bottom := Rect2(area.position.x, area.end.y - front, TILE, front)
		wall.add_child(_make_rect(bottom, COLOR_WALL_FRONT))
	return wall


## Returns true if both neighbours next to a corner are walls but the diagonal isn't.
func _is_inner_corner(cell: Vector2i, corner: Vector2i) -> bool:
	return (
			is_wall(cell + Vector2i(corner.x, 0))
			and is_wall(cell + Vector2i(0, corner.y))
			and not is_wall(cell + corner)
	)


func _make_corner(area: Rect2, corner: Vector2i) -> Polygon2D:
	var is_bottom: bool = corner.y > 0
	var corner_size := Vector2(WALL_EDGE_WIDTH, WALL_FRONT_HEIGHT if is_bottom else WALL_EDGE_WIDTH)
	var x: float = area.position.x if corner.x < 0 else area.end.x - corner_size.x
	var y: float = area.end.y - corner_size.y if is_bottom else area.position.y
	var color: Color = COLOR_WALL_FRONT if is_bottom else COLOR_WALL_EDGE
	return _make_rect(Rect2(Vector2(x, y), corner_size), color)


func _make_rect(rect: Rect2, color: Color) -> Polygon2D:
	var polygon := Polygon2D.new()
	polygon.color = color
	polygon.polygon = PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])
	return polygon
