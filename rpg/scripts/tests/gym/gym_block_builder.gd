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
## With art set (set_art()), outdoor block tops are grass tiles, front faces
## are earth cliffs (tile_cliff.png, a grassy lip on the top segment) and ramps are
## stone stairs (tile_stairs.png). Building walls are half-timbered plaster on a
## stone footing, with timber wall tops (prop_house.png).
##
## It also remembers every shape it made, with the height of its block, so
## set_materials() can give them a material per height (the see-through
## circle), and the tops over each building's front wall, which
## set_inner_walls_alpha() hides while the player is inside.

## Placeholder colours, used where there's no art.
const COLOR_WALL_TOP := Color("#7d8a66")
const COLOR_WALL_EDGE := Color("#5f6b4c")
const COLOR_WALL_FRONT := Color("#4a543b")
const COLOR_WALL_SEAM := Color("#353c2b")
const COLOR_LEDGE_LIP := Color("#d8c27a")
const COLOR_LEDGE_FRONT := Color("#6b5d3a")
const COLOR_RAMP := Color("#a39470")
const COLOR_RAMP_STEP := Color("#8a7c5a")
const COLOR_HOUSE_TOP := Color("#6b4630")
const COLOR_HOUSE_FRONT := Color("#e6d9bc")
## The edges of a house's wall tops, with or without art: dark timber.
const COLOR_HOUSE_EDGE := Color("#382114")
## Size of one segment of tile_cliff.png. Columns (frames): the top segment and a
## face only one level high (lip and foot), each with a grass lip (a ledge's
## front: an edge you can jump down from) or a plain earth lip (any other
## cliff), a middle segment and the bottom segment (its foot is shaded, with
## grass growing up against it). Rows: which ends of the segment are open
## (CLIFF_END_BITS), drawn with the navy outline down the end and, on a top
## segment, the side rim's earth carried round the corner.
const CLIFF_SEGMENT := Vector2(32, 16)
const CLIFF_FRAME_MIDDLE: int = 1
const CLIFF_FRAME_BOTTOM: int = 3
## [top segment, one-level face] frames for each kind of lip.
const CLIFF_FRAMES_GRASS_LIP: Array[int] = [0, 2]
const CLIFF_FRAMES_EARTH_LIP: Array[int] = [4, 5]
## Bits of the segment row: the face's left and right ends are open.
const CLIFF_END_BITS: Dictionary[Vector2i, int] = {
	Vector2i.LEFT: 1,
	Vector2i.RIGHT: 2,
}
## Under the segments, tile_cliff.png has 32x32 overlays for a raised grass top,
## each drawn over the whole top. First the rims (outline, earth edge, grass
## lip) along the sides that drop away, all of them in one frame so their
## corners join in a curve: the frame is the sum of the bits of those sides.
## The front rim marks a cliff face you can't jump down (a ledge's front has
## the grass lip on its face instead).
## Then the notches of the inner back corners, then a ledge's grass lip on its
## drop side (back, left, right), which takes the place of the rim there.
const CLIFF_RIM_Y: float = 64.0
const CLIFF_RIMS: Dictionary[Vector2i, int] = {
	Vector2i.UP: 1,
	Vector2i.LEFT: 2,
	Vector2i.RIGHT: 4,
	Vector2i.DOWN: 8,
}
const CLIFF_CORNER_RIMS: Dictionary[Vector2i, int] = {
	Vector2i(-1, -1): 16,
	Vector2i(1, -1): 17,
}
const CLIFF_GRASS_LIPS: Dictionary[Vector2i, int] = {
	Vector2i.UP: 18,
	Vector2i.LEFT: 19,
	Vector2i.RIGHT: 20,
}
## Last, the wide curve at an inner front corner, centred on the corner: where
## a top's front edge meets the side rim of the top in front of it on that
## side (owner's feedback, 2026-12-11: round these more).
const CLIFF_FRONT_FILLETS: Dictionary[Vector2i, int] = {
	Vector2i.LEFT: 21,
	Vector2i.RIGHT: 22,
}
## Radius of that curve, in pixels: FILLET_RADIUS in build_tiles.py. The face
## under it follows the same curve.
const CLIFF_FILLET_RADIUS: float = 12.0
## Grass rows at the bottom of a face segment: CLIFF_FOOT_ROWS in build_tiles.py.
const CLIFF_FOOT_ROWS: float = 3.0
## Rows at the bottom of a cliff standing on the floor that are shaded like
## the ground in shadow (ShadowLayer.get_contact_material()): the grassy foot
## and the tufts poking up from it (build_tiles.py, cliff_segment()). The foot
## is part of the face, drawn over the floor's shadows, so without this it
## would stay lit while the ground beside it is in shadow. The sun always
## arcs over the back, so a face's foot is always on its shadow side.
const CLIFF_FOOT_SHADE_ROWS: float = 5.0
## prop_house.png (tools/sprite_gen/build_tiles.py → build_house()): wall face
## segments the size of CLIFF_SEGMENT, columns the frames below and rows the
## open ends (CLIFF_END_BITS, as in tile_cliff.png); then the wall top and the two
## indoor floor tiles.
const HOUSE_FRAME_TOP: int = 0
const HOUSE_FRAME_WINDOW: int = 1
const HOUSE_FRAME_MIDDLE: int = 2
const HOUSE_FRAME_BOTTOM: int = 3
const HOUSE_FRAME_SINGLE: int = 4
const HOUSE_WALL_TOP_REGION := Rect2(0, 64, 32, 32)
const HOUSE_FLOOR_REGIONS: Array[Rect2] = [Rect2(32, 64, 32, 32), Rect2(64, 64, 32, 32)]
## Size of one frame of tile_stairs.png, and the frame for each direction a ramp
## goes up toward.
const STAIRS_FRAME := Vector2(32, 48)
const STAIRS_FRAMES: Dictionary[Vector2i, int] = {
	Vector2i.UP: 0,
	Vector2i.DOWN: 1,
	Vector2i.RIGHT: 2,
	Vector2i.LEFT: 3,
}
## Where each corner of a ramp (CELL_CORNERS order) is in its stairs frame, in
## pixels, for each direction. The art is drawn for a 16 px level_height; other
## heights stretch it.
const STAIRS_UVS: Dictionary[Vector2i, Array] = {
	Vector2i.UP: [Vector2(0, 0), Vector2(32, 0), Vector2(32, 48), Vector2(0, 48)],
	Vector2i.DOWN: [Vector2(0, 0), Vector2(32, 0), Vector2(32, 16), Vector2(0, 16)],
	Vector2i.RIGHT: [Vector2(0, 16), Vector2(32, 0), Vector2(32, 32), Vector2(0, 48)],
	Vector2i.LEFT: [Vector2(0, 0), Vector2(32, 16), Vector2(32, 48), Vector2(0, 32)],
}
## The wall under an east or west ramp, in its stairs frame: high corner, the
## point under it, low corner (the same order _add_ramp() uses).
const STAIRS_SIDE_UVS: Dictionary[Vector2i, Array] = {
	Vector2i.RIGHT: [Vector2(32, 32), Vector2(32, 48), Vector2(0, 48)],
	Vector2i.LEFT: [Vector2(0, 32), Vector2(0, 48), Vector2(32, 48)],
}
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
## The art (set_art()). Each is null until set, and blocks fall back to the
## placeholder colours.
var _ground: TerrainPainter
var _cliff_texture: Texture2D
var _stairs_texture: Texture2D
var _house_texture: Texture2D
## Every shape of every wall, top, ramp and roof -> the height of the block it
## belongs to, for set_materials().
var _shape_levels: Dictionary[CanvasItem, int] = {}
## Returns the material for a block height: func(level: int) -> Material.
## Null (the default) draws walls plainly.
var _material_for_level: Callable = func(_level: int) -> Material: return null
## Where outdoor blocks add the shadows they cast (set_shadow_layer()). Null:
## no shadows.
var _shadows: ShadowLayer
## Building -> its south wall tops (and the top over its door), which cover its
## inside from this view. Hidden while the player is inside.
var _inner_tops: Dictionary[int, Array] = {}
## Building -> the edge strips on the inner side of its south corners. Shown
## only while the south wall tops are hidden, so the side walls keep an edge
## down to the bottom.
var _inner_edges: Dictionary[int, Array] = {}
## Rim frame -> the pixels of its overlay outside the outline (round a rounded
## back corner, and where the side outline wobbles out), where the floor below
## should show. Worked out once per frame from tile_cliff.png.
var _rim_outsides: Dictionary[int, Array] = {}
## Vector4i(atlas x, atlas y, source id, rim frame) -> that grass tile with its
## rim frame's outside pixels cut away, for a block top.
var _cut_tops: Dictionary[Vector4i, ImageTexture] = {}
## Atlas images read back from their textures, for cutting tops: tile_cliff.png
## under -1, the ground atlases under their source id.
var _images: Dictionary[int, Image] = {}


