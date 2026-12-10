class_name GymBlockBuilder
extends RefCounted
## Builds the Gym's raised blocks as nodes: block tops, front faces, ramps and
## the walls over doors (lintels), from a GymLayout. Used by GymMap, which
## owns the nodes; this keeps the drawing rules out of the map.
##
## Drawing (Documentation/World.md → "Height levels"): a block's top is drawn
## level_height px higher per level, and its front face fills the gap down to
## the cell in front of it, one segment per level. Each piece is its own
## y-sorted node: a block's top sorts at its back edge and its face at its
## front edge, so a character in front of a wall always draws over it and a
## character behind it is hidden.
##
## It also remembers every shape it made, with the height of its block, so
## set_materials() can give them a material per height (the see-through
## circle), and the tops over each building's front wall, which
## set_inner_walls_alpha() hides while the player is inside.

## Placeholder colours. TODO: replace with real tile art.
const COLOR_WALL_TOP := Color("#7d8a66")
const COLOR_WALL_EDGE := Color("#5f6b4c")
const COLOR_WALL_FRONT := Color("#4a543b")
const COLOR_WALL_SEAM := Color("#353c2b")
const COLOR_LEDGE_LIP := Color("#d8c27a")
const COLOR_LEDGE_FRONT := Color("#6b5d3a")
const COLOR_RAMP := Color("#a39470")
const COLOR_RAMP_STEP := Color("#8a7c5a")
const COLOR_HOUSE_TOP := Color("#9b7653")
const COLOR_HOUSE_EDGE := Color("#7d5c3e")
const COLOR_HOUSE_FRONT := Color("#b59873")
## How much lighter a block's top gets per level above 1, so heights read apart.
const TOP_LIGHTEN_PER_LEVEL: float = 0.12
## Width of a top's left, right and back edges, and of a ledge's lip, in pixels.
const WALL_EDGE_WIDTH: float = 4.0
## Lines drawn across a ramp, as fractions of the way up.
const RAMP_STEPS: Array[float] = [0.25, 0.5, 0.75]
const BACK_CORNERS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(1, -1)]
## A cell's corners, from (0, 0) top-left to (1, 1) bottom-right, clockwise.
const CELL_CORNERS: Array[Vector2] = [
	Vector2(0.0, 0.0),
	Vector2(1.0, 0.0),
	Vector2(1.0, 1.0),
	Vector2(0.0, 1.0),
]
## Meta on every piece: the height of the block it belongs to.
const WALL_LEVEL_META: StringName = &"wall_level"
const TILE: int = GymMap.TILE

var _map: Node2D
var _layout: GymLayout
var _level_height: float
var _door_height: float
## Every shape of every wall, top, ramp and roof -> the height of the block it
## belongs to, for set_materials().
var _shape_levels: Dictionary[CanvasItem, int] = {}
## Returns the material for a block height: func(level: int) -> Material.
## Null (the default) draws walls plainly.
var _material_for_level: Callable = func(_level: int) -> Material: return null
## Building -> its south wall tops (and the top over its door), which cover its
## inside from this view. Hidden while the player is inside.
var _inner_tops: Dictionary[int, Array] = {}
## Building -> the edge strips on the inner side of its south corners. Shown
## only while the south wall tops are hidden, so the side walls keep an edge
## down to the bottom.
var _inner_edges: Dictionary[int, Array] = {}


## map is the node the pieces are added to; layout the room they're built
## from. level_height: pixels one level rises on screen. door_height: how tall
## a door's opening is, in pixels.
func _init(map: Node2D, layout: GymLayout, level_height: float, door_height: float) -> void:
	_map = map
	_layout = layout
	_level_height = level_height
	_door_height = door_height


## Adds a cell's front face, and its top or ramp if it has one. Not for door,
## gate or fence cells.
func add_block(cell: Vector2i) -> void:
	_add_faces(cell)
	if _layout.is_ramp(cell):
		_add_ramp(cell)
	elif _layout.get_height(cell) > 0:
		_add_top(cell)


