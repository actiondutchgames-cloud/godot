class_name GymMap
extends Node2D
## The Gym's level: a grid read from a text layout, with height levels.
##
## Each character in the layout is one cell (the symbols are listed in
## Documentation/Gym.md → "Changing the room"). Every cell has a height in
## levels: 0 is the floor, walls are raised blocks you can stand on once a ramp
## leads up to them. Taller blocks are drawn as walls stacked on walls. Ledges
## are one-way: you can drop off them but not climb them.
##
## Drawing (Documentation/World.md → "Height levels"): a block's top is drawn
## level_height px higher per level, and its front face fills the gap down to
## the cell in front of it, one segment per level. Everything, walls and
## characters, is y-sorted together by the feet: a block's top sorts at its
## back edge and its face at its front edge, so a character in front of a wall
## always draws over it and a character behind it is hidden.
##
## Wall shapes can be given materials per block height (set_wall_materials),
## which lets the see-through circle fade walls that are in front of the player.
##
## Buildings, fences, doors and gates (Documentation/Gym.md → "Changing the
## room"): building walls ring an indoor floor; each ring becomes one building
## with a roof (GymRoof). Doors and gates are Door scenes (door_scene,
## gate_scene) placed on their cells; the map blocks a passage's cell while it's
## closed (a gate only with its thin posts and panel, which pushes characters
## as it swings). Every node in the map is tagged with the building it belongs to, so
## shade_outside() can darken everything outside one building.

## Pixels per cell.
const TILE: int = 32
## z_index of the floor, below everything in the map. Overlays drawn on the
## floor (like the grid lines) use a z_index between this and 0.
const FLOOR_Z_INDEX: int = -2
## How far in front of its back edge a block's top sorts, and how far behind
## its front edge its face sorts, in pixels. Keeps the top over the face of a
## taller block behind it. Both must stay smaller than a character's collision
## half height (GridCharacter.collision_half_size.y), so a character that is
## touching a wall still sorts on the correct side of it.
const TOP_SORT_INSET: float = 2.0
const FACE_SORT_INSET: float = 3.0
const WALL_LEVEL_META: StringName = &"wall_level"
## Meta on every node of the map: index of the building it belongs to, or -1.
const BUILDING_META: StringName = &"building"
## How far behind a building's front edge its roof sorts, in pixels. Just
## less than FACE_SORT_INSET, so the roof draws over the building's front wall.
const ROOF_SORT_INSET: float = 2.5
## A character's feet are this far below its position (sprite centre, feet on
## row 30 of the 32 px frame). Faces sort at their base minus this, so a
## character draws in front of a wall exactly when its feet are below the base.
const FEET_OFFSET: float = 14.0
const WALL_CHAR: String = "#"
const PLAYER_START_CHAR: String = "P"
const BUILDING_WALL_CHAR: String = "B"
const INDOOR_FLOOR_CHAR: String = ","
const DOOR_CHAR: String = "D"
const GATE_CHAR: String = "G"
const FENCE_CHAR: String = "="
## Ramp symbol -> the direction the ramp goes up toward.
const RAMP_CHARS: Dictionary[String, Vector2i] = {
	"^": Vector2i.UP,
	"v": Vector2i.DOWN,
	"<": Vector2i.LEFT,
	">": Vector2i.RIGHT,
}
## Ledge symbol -> the direction you can drop off it.
const LEDGE_CHARS: Dictionary[String, Vector2i] = {
	"n": Vector2i.UP,
	"s": Vector2i.DOWN,
	"w": Vector2i.LEFT,
	"e": Vector2i.RIGHT,
}
const DEFAULT_LAYOUT: String = """
##########################################
#........................................#
#..P.....................................#
#...........#####.........BBBBBBBB.......#
#......#######22#....3....B,,,,,,B.......#
#......####>2222#.........B,,,,,,B.......#
#......#########.....2....B,,,,,,B.......#
#......ssss^#####.........B,,,,,,B.......#
#.........................BBBDBBBB.......#
#..#.....................................#
#.........222..........=====G====........#
#....######............=........=........#
#..................#...=........=........#
#..................#...=........=........#
#......................==========........#
##########################################
"""
## Placeholder colours. TODO: replace with real tile art.
const COLOR_FLOOR_LIGHT := Color("#c9d4b0")
const COLOR_FLOOR_DARK := Color("#bcc8a2")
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
const COLOR_INDOOR_LIGHT := Color("#c9a77a")
const COLOR_INDOOR_DARK := Color("#bd9a6c")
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