## map is the node the pieces are added to; layout the room they're built
## from. level_height: pixels one level rises on screen. door_height: how tall
## a door's opening is, in pixels.
func _init(map: Node2D, layout: GymLayout, level_height: float, door_height: float) -> void:
	_map = map
	_layout = layout
	_level_height = level_height
	_door_height = door_height


## Sets the art blocks are drawn with: ground gives the grass tiles for block
## tops, cliff_texture the front faces, stairs_texture the ramps and
## house_texture the building walls. Any of them may be null. Call before
## adding blocks.
func set_art(
		ground: TerrainPainter,
		cliff_texture: Texture2D,
		stairs_texture: Texture2D,
		house_texture: Texture2D,
) -> void:
	_ground = ground
	_cliff_texture = cliff_texture
	_stairs_texture = stairs_texture
	_house_texture = house_texture


## Sets the layer outdoor blocks add their cast shadows to. Call before adding
## blocks.
func set_shadow_layer(shadows: ShadowLayer) -> void:
	_shadows = shadows


## Adds a cell's front face, and its top or ramp if it has one. Not for door,
## gate or fence cells.
func add_block(cell: Vector2i) -> void:
	_add_faces(cell)
	_add_cast_shadow(cell)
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
	_add_wall_top(lintel_top, top_area, is_house)
	if _layout.get_height(cell + Vector2i.UP) < height:
		var edge := Rect2(top_area.position, Vector2(TILE, WALL_EDGE_WIDTH))
		_add_rect(lintel_top, edge, _edge_color(is_house))
	if not _layout.is_horizontal_passage(cell) or lift <= _door_height:
		return
	var face := Rect2(cell.x * TILE, bottom - lift, TILE, lift - _door_height)
	if is_house and _house_texture != null:
		# The top of a wall segment: its beam, cut off above the opening.
		var region := Rect2(HOUSE_FRAME_TOP * CLIFF_SEGMENT.x, 0.0, TILE, face.size.y)
		_add_rect(lintel, face, Color.WHITE, _house_texture, region)
	else:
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
	var is_house: bool = _layout.is_part_of_building(cell)
	var is_grass: bool = _ground != null and not is_house
	var drop := _layout.get_ledge_drop(cell)
	if is_grass:
		var full := TerrainPainter.FULL_MASK
		var tile := _ground.pick_tile(GymLayout.Ground.GRASS, full, cell)
		# The grass stops at the rim's outline, so round a rounded corner the
		# floor below shows (a path running on behind the block).
		var cut: Texture2D = null
		if _cliff_texture != null:
			cut = _get_cut_top(tile, _get_rim_frame(cell, drop))
		if cut != null:
			_add_rect(top, area, Color.WHITE, cut, Rect2(Vector2.ZERO, cut.get_size()))
		else:
			_add_rect(top, area, Color.WHITE, _ground.get_texture(tile), Rect2(_ground.get_region(tile)))
	elif is_house:
		_add_wall_top(top, area, true)
	else:
		_add_rect(top, area, COLOR_WALL_TOP.lightened(TOP_LIGHTEN_PER_LEVEL * (height - 1)))
	if is_grass and _cliff_texture != null:
		_add_cliff_rims(top, cell, area, drop)
		if drop != Vector2i.DOWN:
			_add_front_fillets(cell, area)
		return
	_add_edge_strips(top, cell, area, _edge_color(is_house))
	if drop != Vector2i.ZERO:
		_add_rect(top, _get_side_strip(area, drop), COLOR_LEDGE_LIP)