## Adds the wall above a door: its top, level with the walls beside it, and
## (in an east-west wall) its face down to the top of the opening. Both sort at
## the cell's front edge, so a character walking through draws under it.
func add_lintel(cell: Vector2i) -> void:
	if not _layout.has_lintel(cell):
		return
	var height: int = _layout.get_lintel(cell)
	var sort_y := GymMap.get_face_sort_y(cell)
	var lintel := _make_piece("Lintel_%d_%d" % [cell.x, cell.y], cell, sort_y, height)
	var lintel_top := _make_piece("LintelTop_%d_%d" % [cell.x, cell.y], cell, sort_y, height)
	_register_inner_top(lintel_top, cell)
	var lift: float = height * _level_height
	var bottom := float((cell.y + 1) * TILE)
	var top_area := Rect2(cell.x * TILE, cell.y * TILE - lift, TILE, TILE)
	var is_house: bool = _layout.is_part_of_building(cell)
	_add_rect(lintel_top, top_area, COLOR_HOUSE_TOP if is_house else COLOR_WALL_TOP)
	if _layout.get_height(cell + Vector2i.UP) < height:
		var edge := Rect2(top_area.position, Vector2(TILE, WALL_EDGE_WIDTH))
		_add_rect(lintel_top, edge, _edge_color(is_house))
	if not _layout.is_horizontal_passage(cell) or lift <= _door_height:
		return
	var face := Rect2(cell.x * TILE, bottom - lift, TILE, lift - _door_height)
	_add_rect(lintel, face, COLOR_HOUSE_FRONT if is_house else COLOR_WALL_FRONT)


## Gives a shape made elsewhere (a roof) the material for a block height, now
## and whenever set_materials() is called.
func register_shape(shape: CanvasItem, level: int) -> void:
	_shape_levels[shape] = level
	shape.material = _material_for_level.call(level)


## Gives every shape a material chosen by the height of its block:
## material_for_level is func(level: int) -> Material. Applies to shapes
## already built and any built later.
func set_materials(material_for_level: Callable) -> void:
	_material_for_level = material_for_level
	for shape: CanvasItem in _shape_levels:
		shape.material = _material_for_level.call(_shape_levels[shape])


## Sets how visible a building's south wall tops are (0 hidden, 1 shown). The
## edge strips inside its south corners show the opposite way.
func set_inner_walls_alpha(building: int, alpha: float) -> void:
	for piece: Node2D in _inner_tops.get(building, []):
		piece.modulate.a = alpha
	for piece: Node2D in _inner_edges.get(building, []):
		piece.modulate.a = 1.0 - alpha


## Adds the flat top of a block, with an edge on each side (except the front)
## whose neighbour is lower.
func _add_top(cell: Vector2i) -> void:
	var height := _layout.get_height(cell)
	var top_name := "Top_%d_%d" % [cell.x, cell.y]
	var top := _make_piece(top_name, cell, GymMap.get_top_sort_y(cell), height)
	_register_inner_top(top, cell)
	var area := Rect2(_get_top_corner(cell), Vector2.ONE * TILE)
	var edge := WALL_EDGE_WIDTH
	var is_house: bool = _layout.is_part_of_building(cell)
	var color := COLOR_WALL_TOP.lightened(TOP_LIGHTEN_PER_LEVEL * (height - 1))
	if is_house:
		color = COLOR_HOUSE_TOP
	var edge_color := _edge_color(is_house)
	_add_rect(top, area, color)
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
		if _is_lower(cell, side):
			_add_rect(top, _get_side_strip(area, side), edge_color)
	for back_corner: Vector2i in BACK_CORNERS:
		if _is_inner_corner(cell, back_corner):
			var x: float = area.position.x if back_corner.x < 0 else area.end.x - edge
			_add_rect(top, Rect2(x, area.position.y, edge, edge), edge_color)
	var drop := _layout.get_ledge_drop(cell)
	if drop != Vector2i.ZERO:
		_add_rect(top, _get_side_strip(area, drop), COLOR_LEDGE_LIP)


## Returns the top-left corner of a block's top, drawn raised by its height.
func _get_top_corner(cell: Vector2i) -> Vector2:
	return Vector2(cell * TILE) - Vector2(0.0, _layout.get_height(cell) * _level_height)