## The room, one text character per cell. See the class description.
@export_multiline var layout: String = DEFAULT_LAYOUT
## Pixels one level of height rises on screen: the height of one wall segment.
## Characters' ElevationView must use the same value (the Gym copies it over).
@export var level_height: float = 16.0
## How many levels high building walls ("B") are.
@export var building_wall_height: int = 2
## How tall a door's opening is, in pixels. The wall above it is the lintel.
@export var door_height: float = 26.0
## Scenes placed on door ("D") and gate ("G") cells. Their root must be a Door.
@export var door_scene: PackedScene
@export var gate_scene: PackedScene

## Width and height of the map, in cells.
var size := Vector2i.ZERO
## Where the "P" is in the layout. If there is none, the first floor cell.
var player_start := Vector2i.ZERO

## Cell -> height in levels. Cells not listed are floor (0). A ramp's height is
## its low end.
var _heights: Dictionary[Vector2i, int] = {}
## Ramp cell -> the direction it goes up toward.
var _ramps: Dictionary[Vector2i, Vector2i] = {}
## Ledge cell -> the direction you can drop off it.
var _ledges: Dictionary[Vector2i, Vector2i] = {}
## Fence cells, door cells and gate cells.
var _fences: Dictionary[Vector2i, bool] = {}
var _doors: Dictionary[Vector2i, bool] = {}
var _gates: Dictionary[Vector2i, bool] = {}
## Door cells that are closed (blocked). Gates block with solids instead.
var _closed: Dictionary[Vector2i, bool] = {}
## Door or gate cell -> its Door (a Gate is a Door).
var _passages: Dictionary[Vector2i, Door] = {}
## A building's south wall tops (and the top over its door), which cover its
## inside from this view -> the building. Hidden while the player is inside.
var _inner_tops: Dictionary[Node2D, int] = {}
## Edge strips on the inner side of a building's south corners -> the building.
## Shown only while the south wall tops are hidden, so the side walls keep an
## edge down to the bottom.
var _inner_edges: Dictionary[Node2D, int] = {}
## Door cell -> height of the wall above it (the lintel), in levels.
var _lintels: Dictionary[Vector2i, int] = {}
## Indoor floor cells.
var _indoor: Dictionary[Vector2i, bool] = {}
## Every cell of a building (indoor floor, walls, doors) -> building index.
var _building_of: Dictionary[Vector2i, int] = {}
## Indoor floor cell -> building index. Standing here is being inside.
var _room_of: Dictionary[Vector2i, int] = {}
## Building index -> its footprint, in cells.
var _building_rects: Array[Rect2i] = []
## Building index -> its roof.
var _roofs: Array[GymRoof] = []
## Every shape of every wall, top and ramp -> the height of the block it
## belongs to, for set_wall_materials().
var _shape_levels: Dictionary[CanvasItem, int] = {}
## Returns the material for a block height: func(level: int) -> Material.
## Null (the default) draws walls plainly.
var _material_for_level: Callable = func(_level: int) -> Material: return null


func _ready() -> void:
	_parse_layout()
	# The floor gets its own node so overlays can draw between it and the walls.
	# Each building gets its own floor, so its inside can stay lit while the
	# outside darkens.
	_add_floor("Floor", -1)
	for building: int in _building_rects.size():
		_add_floor("Floor_Building_%d" % building, building)
	for y: int in size.y:
		for x: int in size.x:
			_build_cell(Vector2i(x, y))
	for building: int in _building_rects.size():
		_add_roof(building)


## Returns the height of a cell in levels: 0 for floor and outside the map. For
## a ramp, returns the height of its low end.
func get_height(cell: Vector2i) -> int:
	var height: int = _heights.get(cell, 0)
	return height


## Returns the index of the building whose indoor floor the cell is, or -1 if
## the cell is outdoors (doorways count as outdoors).
func building_at(cell: Vector2i) -> int:
	var building: int = _room_of.get(cell, -1)
	return building


## Returns a building's roof, or null if there is no such building.
func get_roof(building: int) -> GymRoof:
	if building < 0 or building >= _roofs.size():
		return null
	return _roofs[building]


## Tints everything in the map that isn't part of a building with color, and
## draws the building itself normally: walls, floor, roof, doors and characters
## standing inside it. building -1 tints everything (pass white to undo).
## Alpha is left alone, so a hidden roof stays hidden.
func shade_outside(building: int, color: Color) -> void:
	for child: Node in get_children():
		var item := child as CanvasItem
		if item == null:
			continue
		var is_inside: bool = building >= 0 and _building_of_node(item) == building
		var tint: Color = Color.WHITE if is_inside else color
		item.modulate = Color(tint, item.modulate.a)


## Returns true if the cell is part of a building: its indoor floor, walls or
## doorways.
func is_part_of_building(cell: Vector2i) -> bool:
	return _building_of.has(cell)