## Adds the plain edge strips to a top without cliff art: one on each side
## (not the front) whose neighbour is lower, and a square in each inner back
## corner.
func _add_edge_strips(top: Node2D, cell: Vector2i, area: Rect2, color: Color) -> void:
	var edge := WALL_EDGE_WIDTH
	for side: Vector2i in CLIFF_RIMS:
		if _is_lower(cell, side):
			_add_rect(top, _get_side_strip(area, side), color)
	for back_corner: Vector2i in BACK_CORNERS:
		if _is_inner_corner(cell, back_corner):
			var x: float = area.position.x if back_corner.x < 0 else area.end.x - edge
			_add_rect(top, Rect2(x, area.position.y, edge, edge), color)


## Adds the cliff rims to a grass top: along every side (not the front) whose
## neighbour is lower, as one overlay so the corners join, and in each inner
## back corner, so the edge reads as a drop and not as flat grass. A ledge's
## drop side (drop, or Vector2i.ZERO) gets a grass lip instead: the edge you
## can jump down from (a south drop shows it on the face).
func _add_cliff_rims(top: Node2D, cell: Vector2i, area: Rect2, drop: Vector2i) -> void:
	var rim_frame := _get_rim_frame(cell, drop)
	if rim_frame > 0:
		_add_rect(top, area, Color.WHITE, _cliff_texture, _get_rim_region(rim_frame))
	if CLIFF_GRASS_LIPS.has(drop):
		_add_rect(top, area, Color.WHITE, _cliff_texture, _get_rim_region(CLIFF_GRASS_LIPS[drop]))
	for back_corner: Vector2i in CLIFF_CORNER_RIMS:
		if _is_inner_corner(cell, back_corner):
			var region := _get_rim_region(CLIFF_CORNER_RIMS[back_corner])
			_add_rect(top, area, Color.WHITE, _cliff_texture, region)