## Returns true if the neighbour on one side is lower than this cell. The wall
## over a door (its lintel) counts as being as high as the lintel.
func _is_lower(cell: Vector2i, side: Vector2i) -> bool:
	var neighbour := cell + side
	var height: int = _layout.get_edge_height(neighbour, -side)
	if _layout.has_lintel(neighbour):
		height = _layout.get_lintel(neighbour)
	return height < _layout.get_height(cell)


## Returns true if both neighbours next to a back corner are as high as this
## cell but the diagonal isn't.
func _is_inner_corner(cell: Vector2i, corner: Vector2i) -> bool:
	return (
			not _is_lower(cell, Vector2i(corner.x, 0))
			and not _is_lower(cell, Vector2i(0, corner.y))
			and _layout.get_height(cell + corner) < _layout.get_height(cell)
	)


## Returns the WALL_EDGE_WIDTH strip along one side of a cell-sized area: the
## edge of a top, or the lip of a ledge's drop side.
func _get_side_strip(area: Rect2, side: Vector2i) -> Rect2:
	var edge := WALL_EDGE_WIDTH
	match side:
		Vector2i.UP:
			return Rect2(area.position, Vector2(TILE, edge))
		Vector2i.LEFT:
			return Rect2(area.position, Vector2(edge, TILE))
		Vector2i.RIGHT:
			return Rect2(area.end.x - edge, area.position.y, edge, TILE)
	return Rect2(area.position.x, area.end.y - edge, TILE, edge)


## Adds the front face of a cell, from the height of the cell in front of it up
## to this cell's front edge: one wall segment per level, with a seam between
## them, so stacked levels read as walls on top of walls.
func _add_faces(cell: Vector2i) -> void:
	var bottom_height := _layout.get_edge_height(cell + Vector2i.DOWN, Vector2i.UP)
	var top_height := _layout.get_edge_height(cell, Vector2i.DOWN)
	if top_height <= bottom_height:
		return
	var face_name := "Face_%d_%d" % [cell.x, cell.y]
	var face := _make_piece(face_name, cell, GymMap.get_face_sort_y(cell), top_height)
	var is_ledge_front: bool = _layout.get_ledge_drop(cell) == Vector2i.DOWN
	var color: Color = COLOR_LEDGE_FRONT if is_ledge_front else COLOR_WALL_FRONT
	if _layout.is_part_of_building(cell):
		color = COLOR_HOUSE_FRONT
	var bottom := float((cell.y + 1) * TILE)
	for level: int in range(bottom_height, top_height):
		var segment_top: float = bottom - (level + 1) * _level_height
		var area := Rect2(cell.x * TILE, segment_top, TILE, _level_height)
		_add_rect(face, area, color)
		if level > bottom_height:
			# A dark seam where this segment sits on the one below.
			var seam := Rect2(area.position.x, area.end.y - 1.0, TILE, 1.0)
			_add_rect(face, seam, COLOR_WALL_SEAM)


## Adds a ramp's sloped surface with step lines across it. Ramps going up east
## or west also show a triangle of wall under their front edge. A ramp sorts
## like a block's top, so characters on it draw over it.
func _add_ramp(cell: Vector2i) -> void:
	var up := _layout.get_ramp_up(cell)
	var ramp_name := "Ramp_%d_%d" % [cell.x, cell.y]
	var level := _layout.get_height(cell) + 1
	var ramp := _make_piece(ramp_name, cell, GymMap.get_top_sort_y(cell), level)
	var corners := PackedVector2Array()
	for corner: Vector2 in CELL_CORNERS:
		corners.append(_get_ramp_point(cell, corner))
	_add_polygon(ramp, corners, COLOR_RAMP)
	var across := Vector2(absi(up.y), absi(up.x))
	for step: float in RAMP_STEPS:
		var middle := Vector2(0.5, 0.5) + Vector2(up) * (step - 0.5)
		var line := Line2D.new()
		line.width = 1.0
		line.default_color = COLOR_RAMP_STEP
		line.add_point(_get_ramp_point(cell, middle - across * 0.5) - ramp.position)
		line.add_point(_get_ramp_point(cell, middle + across * 0.5) - ramp.position)
		_add_shape(ramp, line)
	if up.x == 0:
		return
	var high_corner := Vector2(1.0, 1.0) if up.x > 0 else Vector2(0.0, 1.0)
	var low_corner := Vector2(1.0 - high_corner.x, 1.0)
	var high_point := _get_ramp_point(cell, high_corner)
	var low_point := _get_ramp_point(cell, low_corner)
	var side := PackedVector2Array([high_point, Vector2(high_point.x, low_point.y), low_point])
	_add_polygon(ramp, side, COLOR_WALL_FRONT)