## Sets how visible a building's south wall tops are (0 hidden, 1 shown). From
## the inside they're the wall between the player and the camera.
func set_inner_walls_alpha(building: int, alpha: float) -> void:
	for piece: Node2D in _inner_tops:
		if _inner_tops[piece] == building:
			piece.modulate.a = alpha
	for piece: Node2D in _inner_edges:
		if _inner_edges[piece] == building:
			piece.modulate.a = 1.0 - alpha


## Returns the solid rectangles that may touch an area (this node's space):
## fence posts and rails, and the panels and posts of doors and gates. Pass
## this as GridCharacter.get_solids.
func get_solids(area: Rect2) -> Array[Rect2]:
	var solids: Array[Rect2] = []
	var first := Vector2i((area.position / TILE).floor())
	var last := Vector2i((area.end / TILE).floor())
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			if _fences.has(cell):
				solids.append_array(_get_fence_solids(cell))
	# An open panel reaches into the next cell, so passages one cell away count.
	for cell: Vector2i in _passages:
		var passage := _passages[cell]
		if passage.area.grow(TILE).intersects(area):
			solids.append_array(passage.get_solids())
	return solids


## Gives every wall, top and ramp shape a material chosen by the height of its
## block: material_for_level is func(level: int) -> Material. Used by the
## see-through circle, which needs to know how high each wall is. Applies to
## shapes already built and any built later.
func set_wall_materials(material_for_level: Callable) -> void:
	_material_for_level = material_for_level
	for shape: CanvasItem in _shape_levels:
		shape.material = _material_for_level.call(_shape_levels[shape])


## Returns true if the cell is a ramp.
func is_ramp(cell: Vector2i) -> bool:
	return _ramps.has(cell)


## Returns true if a character standing in from_cell may move into to_cell.
## Pass this as GridCharacter.can_enter. Allowed: staying on the same level,
## going up or down a ramp at either end, and dropping off a ledge in its
## direction. Leaving the map is never allowed.
func can_enter(from_cell: Vector2i, to_cell: Vector2i) -> bool:
	if not Rect2i(Vector2i.ZERO, size).has_point(to_cell):
		return false
	if _closed.has(to_cell):
		return false
	if from_cell == to_cell:
		return true
	if is_ramp(from_cell) or is_ramp(to_cell):
		return _can_cross_ramp(from_cell, to_cell)
	var from_height := get_height(from_cell)
	var to_height := get_height(to_cell)
	if to_height == from_height:
		return true
	if to_height < from_height and _ledges.has(from_cell):
		return _along(to_cell - from_cell, _ledges[from_cell]) > 0
	return false


## Returns the ground height, in levels, at a point in this node's space.
## Part way up a ramp gives a fraction. Pass this as GridCharacter.elevation_at.
func elevation_at(point: Vector2) -> float:
	var cell := Vector2i((point / TILE).floor())
	var height := float(get_height(cell))
	if not is_ramp(cell):
		return height
	var inside: Vector2 = point / TILE - Vector2(cell)
	return height + _ramp_progress(_ramps[cell], inside)


func _parse_layout() -> void:
	_heights.clear()
	_ramps.clear()
	_ledges.clear()
	_fences.clear()
	_doors.clear()
	_gates.clear()
	_closed.clear()
	_passages.clear()
	_lintels.clear()
	_indoor.clear()
	var has_player_start: bool = false
	var rows := _get_layout_rows()
	size = Vector2i(0, rows.size())
	for y: int in rows.size():
		var row := rows[y]
		size.x = maxi(size.x, row.length())
		for x: int in row.length():
			var cell := Vector2i(x, y)
			var symbol := row[x]
			if symbol == WALL_CHAR:
				_heights[cell] = 1
			elif symbol.is_valid_int() and symbol.to_int() > 0:
				_heights[cell] = symbol.to_int()
			elif RAMP_CHARS.has(symbol):
				_ramps[cell] = RAMP_CHARS[symbol]
			elif LEDGE_CHARS.has(symbol):
				_ledges[cell] = LEDGE_CHARS[symbol]
			elif symbol == BUILDING_WALL_CHAR:
				_heights[cell] = building_wall_height
			elif symbol == INDOOR_FLOOR_CHAR:
				_indoor[cell] = true
			elif symbol == DOOR_CHAR:
				_doors[cell] = true
			elif symbol == GATE_CHAR:
				_gates[cell] = true
			elif symbol == FENCE_CHAR:
				_fences[cell] = true
			elif symbol == PLAYER_START_CHAR:
				player_start = cell
				has_player_start = true
	# Ledges and ramps take their height from their neighbours, so they're
	# worked out once every block is known. Ledges first: a ramp may lead up
	# onto a ledge.
	for cell: Vector2i in _ledges:
		_heights[cell] = get_height(cell + _ledges[cell]) + 1
	for cell: Vector2i in _ramps:
		_set_ramp_height(cell)
	for cell: Vector2i in _doors:
		_set_lintel(cell)
	_find_buildings()
	if not has_player_start:
		player_start = _find_first_floor()
		push_warning("GymMap: no \"%s\" in the layout, starting the player at %s."
				% [PLAYER_START_CHAR, player_start])


