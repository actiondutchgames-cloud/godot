class_name GymLayout
extends RefCounted
## The Gym's room as data: a grid read from a text layout, with height levels,
## ramps, ledges, fences, doors, gates and buildings, and the rules for moving
## between cells. Works in cells only and draws nothing: GymMap builds the
## room's nodes from it.
##
## Each character in the layout is one cell (the symbols are listed in
## Documentation/Gym.md → "Changing the room"). Every cell has a height in
## levels: 0 is the floor, walls are raised blocks you can stand on once a ramp
## leads up to them. Ledges are one-way: you can drop off them but not climb
## them. Building walls ring an indoor floor; each connected patch of indoor
## floor, with the walls and doors around it, is one building. Floor cells also
## say what ground they are (grass, dirt path, dark grass, water) and may hold a
## tree. The floor is one layer under everything: under a raised block or ramp
## it carries on from the floor around it (get_floor_ground()), so a path
## doesn't stop short where a block stands on it. Water sits a little below
## the grass and can't be walked into (yet), except over a bridge: a walkable
## cell whose ground is water.

## What the ground of a cell is. The numbers are the terrains of
## assets/sprites/tiles/ground_tileset.tres.
enum Ground { GRASS, PATH, DARK_GRASS, WATER }

const WALL_CHAR: String = "#"
const PLAYER_START_CHAR: String = "P"
const BUILDING_WALL_CHAR: String = "B"
const INDOOR_FLOOR_CHAR: String = ","
const DOOR_CHAR: String = "D"
const GATE_CHAR: String = "G"
const FENCE_CHAR: String = "="
const PATH_CHAR: String = ":"
const DARK_GRASS_CHAR: String = ";"
const WATER_CHAR: String = "~"
## A bridge: water underneath, walkable on top, at floor height.
const BRIDGE_CHAR: String = "H"
## Tree symbol -> the kind of tree. A tree stands on grass at floor height.
const TREE_CHARS: Dictionary[String, TreeProp.Variant] = {
	"T": TreeProp.Variant.LEAFY,
	"Y": TreeProp.Variant.PINE,
}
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
## Ground symbol -> its terrain.
const GROUND_CHARS: Dictionary[String, Ground] = {
	PATH_CHAR: Ground.PATH,
	DARK_GRASS_CHAR: Ground.DARK_GRASS,
	WATER_CHAR: Ground.WATER,
}
## The four sides of a cell.
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

## Width and height of the room, in cells.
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
## Door cell -> height of the wall above it (the lintel), in levels.
var _lintels: Dictionary[Vector2i, int] = {}
## Cell -> its ground, for cells that aren't grass.
var _ground: Dictionary[Vector2i, Ground] = {}
## Raised cell (block or ramp, outside buildings) -> the ground of the floor
## under it, carried on from the floor around it (_fill_floor_under_blocks()).
var _floor_ground: Dictionary[Vector2i, Ground] = {}
## Bridge cells, as a set.
var _bridges: Dictionary[Vector2i, bool] = {}
## Tree cell -> the kind of tree on it.
var _trees: Dictionary[Vector2i, TreeProp.Variant] = {}
## Indoor floor cells.
var _indoor: Dictionary[Vector2i, bool] = {}
## Every cell of a building (indoor floor, walls, doors) -> building index.
var _building_of: Dictionary[Vector2i, int] = {}
## Indoor floor cell -> building index. Standing here is being inside.
var _room_of: Dictionary[Vector2i, int] = {}
## Building index -> its footprint, in cells.
var _building_rects: Array[Rect2i] = []
## Building index -> its height: the tallest of its walls, in levels.
var _building_heights: Array[int] = []


## Reads the room from text. building_wall_height is how many levels high
## building walls ("B") are.
func _init(text: String, building_wall_height: int) -> void:
	_parse(text, building_wall_height)