## Returns the rim overlay frame of a grass top: the sum of the bits
## (CLIFF_RIMS) of the sides whose neighbour is lower, except a ledge's drop
## side (drop, or Vector2i.ZERO), which gets a grass lip instead.
func _get_rim_frame(cell: Vector2i, drop: Vector2i) -> int:
	var rim_frame: int = 0
	for side: Vector2i in CLIFF_RIMS:
		if _is_lower(cell, side) and side != drop:
			rim_frame += CLIFF_RIMS[side]
	return rim_frame


## Returns a grass tile (from TerrainPainter.pick_tile()) for a top with its
## rim frame's outside pixels cut away (_get_rim_outside()), or null if
## nothing needs cutting (draw the tile straight from its atlas). Made once
## per tile and frame.
func _get_cut_top(tile: Vector3i, rim_frame: int) -> Texture2D:
	if rim_frame == 0:
		return null
	var outside := _get_rim_outside(rim_frame)
	if outside.is_empty():
		return null
	var key := Vector4i(tile.x, tile.y, tile.z, rim_frame)
	if _cut_tops.has(key):
		return _cut_tops[key]
	var atlas := _get_image(tile.z, _ground.get_texture(tile))
	var image := atlas.get_region(_ground.get_region(tile))
	for pixel: Vector2i in outside:
		image.set_pixelv(pixel, Color.TRANSPARENT)
	var texture := ImageTexture.create_from_image(image)
	_cut_tops[key] = texture
	return texture