## A ramp starts at the height of the cell at its low end and should lead up to
## a cell one level higher.
func _set_ramp_height(cell: Vector2i) -> void:
	var up: Vector2i = _ramps[cell]
	var base := get_height(cell - up)
	if base > 0:
		_heights[cell] = base
	var high := get_height(cell + up)
	if high != base + 1:
		push_warning("GymMap: the ramp at %s rises from level %d to %d, but leads to level %d."
				% [cell, base, base + 1, high])


## A door's lintel is as high as the walls on either side of it.
func _set_lintel(cell: Vector2i) -> void:
	var across: Vector2i = Vector2i.RIGHT if _is_horizontal_passage(cell) else Vector2i.DOWN
	var height: int = maxi(get_height(cell - across), get_height(cell + across))
	if height > 0:
		_lintels[cell] = height


## Groups indoor floor cells into buildings: each connected patch of indoor
## floor is one building, together with the walls and doors around it.
func _find_buildings() -> void:
	_building_of.clear()
	_room_of.clear()
	_building_rects.clear()
	for start: Vector2i in _indoor:
		if _room_of.has(start):
			continue
		var building: int = _building_rects.size()
		var rect := Rect2i(start, Vector2i.ONE)
		var queue: Array[Vector2i] = [start]
		_room_of[start] = building
		while not queue.is_empty():
			var cell: Vector2i = queue.pop_back()
			_building_of[cell] = building
			for y: int in range(-1, 2):
				for x: int in range(-1, 2):
					var next := cell + Vector2i(x, y)
					var is_straight: bool = x == 0 or y == 0
					if _indoor.has(next) and is_straight and not _room_of.has(next):
						_room_of[next] = building
						queue.append(next)
					elif get_height(next) > 0 or _doors.has(next):
						_building_of[next] = building
						rect = rect.expand(next)
		rect.size += Vector2i.ONE
		_building_rects.append(rect)


## Returns true if a door or gate sits in a wall or fence running east-west,
## so it's walked through north-south.
func _is_horizontal_passage(cell: Vector2i) -> bool:
	return _is_barrier(cell + Vector2i.LEFT) or _is_barrier(cell + Vector2i.RIGHT)


## Returns true for cells you can't walk across on the floor: raised blocks,
## fences, doors and gates.
func _is_barrier(cell: Vector2i) -> bool:
	return (
			get_height(cell) > 0 or _fences.has(cell)
			or _doors.has(cell) or _gates.has(cell)
	)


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


## Returns the first flat floor cell, row by row, or (0, 0) if there is none.
func _find_first_floor() -> Vector2i:
	for y: int in size.y:
		for x: int in size.x:
			var cell := Vector2i(x, y)
			if get_height(cell) == 0 and not is_ramp(cell):
				return cell
	return Vector2i.ZERO


## Rules for moving onto or off a ramp. A ramp is entered and left only at its
## two ends: the low end from a cell at its height, the high end from a cell one
## level up. Ramps side by side (same direction and height) form one wide ramp.
func _can_cross_ramp(from_cell: Vector2i, to_cell: Vector2i) -> bool:
	if is_ramp(from_cell) and is_ramp(to_cell):
		var is_sideways: bool = _along(to_cell - from_cell, _ramps[from_cell]) == 0
		return is_sideways and _is_same_ramp(from_cell, to_cell)
	var ramp := from_cell if is_ramp(from_cell) else to_cell
	var other := to_cell if ramp == from_cell else from_cell
	var up: Vector2i = _ramps[ramp]
	var base := get_height(ramp)
	var side: int = _along(other - ramp, up)
	# `other - up` (or `+ up`) is the ramp cell right next to `other`: the ramp
	# itself, or a neighbour on the same wide ramp when moving diagonally.
	if side > 0:
		return get_height(other) == base + 1 and _is_same_ramp(ramp, other - up)
	if side < 0:
		return get_height(other) == base and _is_same_ramp(ramp, other + up)
	return false


## Returns true if both cells are ramps going the same way from the same height.
func _is_same_ramp(a: Vector2i, b: Vector2i) -> bool:
	return (
			is_ramp(a) and is_ramp(b)
			and _ramps[a] == _ramps[b]
			and get_height(a) == get_height(b)
	)