## Returns where a point of a ramp's surface is drawn, in map space. inside is
## the point within the cell, from (0, 0) top-left to (1, 1).
func _get_ramp_point(cell: Vector2i, inside: Vector2) -> Vector2:
	var height: float = _layout.get_ground_height(cell, inside)
	return (Vector2(cell) + inside) * TILE - Vector2(0.0, height * _level_height)


## Remembers a top piece if it belongs to a building's south (front) wall,
## not counting the corners, which cover the side walls rather than the inside.
func _register_inner_top(piece: Node2D, cell: Vector2i) -> void:
	var building := _layout.get_building_of(cell)
	if building < 0:
		return
	var rect := _layout.get_building_rect(building)
	if cell.y != rect.end.y - 1:
		return
	if cell.x > rect.position.x and cell.x < rect.end.x - 1:
		_add_to_building_list(_inner_tops, building, piece)
	elif cell.x == rect.position.x:
		_add_inner_edge(cell, Vector2i.RIGHT, building)
	else:
		_add_inner_edge(cell, Vector2i.LEFT, building)


## Adds the edge strip a building's south corner shows on its inner side while
## the south wall next to it is hidden. Hidden to start with.
func _add_inner_edge(cell: Vector2i, side: Vector2i, building: int) -> void:
	var edge_name := "InnerEdge_%d_%d" % [cell.x, cell.y]
	var sort_y := GymMap.get_top_sort_y(cell) + 0.5
	var piece := _make_piece(edge_name, cell, sort_y, _layout.get_height(cell))
	var area := Rect2(_get_top_corner(cell), Vector2.ONE * TILE)
	_add_rect(piece, _get_side_strip(area, side), COLOR_HOUSE_EDGE)
	piece.modulate.a = 0.0
	_add_to_building_list(_inner_edges, building, piece)


static func _add_to_building_list(
		lists: Dictionary[int, Array],
		building: int,
		piece: Node2D,
) -> void:
	if not lists.has(building):
		lists[building] = []
	lists[building].append(piece)


static func _edge_color(is_house: bool) -> Color:
	return COLOR_HOUSE_EDGE if is_house else COLOR_WALL_EDGE


## Returns a new y-sorted child of the map for one wall piece (see
## GymMap.make_piece()), tagged with the height of its block. Its shapes are
## added in map space with _add_rect and _add_polygon.
func _make_piece(piece_name: String, cell: Vector2i, sort_y: float, level: int) -> Node2D:
	var piece := GymMap.make_piece(_map, piece_name, cell, sort_y, _layout.get_building_of(cell))
	piece.set_meta(WALL_LEVEL_META, level)
	return piece


func _add_rect(piece: Node2D, rect: Rect2, color: Color) -> void:
	_add_polygon(piece, ShapeUtils.rect_points(rect), color)


## Adds a filled shape to a piece. points are in map space. The shape itself
## stays at the piece's origin (its sort point), which the see-through shader
## reads to tell whether a piece is in front of the player.
func _add_polygon(piece: Node2D, points: PackedVector2Array, color: Color) -> void:
	var polygon := Polygon2D.new()
	polygon.color = color
	var local_points := PackedVector2Array()
	for point: Vector2 in points:
		local_points.append(point - piece.position)
	polygon.polygon = local_points
	_add_shape(piece, polygon)


## Adds a shape to a piece and gives it the material for its block's height.
func _add_shape(piece: Node2D, shape: CanvasItem) -> void:
	piece.add_child(shape)
	register_shape(shape, piece.get_meta(WALL_LEVEL_META))