## Returns the pixels of a rim overlay that lie outside its outline: the clear
## pixels reached from the tile's edge on the sides that have a rim, without
## crossing the outline (round a back corner's curve, and where the side
## outline wobbles in from the edge). The grass inside the rim is clear in the
## overlay too, but the outline walls it off.
func _get_rim_outside(rim_frame: int) -> Array:
	if _rim_outsides.has(rim_frame):
		return _rim_outsides[rim_frame]
	var rim := _get_image(-1, _cliff_texture).get_region(Rect2i(_get_rim_region(rim_frame)))
	var queue: Array[Vector2i] = []
	for along: int in TILE:
		if rim_frame & CLIFF_RIMS[Vector2i.UP]:
			queue.append(Vector2i(along, 0))
		if rim_frame & CLIFF_RIMS[Vector2i.LEFT]:
			queue.append(Vector2i(0, along))
		if rim_frame & CLIFF_RIMS[Vector2i.RIGHT]:
			queue.append(Vector2i(TILE - 1, along))
		if rim_frame & CLIFF_RIMS[Vector2i.DOWN]:
			queue.append(Vector2i(along, TILE - 1))
	var outside: Dictionary[Vector2i, bool] = {}
	var bounds := Rect2i(0, 0, TILE, TILE)
	while not queue.is_empty():
		var pixel: Vector2i = queue.pop_back()
		if outside.has(pixel) or not bounds.has_point(pixel) or rim.get_pixelv(pixel).a > 0.0:
			continue
		outside[pixel] = true
		for side: Vector2i in GymLayout.SIDES:
			queue.append(pixel + side)
	_rim_outsides[rim_frame] = outside.keys()
	return _rim_outsides[rim_frame]


## Returns a texture's image, read back once and kept under key, decompressed
## and in RGBA8 so its pixels can be read and cut.
func _get_image(key: int, texture: Texture2D) -> Image:
	if not _images.has(key):
		var image := texture.get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		_images[key] = image
	return _images[key]


## Adds the wide curve at each inner front corner of a top: its front drops
## (a cliff face below it), the cell beside it on that side is no lower, and
## the cell in front of that one is a top of the same height, whose side rim
## runs on down from the corner. The curve is its own piece centred on the
## corner, sorting just after that top, so it draws over both tops and the
## face.
func _add_front_fillets(cell: Vector2i, area: Rect2) -> void:
	if not _is_lower(cell, Vector2i.DOWN):
		return
	var height := _layout.get_height(cell)
	for side: Vector2i in CLIFF_FRONT_FILLETS:
		var beside_front := cell + side + Vector2i.DOWN
		var is_inner: bool = (
				not _is_lower(cell, side)
				and _layout.get_height(beside_front) == height
				and not _layout.is_ramp(beside_front)
				and not _layout.is_part_of_building(beside_front)
		)
		if not is_inner:
			continue
		var fillet_name := "Fillet_%d_%d_%d" % [cell.x, cell.y, side.x]
		var sort_y := GymMap.get_top_sort_y(beside_front) + 0.5
		var fillet := _make_piece(fillet_name, cell, sort_y, height)
		var corner_x: float = area.position.x if side.x < 0 else area.end.x
		_add_curved_face(fillet, cell, side, corner_x)
		var rect := Rect2(Vector2(corner_x, area.end.y) - Vector2.ONE * TILE * 0.5, Vector2.ONE * TILE)
		_add_rect(fillet, rect, Color.WHITE, _cliff_texture, _get_rim_region(CLIFF_FRONT_FILLETS[side]))


## Bends the end of a cell's face round an inner front corner, so the wall
## curves with the rim above it: each pixel column within the curve's radius
## of the corner is drawn again, moved down to where the curved edge is. The
## curve's grass covers the face above it. corner_x: the corner, in map space.
func _add_curved_face(piece: Node2D, cell: Vector2i, side: Vector2i, corner_x: float) -> void:
	var bottom_height := _layout.get_edge_height(cell + Vector2i.DOWN, Vector2i.UP)
	var top_height := _layout.get_edge_height(cell, Vector2i.DOWN)
	var radius := CLIFF_FILLET_RADIUS
	var bottom := float((cell.y + 1) * TILE)
	for column: int in int(radius):
		# How far the curved edge is below the straight one in this column.
		var from_centre: float = radius - (column + 0.5)
		var drop: float = ceilf(radius - sqrt(radius * radius - from_centre * from_centre) - 0.5)
		var x: float = corner_x + column if side.x < 0 else corner_x - column - 1.0
		var texture_x: float = column if side.x < 0 else TILE - column - 1.0
		for level: int in range(bottom_height, top_height):
			var segment_top: float = bottom - (level + 1) * _level_height + drop
			var region := _get_face_region(cell, level, bottom_height, top_height)
			region = Rect2(region.position + Vector2(texture_x, 0.0), Vector2(1.0, region.size.y))
			if level == bottom_height and drop > 0.0:
				# Keep the foot on the ground: drop the lip, squeeze out middle rows.
				var body: float = maxf(_level_height - CLIFF_FOOT_ROWS - drop, 0.0)
				var foot_region := Rect2(region.position + Vector2(0.0, _level_height - CLIFF_FOOT_ROWS), Vector2(1.0, CLIFF_FOOT_ROWS))
				_add_rect(piece, Rect2(x, segment_top, 1.0, body), Color.WHITE, _cliff_texture, Rect2(region.position, Vector2(1.0, body)))
				_add_rect(piece, Rect2(x, bottom - CLIFF_FOOT_ROWS, 1.0, CLIFF_FOOT_ROWS), Color.WHITE, _cliff_texture, foot_region)
			else:
				_add_rect(piece, Rect2(x, segment_top, 1.0, _level_height), Color.WHITE, _cliff_texture, region)
			if level == 0:
				_add_foot_shade(piece, x, 1.0, bottom)