## Returns how high a cell's surface is along one of its sides: its height, or
## for a ramp, one level more on its high side.
func _edge_height(cell: Vector2i, side: Vector2i) -> int:
	if is_ramp(cell) and _ramps[cell] == side:
		return get_height(cell) + 1
	return get_height(cell)


func _build_cell(cell: Vector2i) -> void:
	if _doors.has(cell):
		_add_lintel(cell)
		_add_passage(cell, door_scene, _face_sort_y(cell))
		return
	if _gates.has(cell):
		_add_passage(cell, gate_scene, _middle_sort_y(cell))
		return
	if _fences.has(cell):
		_add_fence(cell)
		return
	_add_faces(cell)
	if is_ramp(cell):
		_add_ramp(cell)
	elif get_height(cell) > 0:
		_add_top(cell)


## Adds the flat top of a block, with an edge on each side (except the front)
## whose neighbour is lower.
func _add_top(cell: Vector2i) -> void:
	var height := get_height(cell)
	var top := _make_piece("Top_%d_%d" % [cell.x, cell.y], cell, _top_sort_y(cell), height)
	_register_inner_top(top, cell)
	var corner := Vector2(cell * TILE) - Vector2(0.0, height * level_height)
	var area := Rect2(corner, Vector2.ONE * TILE)
	var edge := WALL_EDGE_WIDTH
	var is_house: bool = _building_of.has(cell)
	var color := COLOR_WALL_TOP.lightened(TOP_LIGHTEN_PER_LEVEL * (height - 1))
	if is_house:
		color = COLOR_HOUSE_TOP
	var edge_color: Color = COLOR_HOUSE_EDGE if is_house else COLOR_WALL_EDGE
	_add_rect(top, area, color)
	if _is_lower(cell, Vector2i.LEFT):
		_add_rect(top, Rect2(area.position, Vector2(edge, TILE)), edge_color)
	if _is_lower(cell, Vector2i.RIGHT):
		_add_rect(top, Rect2(area.end.x - edge, area.position.y, edge, TILE), edge_color)
	if _is_lower(cell, Vector2i.UP):
		_add_rect(top, Rect2(area.position, Vector2(TILE, edge)), edge_color)
	for back_corner: Vector2i in BACK_CORNERS:
		if _is_inner_corner(cell, back_corner):
			var x: float = area.position.x if back_corner.x < 0 else area.end.x - edge
			_add_rect(top, Rect2(x, area.position.y, edge, edge), edge_color)
	if _ledges.has(cell):
		_add_rect(top, _lip_rect(area, _ledges[cell]), COLOR_LEDGE_LIP)


## Returns true if the neighbour on one side is lower than this cell. The wall
## over a door (its lintel) counts as being as high as the lintel.
func _is_lower(cell: Vector2i, side: Vector2i) -> bool:
	var neighbour := cell + side
	var height: int = _lintels.get(neighbour, _edge_height(neighbour, -side))
	return height < get_height(cell)


## Returns true if both neighbours next to a back corner are as high as this
## cell but the diagonal isn't.
func _is_inner_corner(cell: Vector2i, corner: Vector2i) -> bool:
	return (
			not _is_lower(cell, Vector2i(corner.x, 0))
			and not _is_lower(cell, Vector2i(0, corner.y))
			and get_height(cell + corner) < get_height(cell)
	)


## Returns the strip along a ledge's drop side, so droppable edges stand out.
func _lip_rect(area: Rect2, drop: Vector2i) -> Rect2:
	var edge := WALL_EDGE_WIDTH
	match drop:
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
	var bottom_height := _edge_height(cell + Vector2i.DOWN, Vector2i.UP)
	var top_height := _edge_height(cell, Vector2i.DOWN)
	if top_height <= bottom_height:
		return
	var face := _make_piece("Face_%d_%d" % [cell.x, cell.y], cell, _face_sort_y(cell), top_height)
	var is_ledge_front: bool = _ledges.get(cell, Vector2i.ZERO) == Vector2i.DOWN
	var color: Color = COLOR_LEDGE_FRONT if is_ledge_front else COLOR_WALL_FRONT
	if _building_of.has(cell):
		color = COLOR_HOUSE_FRONT
	var bottom := float((cell.y + 1) * TILE)
	for level: int in range(bottom_height, top_height):
		var segment_top: float = bottom - (level + 1) * level_height
		var area := Rect2(cell.x * TILE, segment_top, TILE, level_height)
		_add_rect(face, area, color)
		if level > bottom_height:
			# A dark seam where this segment sits on the one below.
			_add_rect(face, Rect2(area.position.x, area.end.y - 1.0, TILE, 1.0), COLOR_WALL_SEAM)


