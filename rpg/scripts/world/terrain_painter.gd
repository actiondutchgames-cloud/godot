class_name TerrainPainter
extends RefCounted
## Picks ground tiles from a TileSet's terrains: give it what terrain each cell
## is, and it chooses, for every cell, the tile whose edges match its
## neighbours (a dirt path tile with grass along the sides that border grass)
## and a variant (plain grass, a flower, grass strands) for full tiles.
##
## It does what Godot's terrain painting does in the editor, from the same
## TileSet (assets/sprites/tiles/ground_tileset.tres), but in code, quickly,
## and the same way every time: a cell's variant comes from its position, not
## a random roll. Levels built from data (like the Gym's text layout) use it;
## levels painted by hand in the editor don't need it.
##
## The tile set is read once, every atlas source of it (tile_ground.png and the
## animated tile_water.png and tile_grass_sway.png): every tile's terrain and its eight
## terrain peering bits give a "mask" of the neighbours that must be the same
## terrain (TileSet terrain mode "Match Corners and Sides", the 47-tile
## layout). A corner only counts when both sides next to it are the same
## terrain, since otherwise it can't show (Documentation/WorldArt.md → "Ground tiles").
##
## A picked tile is a Vector3i: x and y are its atlas coordinates, z the id of
## the atlas source it's in.

## The eight neighbours, as (offset, TileSet.CellNeighbor), in mask bit order:
## bit 0 is north, then clockwise.
const NEIGHBOURS: Array[Array] = [
	[Vector2i(0, -1), TileSet.CELL_NEIGHBOR_TOP_SIDE],
	[Vector2i(1, -1), TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER],
	[Vector2i(1, 0), TileSet.CELL_NEIGHBOR_RIGHT_SIDE],
	[Vector2i(1, 1), TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER],
	[Vector2i(0, 1), TileSet.CELL_NEIGHBOR_BOTTOM_SIDE],
	[Vector2i(-1, 1), TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER],
	[Vector2i(-1, 0), TileSet.CELL_NEIGHBOR_LEFT_SIDE],
	[Vector2i(-1, -1), TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER],
]
## Every neighbour the same terrain: a full tile.
const FULL_MASK: int = 255
## Corner bit -> the two side bits next to it.
const CORNER_SIDES: Dictionary[int, Array] = {
	2: [1, 4],
	8: [4, 16],
	32: [16, 64],
	128: [64, 1],
}

## Terrain -> other terrains it treats as its own at its edges: it draws no
## border toward them and leaves the border to their tiles. For example dark
## grass joining dirt paths, so only the path's grass edge shows between them
## instead of two.
var joins: Dictionary[int, Array] = {}
## Cells something is built over (raised blocks): func(cell: Vector2i) -> bool.
## Ground next to them draws no edge toward them, as if they were its own
## terrain, so the floor runs on under them as one layer and shows through
## where what's built over it has rounded corners. Terrains in
## edged_under_cover still draw their edge toward them (water keeps its bank).
var covered: Callable = func(_cell: Vector2i) -> bool: return false
var edged_under_cover: Array[int] = []

## Atlas source id -> the source.
var _sources: Dictionary[int, TileSetAtlasSource] = {}
## Vector2i(terrain, mask) -> every tile that fits (Vector3i: atlas
## coordinates and source id).
var _tiles: Dictionary[Vector2i, Array] = {}
## Vector2i(terrain, mask) -> each tile's probability, same order as _tiles.
var _weights: Dictionary[Vector2i, PackedFloat32Array] = {}


## Reads the terrains of every atlas source of tile_set.
func _init(tile_set: TileSet) -> void:
	for source_index: int in tile_set.get_source_count():
		var source_id := tile_set.get_source_id(source_index)
		var source := tile_set.get_source(source_id) as TileSetAtlasSource
		if source != null:
			_sources[source_id] = source
			_read_source(source_id, source)
	if _sources.is_empty():
		push_error("TerrainPainter: the tile set has no atlas source.")