## Returns the area of tile_cliff.png that holds one rim overlay.
static func _get_rim_region(frame: int) -> Rect2:
	return Rect2(frame * TILE, CLIFF_RIM_Y, TILE, TILE)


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
## to this cell's front edge: one wall segment per level. Placeholder walls get
## a seam between them, so stacked levels read as walls on top of walls; cliff
## art runs on from one segment into the next (WorldArt.md → "Cliff faces").
func _add_faces(cell: Vector2i) -> void:
	var bottom_height := _layout.get_edge_height(cell + Vector2i.DOWN, Vector2i.UP)
	var top_height := _layout.get_edge_height(cell, Vector2i.DOWN)
	if top_height <= bottom_height:
		return
	var face_name := "Face_%d_%d" % [cell.x, cell.y]
	var face := _make_piece(face_name, cell, GymMap.get_face_sort_y(cell), top_height)
	var is_ledge_front: bool = _layout.get_ledge_drop(cell) == Vector2i.DOWN
	var is_house: bool = _layout.is_part_of_building(cell)
	var is_cliff: bool = _cliff_texture != null and not is_house
	var is_timbered: bool = _house_texture != null and is_house
	var color: Color = COLOR_LEDGE_FRONT if is_ledge_front else COLOR_WALL_FRONT
	if is_house:
		color = COLOR_HOUSE_FRONT
	var bottom := float((cell.y + 1) * TILE)
	for level: int in range(bottom_height, top_height):
		var segment_top: float = bottom - (level + 1) * _level_height
		var area := Rect2(cell.x * TILE, segment_top, TILE, _level_height)
		if is_cliff:
			var region := _get_face_region(cell, level, bottom_height, top_height)
			_add_rect(face, area, Color.WHITE, _cliff_texture, region)
			if level == 0:
				_add_foot_shade(face, area.position.x, TILE, bottom)
			# No seam: the art's grooves run on from one segment into the next.
			continue
		elif is_timbered:
			var region := _get_house_face_region(cell, level, bottom_height, top_height)
			_add_rect(face, area, Color.WHITE, _house_texture, region)
			continue
		else:
			_add_rect(face, area, color)
		if level > bottom_height:
			# A dark seam where this segment sits on the one below (placeholder walls).
			var seam := Rect2(area.position.x, area.end.y - 1.0, TILE, 1.0)
			_add_rect(face, seam, COLOR_WALL_SEAM)


## Shades the foot of a cliff standing on the floor like the ground in shadow,
## over width px from x (map space). bottom: the ground y. Does nothing without
## a shadow layer.
func _add_foot_shade(piece: Node2D, x: float, width: float, bottom: float) -> void:
	if _shadows == null:
		return
	var shade := Polygon2D.new()
	var area := Rect2(x, bottom - CLIFF_FOOT_SHADE_ROWS, width, CLIFF_FOOT_SHADE_ROWS)
	var points := PackedVector2Array()
	for point: Vector2 in ShapeUtils.rect_points(area):
		points.append(point - piece.position)
	shade.polygon = points
	# Not a registered shape: it keeps its own material (the see-through
	# circle's would replace it).
	shade.material = _shadows.get_contact_material()
	piece.add_child(shade)