## Adds a ramp's sloped surface with step lines across it. Ramps going up east
## or west also show a triangle of wall under their front edge. A ramp sorts
## like a block's top, so characters on it draw over it.
func _add_ramp(cell: Vector2i) -> void:
	var up: Vector2i = _ramps[cell]
	var ramp_name := "Ramp_%d_%d" % [cell.x, cell.y]
	var ramp := _make_piece(ramp_name, cell, _top_sort_y(cell), get_height(cell) + 1)
	var corners := PackedVector2Array()
	for corner: Vector2 in CELL_CORNERS:
		corners.append(_ramp_point(cell, corner))
	_add_polygon(ramp, corners, COLOR_RAMP)
	var across := Vector2(absi(up.y), absi(up.x))
	for step: float in RAMP_STEPS:
		var middle := Vector2(0.5, 0.5) + Vector2(up) * (step - 0.5)
		var line := Line2D.new()
		line.width = 1.0
		line.default_color = COLOR_RAMP_STEP
		line.add_point(_ramp_point(cell, middle - across * 0.5) - ramp.position)
		line.add_point(_ramp_point(cell, middle + across * 0.5) - ramp.position)
		_add_shape(ramp, line)
	if up.x == 0:
		return
	var high_corner := Vector2(1.0, 1.0) if up.x > 0 else Vector2(0.0, 1.0)
	var low_corner := Vector2(1.0 - high_corner.x, 1.0)
	var high_point := _ramp_point(cell, high_corner)
	var low_point := _ramp_point(cell, low_corner)
	var side := PackedVector2Array([high_point, Vector2(high_point.x, low_point.y), low_point])
	_add_polygon(ramp, side, COLOR_WALL_FRONT)


## Returns where a point of a ramp's surface is drawn, in this node's space.
## inside is the point within the cell, from (0, 0) top-left to (1, 1).
func _ramp_point(cell: Vector2i, inside: Vector2) -> Vector2:
	var height: float = get_height(cell) + _ramp_progress(_ramps[cell], inside)
	return (Vector2(cell) + inside) * TILE - Vector2(0.0, height * level_height)


## Returns how far up a ramp a point is, from 0 at the low end to 1 at the high
## end. inside is the point within the cell, from (0, 0) to (1, 1).
func _ramp_progress(up: Vector2i, inside: Vector2) -> float:
	return clampf((inside - Vector2(0.5, 0.5)).dot(Vector2(up)) + 0.5, 0.0, 1.0)


## Returns the ground y a block's top (or a ramp) sorts at: just inside its back
## edge.
func _top_sort_y(cell: Vector2i) -> float:
	return cell.y * TILE - TOP_SORT_INSET


## Returns the ground y a block's face sorts at: just inside its front edge.
func _face_sort_y(cell: Vector2i) -> float:
	return (cell.y + 1) * TILE - FACE_SORT_INSET


## Adds the wall above a door: its top, level with the walls beside it, and
## (in an east-west wall) its face down to the top of the opening. Both sort at
## the cell's front edge, so a character walking through draws under it.
func _add_lintel(cell: Vector2i) -> void:
	if not _lintels.has(cell):
		return
	var height: int = _lintels[cell]
	var sort_y := _face_sort_y(cell)
	var lintel := _make_piece("Lintel_%d_%d" % [cell.x, cell.y], cell, sort_y, height)
	var lintel_top := _make_piece("LintelTop_%d_%d" % [cell.x, cell.y], cell, sort_y, height)
	_register_inner_top(lintel_top, cell)
	var lift: float = height * level_height
	var bottom := float((cell.y + 1) * TILE)
	var top_area := Rect2(cell.x * TILE, cell.y * TILE - lift, TILE, TILE)
	var is_house: bool = _building_of.has(cell)
	_add_rect(lintel_top, top_area, COLOR_HOUSE_TOP if is_house else COLOR_WALL_TOP)
	if get_height(cell + Vector2i.UP) < height:
		var edge := Rect2(top_area.position, Vector2(TILE, WALL_EDGE_WIDTH))
		_add_rect(lintel_top, edge, COLOR_HOUSE_EDGE if is_house else COLOR_WALL_EDGE)
	if not _is_horizontal_passage(cell) or lift <= door_height:
		return
	var face := Rect2(cell.x * TILE, bottom - lift, TILE, lift - door_height)
	_add_rect(lintel, face, COLOR_HOUSE_FRONT if is_house else COLOR_WALL_FRONT)