## Returns true if the cell is inside the room.
func has_cell(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


## Returns the height of a cell in levels: 0 for floor and outside the room.
## For a ramp, returns the height of its low end.
func get_height(cell: Vector2i) -> int:
	var height: int = _heights.get(cell, 0)
	return height


## Returns true if the cell is a ramp.
func is_ramp(cell: Vector2i) -> bool:
	return _ramps.has(cell)


## Returns the direction a ramp goes up toward, or Vector2i.ZERO if the cell
## isn't a ramp.
func get_ramp_up(cell: Vector2i) -> Vector2i:
	var up: Vector2i = _ramps.get(cell, Vector2i.ZERO)
	return up


## Returns the direction you can drop off a ledge, or Vector2i.ZERO if the cell
## isn't a ledge.
func get_ledge_drop(cell: Vector2i) -> Vector2i:
	var drop: Vector2i = _ledges.get(cell, Vector2i.ZERO)
	return drop


## Returns true if the cell is a fence.
func is_fence(cell: Vector2i) -> bool:
	return _fences.has(cell)


## Returns true if the cell is a door.
func is_door(cell: Vector2i) -> bool:
	return _doors.has(cell)


## Returns true if the cell is a gate.
func is_gate(cell: Vector2i) -> bool:
	return _gates.has(cell)


## Returns the ground of a cell: grass unless the layout says otherwise. Cells
## outside the room take the ground of the nearest cell inside it, so a river
## or path running off the edge doesn't get a bank or border there.
func get_ground(cell: Vector2i) -> Ground:
	var inside := cell.clamp(Vector2i.ZERO, size - Vector2i.ONE)
	var ground: Ground = _ground.get(inside, Ground.GRASS)
	return ground


## Returns the ground of the floor at a cell, as if the floor were one layer
## under everything: get_ground(), except under raised blocks and ramps, where
## the floor carries on from the cells around them. Cells outside the room take
## the floor of the nearest cell inside it.
func get_floor_ground(cell: Vector2i) -> Ground:
	var inside := cell.clamp(Vector2i.ZERO, size - Vector2i.ONE)
	if _floor_ground.has(inside):
		return _floor_ground[inside]
	return get_ground(cell)


## Returns true if a raised block or a ramp is built over the cell (building
## walls don't count: buildings draw their own floor).
func is_raised(cell: Vector2i) -> bool:
	if is_part_of_building(cell):
		return false
	return get_height(cell) > 0 or is_ramp(cell)


## Returns true if the cell is water (a bridge's cell counts: the water runs
## under it).
func is_water(cell: Vector2i) -> bool:
	return get_ground(cell) == Ground.WATER


## Returns true if the cell is a bridge.
func is_bridge(cell: Vector2i) -> bool:
	return _bridges.has(cell)


## Returns the cells that have a tree, each with its kind of tree.
func get_trees() -> Dictionary[Vector2i, TreeProp.Variant]:
	return _trees


## Returns true if a fence on the cell connects toward side: there is a fence
## or a gate next to it there.
func connects_fence(cell: Vector2i, side: Vector2i) -> bool:
	return _fences.has(cell + side) or _gates.has(cell + side)


## Returns true if the cell has a wall above it (a door's lintel).
func has_lintel(cell: Vector2i) -> bool:
	return _lintels.has(cell)


## Returns the height of the wall above a door, in levels (0 if none).
func get_lintel(cell: Vector2i) -> int:
	var height: int = _lintels.get(cell, 0)
	return height


## Returns true if the cell is indoor floor.
func is_indoor(cell: Vector2i) -> bool:
	return _indoor.has(cell)


## Returns the index of the building whose indoor floor the cell is, or -1 if
## the cell is outdoors (doorways count as outdoors).
func building_at(cell: Vector2i) -> int:
	var building: int = _room_of.get(cell, -1)
	return building


## Returns the index of the building the cell is part of (its indoor floor,
## walls or doorways), or -1.
func get_building_of(cell: Vector2i) -> int:
	var building: int = _building_of.get(cell, -1)
	return building


## Returns true if the cell is part of a building: its indoor floor, walls or
## doorways.
func is_part_of_building(cell: Vector2i) -> bool:
	return _building_of.has(cell)


## Returns how many buildings the room has.
func get_building_count() -> int:
	return _building_rects.size()


## Returns a building's footprint, in cells.
func get_building_rect(building: int) -> Rect2i:
	return _building_rects[building]


## Returns a building's height: the tallest of its walls, in levels.
func get_building_height(building: int) -> int:
	return _building_heights[building]


## Returns how high a cell's surface is along one of its sides: its height, or
## for a ramp, one level more on its high side.
func get_edge_height(cell: Vector2i, side: Vector2i) -> int:
	if is_ramp(cell) and _ramps[cell] == side:
		return get_height(cell) + 1
	return get_height(cell)


## Returns true if a door or gate sits in a wall or fence running east-west,
## so it's walked through north-south.
func is_horizontal_passage(cell: Vector2i) -> bool:
	return _is_barrier(cell + Vector2i.LEFT) or _is_barrier(cell + Vector2i.RIGHT)


## Returns the side a passage swings out to (see Door.outward_swing): away
## from the indoor floor next to it, or 1 if there is none.
func get_outward(cell: Vector2i, is_horizontal: bool) -> int:
	# Door.outward_swing 1 is south for an east-west wall, west for a
	# north-south one.
	var outward_one: Vector2i = Vector2i.DOWN if is_horizontal else Vector2i.LEFT
	if _indoor.has(cell + outward_one):
		return -1
	return 1


## Returns true if a character standing in from_cell may move into to_cell,
## going by the ground alone (a closed door is the map's business). Allowed:
## staying on the same level, going up or down a ramp at either end, and
## dropping off a ledge in its direction. Leaving the room and walking into
## water (unless it's a bridge) are never allowed.
func can_enter(from_cell: Vector2i, to_cell: Vector2i) -> bool:
	if not has_cell(to_cell):
		return false
	if from_cell == to_cell:
		return true
	# Swimming later: let swimmers through here (and draw them lower, see
	# Documentation/World.md → "Water").
	if is_water(to_cell) and not is_bridge(to_cell):
		return false
	if is_ramp(from_cell) or is_ramp(to_cell):
		return _can_cross_ramp(from_cell, to_cell)
	var from_height := get_height(from_cell)
	var to_height := get_height(to_cell)
	if to_height == from_height:
		return true
	if to_height < from_height and _ledges.has(from_cell):
		return _along(to_cell - from_cell, _ledges[from_cell]) > 0
	return false


## Returns the ground height, in levels, at a point inside a cell. inside is
## the point within the cell, from (0, 0) top-left to (1, 1) bottom-right.
## Part way up a ramp gives a fraction.
func get_ground_height(cell: Vector2i, inside: Vector2) -> float:
	var height := float(get_height(cell))
	if not is_ramp(cell):
		return height
	return height + get_ramp_progress(_ramps[cell], inside)


## Returns how far up a ramp a point is, from 0 at the low end to 1 at the high
## end. inside is the point within the cell, from (0, 0) to (1, 1).
static func get_ramp_progress(up: Vector2i, inside: Vector2) -> float:
	return clampf((inside - Vector2(0.5, 0.5)).dot(Vector2(up)) + 0.5, 0.0, 1.0)


func _parse(text: String, building_wall_height: int) -> void:
	var has_player_start: bool = false
	var rows := _get_rows(text)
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
			elif symbol == BRIDGE_CHAR:
				_bridges[cell] = true
				_ground[cell] = Ground.WATER
			elif GROUND_CHARS.has(symbol):
				_ground[cell] = GROUND_CHARS[symbol]
			elif TREE_CHARS.has(symbol):
				_trees[cell] = TREE_CHARS[symbol]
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
	for cell: Vector2i in _trees:
		_set_tree_ground(cell)
	_find_buildings()
	for cell: Vector2i in _gates:
		_set_gate_ground(cell)
	_fill_floor_under_blocks()
	if not has_player_start:
		player_start = _find_first_floor()
		push_warning("GymLayout: no \"%s\" in the layout, starting the player at %s."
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
		push_warning("GymLayout: the ramp at %s rises from level %d to %d, but leads to level %d."
				% [cell, base, base + 1, high])


## A tree takes the ground most of the cells beside it have, so a tree in a
## patch of dark grass stands in dark grass. Ties go to grass, and a tree never
## stands in water.
func _set_tree_ground(cell: Vector2i) -> void:
	var counts: Dictionary[Ground, int] = {}
	for side: Vector2i in SIDES:
		var ground := get_ground(cell + side)
		if ground == Ground.WATER:
			continue
		counts[ground] = counts.get(ground, 0) + 1
	var best := Ground.GRASS
	for ground: Ground in counts:
		if counts[ground] > counts.get(best, 0):
			best = ground
	if best != Ground.GRASS:
		_ground[cell] = best


## A gate takes the ground of the cells it joins (not the fences beside it), so
## a path through a gate runs on through it.
func _set_gate_ground(cell: Vector2i) -> void:
	var ground_beside := func(side_cell: Vector2i) -> int:
		if not has_cell(side_cell) or _fences.has(side_cell) or _gates.has(side_cell):
			return -1
		return get_ground(side_cell)
	var ground := _most_common_ground(cell, ground_beside)
	if ground > Ground.GRASS:
		_ground[cell] = ground as Ground


## Works out the floor under every raised block and ramp (_floor_ground): each
## takes the ground most of the cells beside it have, starting from the ones
## next to open floor and working inward, so a path running into a block runs
## on under it. Raised cells with no floor anywhere around them stay grass.
func _fill_floor_under_blocks() -> void:
	var pending: Array[Vector2i] = []
	for y: int in size.y:
		for x: int in size.x:
			if is_raised(Vector2i(x, y)):
				pending.append(Vector2i(x, y))
	while not pending.is_empty():
		# Each pass only reads what earlier passes found, so the order the
		# cells come in doesn't change the result.
		var found: Dictionary[Vector2i, Ground] = {}
		for cell: Vector2i in pending:
			var ground := _most_common_ground(cell, _get_known_floor_ground)
			if ground >= 0:
				found[cell] = ground as Ground
		if found.is_empty():
			return
		_floor_ground.merge(found)
		pending = pending.filter(func(cell: Vector2i) -> bool: return not found.has(cell))


## Returns the floor ground of a cell for _fill_floor_under_blocks(), or -1 if
## it isn't known yet (a raised cell not reached yet) or doesn't count (outside
## the room, part of a building).
func _get_known_floor_ground(cell: Vector2i) -> int:
	if not has_cell(cell) or is_part_of_building(cell):
		return -1
	if is_raised(cell):
		var ground: int = _floor_ground.get(cell, -1)
		return ground
	return get_ground(cell)


## Returns the ground most of the four cells beside a cell have, from ground_at
## (func(cell: Vector2i) -> int, -1 to skip a cell), or -1 if none count.
## Water never counts. Ties go to ground other than grass, so a path carries
## on, then to the lower Ground.
static func _most_common_ground(cell: Vector2i, ground_at: Callable) -> int:
	var counts: Dictionary[int, int] = {}
	for side: Vector2i in SIDES:
		var ground: int = ground_at.call(cell + side)
		if ground < 0 or ground == Ground.WATER:
			continue
		counts[ground] = counts.get(ground, 0) + 1
	var best: int = -1
	for ground: int in counts:
		if best < 0 or counts[ground] > counts[best]:
			best = ground
		elif counts[ground] == counts[best] and _ground_wins_tie(ground, best):
			best = ground
	return best


## Returns true if ground a beats ground b in a tie: anything beats grass,
## otherwise the lower one wins.
static func _ground_wins_tie(a: int, b: int) -> bool:
	if (a == Ground.GRASS) != (b == Ground.GRASS):
		return b == Ground.GRASS
	return a < b


## A door's lintel is as high as the walls on either side of it.
func _set_lintel(cell: Vector2i) -> void:
	var across: Vector2i = Vector2i.RIGHT if is_horizontal_passage(cell) else Vector2i.DOWN
	var height: int = maxi(get_height(cell - across), get_height(cell + across))
	if height > 0:
		_lintels[cell] = height


## Groups indoor floor cells into buildings: each connected patch of indoor
## floor is one building, together with the walls and doors around it.
func _find_buildings() -> void:
	for start: Vector2i in _indoor:
		if _room_of.has(start):
			continue
		var building: int = _building_rects.size()
		var rect := Rect2i(start, Vector2i.ONE)
		var height: int = 0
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
						height = maxi(height, get_height(next))
		rect.size += Vector2i.ONE
		_building_rects.append(rect)
		_building_heights.append(height)


## Returns true for cells you can't walk across on the floor: raised blocks,
## fences, doors and gates.
func _is_barrier(cell: Vector2i) -> bool:
	return (
			get_height(cell) > 0 or _fences.has(cell)
			or _doors.has(cell) or _gates.has(cell)
	)


## Returns the first flat dry floor cell, row by row, or (0, 0) if there is
## none.
func _find_first_floor() -> Vector2i:
	for y: int in size.y:
		for x: int in size.x:
			var cell := Vector2i(x, y)
			if get_height(cell) == 0 and not is_ramp(cell) and not is_water(cell):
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


## Returns how far a step goes along a direction: positive, 0 or negative.
static func _along(step: Vector2i, direction: Vector2i) -> int:
	return step.x * direction.x + step.y * direction.y


## Returns the layout's rows without blank lines before or after the room.
## Spaces inside a row are kept, since every character is a cell.
static func _get_rows(text: String) -> Array[String]:
	var rows: Array[String] = []
	for line: String in text.split("\n"):
		rows.append(line.trim_suffix("\r"))
	while not rows.is_empty() and rows[0].strip_edges().is_empty():
		rows.pop_front()
	while not rows.is_empty() and rows[-1].strip_edges().is_empty():
		rows.pop_back()
	return rows