## Returns the part of tile_cliff.png for the segment of a cell's face at a level.
## The top segment has a lip: grass only on a ledge's front, which you can
## jump down, earth on any other cliff. The bottom one stands in the grass.
## Open ends (_is_open_face_end) pick the row.
func _get_face_region(cell: Vector2i, level: int, bottom_height: int, top_height: int) -> Rect2:
	var is_bottom: bool = level == bottom_height
	var frame: int = CLIFF_FRAME_BOTTOM if is_bottom else CLIFF_FRAME_MIDDLE
	if level == top_height - 1:
		var is_ledge_front: bool = _layout.get_ledge_drop(cell) == Vector2i.DOWN
		var lip_frames := CLIFF_FRAMES_GRASS_LIP if is_ledge_front else CLIFF_FRAMES_EARTH_LIP
		frame = lip_frames[1] if is_bottom else lip_frames[0]
	var ends: int = 0
	for side: Vector2i in CLIFF_END_BITS:
		if _is_open_face_end(cell, side, level):
			ends += CLIFF_END_BITS[side]
	return Rect2(Vector2(frame, ends) * CLIFF_SEGMENT, CLIFF_SEGMENT)


## Returns the part of prop_house.png for the segment of a house wall's face at a
## level: a beam along the top segment, a stone footing on the bottom one, and
## a window in the top segment of every other bay of a building's outside
## (south) wall, not at its corners. Open ends pick the row, as for cliffs.
func _get_house_face_region(cell: Vector2i, level: int, bottom_height: int, top_height: int) -> Rect2:
	var is_top: bool = level == top_height - 1
	var is_bottom: bool = level == bottom_height
	var frame: int = HOUSE_FRAME_MIDDLE
	if is_top and is_bottom:
		frame = HOUSE_FRAME_SINGLE
	elif is_bottom:
		frame = HOUSE_FRAME_BOTTOM
	elif is_top:
		frame = HOUSE_FRAME_WINDOW if _has_window(cell) else HOUSE_FRAME_TOP
	var ends: int = 0
	for side: Vector2i in CLIFF_END_BITS:
		if _is_open_face_end(cell, side, level):
			ends += CLIFF_END_BITS[side]
	return Rect2(Vector2(frame, ends) * CLIFF_SEGMENT, CLIFF_SEGMENT)


## Returns true if a house wall cell gets a window: in the building's south
## wall, every other cell from its west corner, never a corner.
func _has_window(cell: Vector2i) -> bool:
	var rect := _layout.get_building_rect(_layout.get_building_of(cell))
	var is_corner: bool = cell.x == rect.position.x or cell.x == rect.end.x - 1
	return cell.y == rect.end.y - 1 and not is_corner and (cell.x - rect.position.x) % 2 == 1


## Adds the flat top of a wall (a house's timber top plate, or a placeholder
## colour) over area.
func _add_wall_top(piece: Node2D, area: Rect2, is_house: bool) -> void:
	if is_house and _house_texture != null:
		_add_rect(piece, area, Color.WHITE, _house_texture, HOUSE_WALL_TOP_REGION)
	else:
		_add_rect(piece, area, COLOR_HOUSE_TOP if is_house else COLOR_WALL_TOP)


## Adds the shadow an outdoor block casts on the ground: a box as tall as the
## block, its shadow moving with the sun (ShadowLayer). Ramps cast none (the
## block they lead up to does); buildings cast one for the whole house
## (GymMap._add_roof()).
func _add_cast_shadow(cell: Vector2i) -> void:
	if _shadows == null or _layout.is_ramp(cell) or _layout.is_part_of_building(cell):
		return
	var height: int = _layout.get_height(cell)
	if height <= 0:
		return
	var footprint := Rect2(Vector2(cell * TILE), Vector2.ONE * TILE)
	_shadows.add_caster(BoxShadowCaster.new(footprint, height * _level_height))