## Places a door or gate scene on a cell. sort_y is the ground y it sorts at.
## Its panel is solid at rest (get_solids()) and moves characters it comes to
## rest on out to one side; a door's cell is also blocked while it's closed. Doors swing out of their
## building.
func _add_passage(cell: Vector2i, scene: PackedScene, sort_y: float) -> void:
	if scene == null:
		push_warning("GymMap: no scene set for the door or gate at %s; leaving it open." % cell)
		return
	var passage := scene.instantiate() as Door
	if passage == null:
		push_error("GymMap: the scene for %s doesn't have a Door root." % cell)
		return
	passage.name = "%s_%d_%d" % [passage.name, cell.x, cell.y]
	passage.position = Vector2(cell.x * TILE, sort_y - FEET_OFFSET)
	passage.set_meta(BUILDING_META, _building_of.get(cell, -1))
	add_child(passage)
	var area := Rect2(Vector2(cell * TILE), Vector2.ONE * TILE)
	var opening: float = door_height if _doors.has(cell) else 0.0
	var is_horizontal := _is_horizontal_passage(cell)
	passage.place(area, is_horizontal, opening, get_height(cell), _get_outward(cell, is_horizontal))
	_passages[cell] = passage
	passage.openable.opened.connect(_on_passage_rested.bind(passage))
	passage.openable.closed.connect(_on_passage_rested.bind(passage))
	if passage is Gate:
		return
	passage.openable.opened.connect(_on_passage_opened.bind(cell))
	passage.openable.closing_started.connect(_on_passage_closing_started.bind(cell))
	if not passage.openable.is_open:
		_closed[cell] = true


## Adds a fence cell: a post with rails toward neighbouring fences and gates.
func _add_fence(cell: Vector2i) -> void:
	var fence := GymFence.new()
	fence.name = "Fence_%d_%d" % [cell.x, cell.y]
	fence.tile = TILE
	for side: Vector2i in GymFence.SIDES:
		if _fences.has(cell + side) or _gates.has(cell + side):
			fence.connections.append(side)
	# It sorts at the middle of the cell, moved up by FEET_OFFSET like every
	# sorted piece, and draws from the ground there.
	fence.position = Vector2(cell.x * TILE + TILE * 0.5, _middle_sort_y(cell) - FEET_OFFSET)
	fence.ground = Vector2(0.0, FEET_OFFSET)
	fence.set_meta(BUILDING_META, -1)
	add_child(fence)


## Adds a floor node that draws the cells of one building, or (-1) every cell
## outside buildings.
func _add_floor(floor_name: String, building: int) -> void:
	var floor_node := Node2D.new()
	floor_node.name = floor_name
	floor_node.z_index = FLOOR_Z_INDEX
	floor_node.set_meta(BUILDING_META, building)
	add_child(floor_node)
	floor_node.draw.connect(_on_floor_draw.bind(floor_node, building))


## Adds a building's roof, sorting just in front of its front wall.
func _add_roof(building: int) -> void:
	var rect := _building_rects[building]
	var wall_height: int = 0
	for cell: Vector2i in _building_of:
		if _building_of[cell] == building:
			wall_height = maxi(wall_height, get_height(cell))
	var roof := GymRoof.new()
	roof.name = "Roof_%d" % building
	var sort_y: float = rect.end.y * TILE - ROOF_SORT_INSET
	roof.position = Vector2(rect.position.x * TILE, sort_y - FEET_OFFSET)
	roof.footprint = Rect2(Vector2(rect.position * TILE) - roof.position, Vector2(rect.size * TILE))
	roof.lift = wall_height * level_height
	roof.set_meta(BUILDING_META, building)
	add_child(roof)
	# One level above the walls, so the see-through circle can fade it too.
	_shape_levels[roof] = wall_height + 1
	roof.material = _material_for_level.call(wall_height + 1)
	_roofs.append(roof)


## Remembers a top piece if it belongs to a building's south (front) wall,
## not counting the corners, which cover the side walls rather than the inside.
func _register_inner_top(piece: Node2D, cell: Vector2i) -> void:
	var building: int = _building_of.get(cell, -1)
	if building < 0:
		return
	var rect := _building_rects[building]
	if cell.y != rect.end.y - 1:
		return
	if cell.x > rect.position.x and cell.x < rect.end.x - 1:
		_inner_tops[piece] = building
	elif cell.x == rect.position.x:
		_add_inner_edge(cell, Vector2i.RIGHT, building)
	else:
		_add_inner_edge(cell, Vector2i.LEFT, building)


## Adds the edge strip a building's south corner shows on its inner side while
## the south wall next to it is hidden. Hidden to start with.
func _add_inner_edge(cell: Vector2i, side: Vector2i, building: int) -> void:
	var height := get_height(cell)
	var edge_name := "InnerEdge_%d_%d" % [cell.x, cell.y]
	var piece := _make_piece(edge_name, cell, _top_sort_y(cell) + 0.5, height)
	var corner := Vector2(cell * TILE) - Vector2(0.0, height * level_height)
	var x: float = corner.x + TILE - WALL_EDGE_WIDTH if side.x > 0 else corner.x
	_add_rect(piece, Rect2(x, corner.y, WALL_EDGE_WIDTH, TILE), COLOR_HOUSE_EDGE)
	piece.modulate.a = 0.0
	_inner_edges[piece] = building