## Returns the mask of a cell: a bit for each neighbour with the same terrain,
## one it joins, or a covered one (corners only when both sides next to them
## count too). terrain_at is func(cell: Vector2i) -> int.
func get_mask(cell: Vector2i, terrain_at: Callable) -> int:
	var terrain: int = terrain_at.call(cell)
	var joined: Array = joins.get(terrain, [])
	var runs_under: bool = not edged_under_cover.has(terrain)
	var mask: int = 0
	for bit: int in NEIGHBOURS.size():
		var neighbour: Vector2i = cell + NEIGHBOURS[bit][0]
		var other: int = terrain_at.call(neighbour)
		if other == terrain or joined.has(other) or (runs_under and covered.call(neighbour)):
			mask |= 1 << bit
	return reduce_mask(mask)


## Clears every corner bit whose two neighbouring sides aren't both set.
static func reduce_mask(mask: int) -> int:
	for corner: int in CORNER_SIDES:
		var sides: Array = CORNER_SIDES[corner]
		if mask & sides[0] == 0 or mask & sides[1] == 0:
			mask &= ~corner
	return mask


## Returns the tile (atlas coordinates and source id) for a cell of terrain
## whose neighbours give mask. Where several tiles fit (full grass and its
## flowers), the cell's position picks one, weighted by each tile's
## probability, so the same cell always gets the same tile. With no exact fit,
## uses a full tile.
func pick_tile(terrain: int, mask: int, cell: Vector2i) -> Vector3i:
	var key := Vector2i(terrain, mask)
	if not _tiles.has(key):
		key = Vector2i(terrain, FULL_MASK)
		if not _tiles.has(key):
			push_warning("TerrainPainter: the tile set has no full tile for terrain %d." % terrain)
			return Vector3i(-1, -1, -1)
	var weights: PackedFloat32Array = _weights[key]
	var total: float = 0.0
	for weight: float in weights:
		total += weight
	var roll: float = _cell_noise(cell) * total
	for index: int in weights.size():
		roll -= weights[index]
		if roll < 0.0:
			return _tiles[key][index]
	return _tiles[key][-1]


## Fills layer's cells with tiles: terrain_at is func(cell: Vector2i) -> int,
## the terrain of a cell (any cell, also just outside cells, so edges
## match up), or -1 to leave a cell empty.
func paint(layer: TileMapLayer, cells: Rect2i, terrain_at: Callable) -> void:
	for y: int in range(cells.position.y, cells.end.y):
		for x: int in range(cells.position.x, cells.end.x):
			var cell := Vector2i(x, y)
			var terrain: int = terrain_at.call(cell)
			if terrain < 0:
				continue
			var tile := pick_tile(terrain, get_mask(cell, terrain_at), cell)
			layer.set_cell(cell, tile.z, Vector2i(tile.x, tile.y))


## Returns the atlas texture a tile (from pick_tile) is in, for drawing it
## somewhere other than a TileMapLayer (like the grass on top of a raised
## block).
func get_texture(tile: Vector3i) -> Texture2D:
	var source: TileSetAtlasSource = _sources.get(tile.z, null)
	return source.texture if source != null else null


## Returns the area of its atlas texture a tile (from pick_tile) covers, in
## pixels. For an animated tile, its first frame.
func get_region(tile: Vector3i) -> Rect2i:
	var source: TileSetAtlasSource = _sources.get(tile.z, null)
	if source == null:
		return Rect2i()
	return source.get_tile_texture_region(Vector2i(tile.x, tile.y))


## Adds the terrain tiles of one atlas source to _tiles and _weights.
func _read_source(source_id: int, source: TileSetAtlasSource) -> void:
	for index: int in source.get_tiles_count():
		var coords := source.get_tile_id(index)
		var data := source.get_tile_data(coords, 0)
		if data.terrain_set < 0 or data.terrain < 0:
			continue
		var key := Vector2i(data.terrain, _get_tile_mask(data))
		if not _tiles.has(key):
			_tiles[key] = []
			_weights[key] = PackedFloat32Array()
		_tiles[key].append(Vector3i(coords.x, coords.y, source_id))
		_weights[key].append(data.probability)


## Returns a tile's mask from its peering bits: a bit for each neighbour that
## is the tile's own terrain.
static func _get_tile_mask(data: TileData) -> int:
	var mask: int = 0
	for bit: int in NEIGHBOURS.size():
		if data.get_terrain_peering_bit(NEIGHBOURS[bit][1]) == data.terrain:
			mask |= 1 << bit
	return reduce_mask(mask)


## Returns a number from 0 to 1 that looks random but is always the same for
## the same cell.
static func _cell_noise(cell: Vector2i) -> float:
	var h: int = cell.x * 374761393 + cell.y * 668265263
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65536.0