## Returns true if the segment of a cell's face at a level shows its end on
## one side (left or right): the cell beside it has no face there, and the
## ground in front of that cell is no higher than the segment. Where it is
## higher (an inner corner, the raised ground turning toward the camera), that
## top covers the end, so the face just meets its rim.
func _is_open_face_end(cell: Vector2i, side: Vector2i, level: int) -> bool:
	if _has_face_at(cell + side, level):
		return false
	return _layout.get_edge_height(cell + side + Vector2i.DOWN, Vector2i.UP) <= level


## Returns true if a cell's front face has a segment at a level: the face
## reaches from the height in front of the cell up to the cell's own height.
func _has_face_at(cell: Vector2i, level: int) -> bool:
	var top_height := _layout.get_edge_height(cell, Vector2i.DOWN)
	var bottom_height := _layout.get_edge_height(cell + Vector2i.DOWN, Vector2i.UP)
	return level >= bottom_height and level < top_height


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
	if _stairs_texture != null:
		_add_stairs(ramp, cell, up, corners)
		return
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
	_add_polygon(ramp, _get_ramp_side(cell, up), COLOR_WALL_FRONT)


## Draws a ramp as stone stairs from tile_stairs.png: the frame for its direction
## stretched over its sloped surface (corners, in CELL_CORNERS order), and for
## east and west ramps the stone wall under the high side.
func _add_stairs(ramp: Node2D, cell: Vector2i, up: Vector2i, corners: PackedVector2Array) -> void:
	var frame_offset := Vector2(STAIRS_FRAMES[up] * STAIRS_FRAME.x, 0.0)
	var uv := _offset_points(STAIRS_UVS[up], frame_offset)
	_add_polygon(ramp, corners, Color.WHITE, _stairs_texture, uv)
	if up.x == 0:
		return
	var side_uv := _offset_points(STAIRS_SIDE_UVS[up], frame_offset)
	_add_polygon(ramp, _get_ramp_side(cell, up), Color.WHITE, _stairs_texture, side_uv)


## Returns the triangle of wall under an east or west ramp's high side, in map
## space: its high corner, the point under it, and its low corner.
func _get_ramp_side(cell: Vector2i, up: Vector2i) -> PackedVector2Array:
	var high_corner := Vector2(1.0, 1.0) if up.x > 0 else Vector2(0.0, 1.0)
	var low_corner := Vector2(1.0 - high_corner.x, 1.0)
	var high_point := _get_ramp_point(cell, high_corner)
	var low_point := _get_ramp_point(cell, low_corner)
	var side := PackedVector2Array([high_point, Vector2(high_point.x, low_point.y), low_point])
	return side


## Returns points (Vector2s) moved by offset.
static func _offset_points(points: Array, offset: Vector2) -> PackedVector2Array:
	var moved := PackedVector2Array()
	for point: Vector2 in points:
		moved.append(point + offset)
	return moved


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


## Adds a filled rect to a piece (map space). With a texture, region is the
## part of it stretched over the rect.
func _add_rect(
		piece: Node2D,
		rect: Rect2,
		color: Color,
		texture: Texture2D = null,
		region: Rect2 = Rect2(),
) -> void:
	var uv := PackedVector2Array()
	if texture != null:
		uv = ShapeUtils.rect_points(region)
	_add_polygon(piece, ShapeUtils.rect_points(rect), color, texture, uv)


## Adds a filled shape to a piece. points are in map space. With a texture, uv
## gives each point's place in it, in pixels, and color tints it. The shape
## itself stays at the piece's origin (its sort point), which the see-through
## shader reads to tell whether a piece is in front of the player.
func _add_polygon(
		piece: Node2D,
		points: PackedVector2Array,
		color: Color,
		texture: Texture2D = null,
		uv: PackedVector2Array = PackedVector2Array(),
) -> void:
	var polygon := Polygon2D.new()
	polygon.color = color
	if texture != null:
		polygon.texture = texture
		polygon.uv = uv
	var local_points := PackedVector2Array()
	for point: Vector2 in points:
		local_points.append(point - piece.position)
	polygon.polygon = local_points
	_add_shape(piece, polygon)


## Adds a shape to a piece and gives it the material for its block's height.
func _add_shape(piece: Node2D, shape: CanvasItem) -> void:
	piece.add_child(shape)
	register_shape(shape, piece.get_meta(WALL_LEVEL_META))