## Returns a fence cell's solids: its post, and a rail toward each connected
## neighbour, all on the line through the middle of the cell where it's drawn.
func _get_fence_solids(cell: Vector2i) -> Array[Rect2]:
	var center := Vector2(cell * TILE) + Vector2.ONE * TILE * 0.5
	var post := Vector2.ONE * GymFence.POST_WIDTH
	var solids: Array[Rect2] = [Rect2(center - post * 0.5, post)]
	for side: Vector2i in GymFence.SIDES:
		if not (_fences.has(cell + side) or _gates.has(cell + side)):
			continue
		var reach := Vector2(side) * TILE * 0.5
		var rail := Rect2(center, Vector2.ZERO).expand(center + reach)
		solids.append(rail.grow(GymFence.RAIL_WIDTH * 0.5))
	return solids


## Returns the ground y something standing in the middle of a cell sorts at.
func _middle_sort_y(cell: Vector2i) -> float:
	return cell.y * TILE + TILE * 0.5


## Returns the building a node of the map belongs to, or -1. Characters belong
## to the building they stand inside.
func _building_of_node(item: CanvasItem) -> int:
	if item is GridCharacter:
		return building_at((item as GridCharacter).cell)
	var building: int = item.get_meta(BUILDING_META, -1)
	return building


## Returns a new y-sorted child for one wall piece. sort_y is the ground y it
## sorts at, compared with characters' feet; the node sits FEET_OFFSET above it
## because characters sort by their position, which is that far above the feet.
## Its shapes are added in map space with _add_rect and _add_polygon. level is
## the height of the block it belongs to (see set_wall_materials()).
func _make_piece(
		piece_name: String,
		cell: Vector2i,
		sort_y: float,
		level: int,
) -> Node2D:
	var piece := Node2D.new()
	piece.name = piece_name
	piece.position = Vector2(cell.x * TILE, sort_y - FEET_OFFSET)
	piece.set_meta(WALL_LEVEL_META, level)
	piece.set_meta(BUILDING_META, _building_of.get(cell, -1))
	add_child(piece)
	return piece


func _add_rect(piece: Node2D, rect: Rect2, color: Color) -> void:
	var points := PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])
	_add_polygon(piece, points, color)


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
	var level: int = piece.get_meta(WALL_LEVEL_META)
	_shape_levels[shape] = level
	shape.material = _material_for_level.call(level)


## Returns how far a step goes along a direction: positive, 0 or negative.
func _along(step: Vector2i, direction: Vector2i) -> int:
	return step.x * direction.x + step.y * direction.y


func _on_floor_draw(floor_node: Node2D, building: int) -> void:
	for y: int in size.y:
		for x: int in size.x:
			if _building_of.get(Vector2i(x, y), -1) != building:
				continue
			var is_light: bool = (x + y) % 2 == 0
			var color: Color = COLOR_FLOOR_LIGHT if is_light else COLOR_FLOOR_DARK
			if building >= 0:
				color = COLOR_INDOOR_LIGHT if is_light else COLOR_INDOOR_DARK
			floor_node.draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), color)


## Returns the side a passage swings out to (see Door.outward_swing): away
## from the indoor floor next to it, or 1 if there is none.
func _get_outward(cell: Vector2i, is_horizontal: bool) -> int:
	# Door.outward_swing 1 is south for an east-west wall, west for a
	# north-south one.
	var outward_one: Vector2i = Vector2i.DOWN if is_horizontal else Vector2i.LEFT
	if _indoor.has(cell + outward_one):
		return -1
	return 1


## Moves every character the panel came to rest on out to one side of it: the
## side their feet are on, or the other side if something is in the way.
func _on_passage_rested(passage: Door) -> void:
	for child: Node in get_children():
		var character := child as GridCharacter
		if character == null:
			continue
		var push := passage.get_rest_push(character)
		if push == Vector2.ZERO:
			continue
		var start := character.position
		character.nudge(push)
		if passage.get_rest_push(character) == Vector2.ZERO:
			continue
		# Blocked on that side: try the other one.
		var side: int = -1 if push.dot(passage.get_rest_push(character, 1)) > 0.0 else 1
		character.position = start
		character.nudge(passage.get_rest_push(character, side))


func _on_passage_opened(cell: Vector2i) -> void:
	_closed.erase(cell)


func _on_passage_closing_started(cell: Vector2i) -> void:
	_closed[cell] = true
