class_name GymMap
extends Node2D
## The Gym's level: the room from a text layout (GymLayout), built as nodes.
##
## GymLayout reads the layout and knows the rules (heights, ramps, ledges,
## buildings, who may move where). This node builds what's drawn and solid:
## the floors, the raised blocks (through GymBlockBuilder), fences (GymFence),
## doors and gates (Door scenes from door_scene and gate_scene) and building
## roofs (GymRoof). Its public methods are what characters and mechanics use;
## pass can_enter, elevation_at and get_solids to a GridCharacter.
##
## Everything, walls and characters, is y-sorted together by the feet
## (Documentation/World.md → "Height levels"). Every node in the map is tagged
## with the building it belongs to, so shade_outside() can darken everything
## outside one building. The map blocks a door's cell while it's closed, and
## moves anyone still in it out when it shuts; a gate blocks only with its thin
## posts and panel.

## Which piece of prop_bridge.png a bridge cell uses, by whether the cells
## west and east of it are bridge too (frames left to right).
enum BridgePiece { WEST_END, MIDDLE, EAST_END }

## Pixels per cell.
const TILE: int = 32
## z_index of the floor, below everything in the map. Overlays drawn on the
## floor (like the grid lines) use a z_index between this and 0.
const FLOOR_Z_INDEX: int = -2
## z_index of the shadows trees, cliffs and buildings cast: on the floor, under
## everything that stands.
const SHADOW_Z_INDEX: int = FLOOR_Z_INDEX + 1
## How far in front of its back edge a block's top sorts, and how far behind
## its front edge its face sorts, in pixels. Keeps the top over the face of a
## taller block behind it. Both must stay smaller than a character's collision
## half height (GridCharacter.collision_half_size.y), so a character that is
## touching a wall still sorts on the correct side of it.
const TOP_SORT_INSET: float = 2.0
const FACE_SORT_INSET: float = 3.0
## How far behind a building's front edge its roof sorts, in pixels. Just
## less than FACE_SORT_INSET, so the roof draws over the building's front wall.
const ROOF_SORT_INSET: float = 2.5
## Meta on every node of the map: index of the building it belongs to, or -1.
const BUILDING_META: StringName = &"building"
## A character's feet are this far below its position (sprite centre, feet on
## row 30 of the 32 px frame). Pieces sort at their base minus this, so a
## character draws in front of a wall exactly when its feet are below the base.
const FEET_OFFSET: float = 14.0
const DEFAULT_LAYOUT: String = """
###############################################~~###
#.....T........................................~~..#
#.............................T.............Y..~~..#
#.....................:::::....................~~..#
#..::::::::::::::::::::::::....................~~..#
#..:..................:::::........Y...........~~..#
#.Y:......................................T....~~..#
#..:...........................................~~..#
#..:...............................T...........~~..#
#..:.....................................~~~...~~..#
#..:........#####.........BBBBBBBB.......~~~..~~...#
#..:...#######22#....3....B,,,,,,B...T...~~~..~~...#
#..:...####>2222#.........B,,,,,,B............~~~..#
#..:...#########.....2....B,,,,,,B.....Y.......~~..#
#..:...ssss^#####.......P.B,,,,,,B.............~~.T#
#..:::::::::::::::::::::::BBBDBBBB............~~...#
#..#......::::::::::::::::::::::::::::::::::::HH...#
#.........222..........=====G====....v.......~~~...#
#;;;;######............=;;;;:;;;=..####<.....~~....#
#;;;;;;;;;;;.......#...=;;;;:;;;=..####...T..~~...Y#
#;;T;;;;;;.........#...=;;;;:;;;=...^..Y.....~~....#
#;;;;;;;Y..............==========............~~....#
#############################################~~#####
"""
## How high a tree counts as, in levels, for the see-through circle: taller
## than any block in the Gym, so it fades for a player standing on one too.
const TREE_LEVEL: int = 4
## Placeholder colour of a bridge deck when no bridge_texture is set.
const COLOR_BRIDGE := Color("#b08657")
## Placeholder colours, for the floor when no ground_tileset is set and for
## indoor floors when no house_texture is.
const COLOR_FLOOR_LIGHT := Color("#c9d4b0")
const COLOR_FLOOR_DARK := Color("#bcc8a2")
const COLOR_INDOOR_LIGHT := Color("#c9a77a")
const COLOR_INDOOR_DARK := Color("#bd9a6c")

## The room, one text character per cell. See GymLayout.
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
## Scene placed on tree ("T", "Y") cells. Its root must be a TreeProp.
@export var tree_scene: PackedScene
@export_group("Art")
## The outdoor ground: grass, dirt paths and dark grass, picked by TerrainPainter
## from the layout. Without it the floor is a placeholder checkerboard.
@export var ground_tileset: TileSet
## The front face of raised blocks (one segment per level) and the stairs drawn
## on ramps. Without them blocks and ramps are drawn in placeholder colours.
@export var cliff_texture: Texture2D
@export var stairs_texture: Texture2D
## Building walls, wall tops, indoor floors and roofs (prop_house.png). Without it
## they're drawn in placeholder colours.
@export var house_texture: Texture2D
## Fence posts and rails (prop_fence.png).
@export var fence_texture: Texture2D
## Bridge decks (prop_bridge.png): its west end, middle and east end, 32x32
## each, side by side. Without it bridges are drawn in a placeholder colour.
@export var bridge_texture: Texture2D

## Width and height of the map, in cells.
var size := Vector2i.ZERO
## Where the "P" is in the layout. If there is none, the first floor cell.
var player_start := Vector2i.ZERO

var _layout: GymLayout
var _blocks: GymBlockBuilder
## Door cells that are closed (blocked). Gates block with solids instead.
var _closed: Dictionary[Vector2i, bool] = {}
## Door or gate cell -> its Door (a Gate is a Door).
var _passages: Dictionary[Vector2i, Door] = {}
## Fence cell -> its fence.
var _fences: Dictionary[Vector2i, GymFence] = {}
## Building index -> its roof.
var _roofs: Array[GymRoof] = []
## Tree cell -> its tree.
var _trees: Dictionary[Vector2i, TreeProp] = {}
## The node that draws every bridge deck, or null if there are none.
var _bridges: Node2D = null
## Cell -> the solids of things placed in it that never move: characters
## standing still (NPCs) and props like the training dummy. An Array[Rect2].
var _placed_solids: Dictionary[Vector2i, Array] = {}
## Picks the ground tiles. Null without a ground_tileset.
var _ground: TerrainPainter
## The shadows trees, cliffs and buildings cast, moved by set_light().
var _shadows := ShadowLayer.new()


func _ready() -> void:
	_layout = GymLayout.new(layout, building_wall_height)
	size = _layout.size
	player_start = _layout.player_start
	if ground_tileset != null:
		_ground = TerrainPainter.new(ground_tileset)
		_ground.joins[GymLayout.Ground.DARK_GRASS] = [GymLayout.Ground.PATH]
		# The floor is one layer under everything: it runs on under raised
		# blocks and ramps without an edge toward them. Water keeps its bank
		# against a cliff.
		_ground.covered = _layout.is_raised
		_ground.edged_under_cover = [GymLayout.Ground.WATER]
	_blocks = GymBlockBuilder.new(self, _layout, level_height, door_height)
	_blocks.set_art(_ground, cliff_texture, stairs_texture, house_texture)
	_add_shadow_layer()
	_blocks.set_shadow_layer(_shadows)
	# The floor gets its own node so overlays can draw between it and the walls.
	# Each building gets its own floor, so its inside can stay lit while the
	# outside darkens.
	if _ground != null:
		_add_ground()
	else:
		_add_floor("Floor", -1)
	for building: int in _layout.get_building_count():
		_add_floor("Floor_Building_%d" % building, building)
	for y: int in size.y:
		for x: int in size.x:
			_build_cell(Vector2i(x, y))
	_add_bridges()
	for building: int in _layout.get_building_count():
		_add_roof(building)
	var trees := _layout.get_trees()
	for cell: Vector2i in trees:
		_add_tree(cell, trees[cell])


## Returns the ground y a block's top (or a ramp) sorts at: just inside its back
## edge.
static func get_top_sort_y(cell: Vector2i) -> float:
	return cell.y * TILE - TOP_SORT_INSET


## Returns the ground y a block's face sorts at: just inside its front edge.
static func get_face_sort_y(cell: Vector2i) -> float:
	return (cell.y + 1) * TILE - FACE_SORT_INSET


## Returns the ground y something standing in the middle of a cell sorts at.
static func get_middle_sort_y(cell: Vector2i) -> float:
	return cell.y * TILE + TILE * 0.5


## Returns a new y-sorted child of map for one piece of a cell, tagged with
## its building (-1 for none). sort_y is the ground y it sorts at, compared
## with characters' feet; the node sits FEET_OFFSET above it because
## characters sort by their position, which is that far above the feet.
static func make_piece(
		map: Node2D,
		piece_name: String,
		cell: Vector2i,
		sort_y: float,
		building: int,
) -> Node2D:
	var piece := Node2D.new()
	piece.name = piece_name
	piece.position = Vector2(cell.x * TILE, sort_y - FEET_OFFSET)
	piece.set_meta(BUILDING_META, building)
	map.add_child(piece)
	return piece


## Returns the height of a cell in levels: 0 for floor and outside the map. For
## a ramp, returns the height of its low end.
func get_height(cell: Vector2i) -> int:
	return _layout.get_height(cell)


## Returns true if the cell is a ramp.
func is_ramp(cell: Vector2i) -> bool:
	return _layout.is_ramp(cell)


## Returns the index of the building whose indoor floor the cell is, or -1 if
## the cell is outdoors (doorways count as outdoors).
func building_at(cell: Vector2i) -> int:
	return _layout.building_at(cell)


## Returns true if the cell is part of a building: its indoor floor, walls or
## doorways.
func is_part_of_building(cell: Vector2i) -> bool:
	return _layout.is_part_of_building(cell)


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


## Sets how visible a building's south wall tops are (0 hidden, 1 shown). From
## the inside they're the wall between the player and the camera.
func set_inner_walls_alpha(building: int, alpha: float) -> void:
	_blocks.set_inner_walls_alpha(building, alpha)


## Gives every wall, top, ramp and roof shape a material chosen by the height
## of its block: material_for_level is func(level: int) -> Material. Used by
## the see-through circle, which needs to know how high each wall is. Applies
## to shapes already built and any built later.
func set_wall_materials(material_for_level: Callable) -> void:
	_blocks.set_materials(material_for_level)


## Sets the light for the shadows trees, cliffs and buildings cast (see
## ShadowLayer.set_light()): from a DayNightCycle's get_shadow_offset() and
## get_shadow_across(), how dark they are (0-1) and the colour they darken
## toward. Character shadows don't change.
func set_light(offset: Vector2, across: Vector2, strength: float, color: Color) -> void:
	_shadows.set_light(offset, across, strength, color)


## Returns true if a character standing in from_cell may move into to_cell.
## Pass this as GridCharacter.can_enter. A closed door's cell is never
## allowed; otherwise GymLayout.can_enter() decides.
func can_enter(from_cell: Vector2i, to_cell: Vector2i) -> bool:
	if _closed.has(to_cell):
		return false
	return _layout.can_enter(from_cell, to_cell)


## Returns the ground height, in levels, at a point in this node's space.
## Part way up a ramp gives a fraction. Pass this as GridCharacter.elevation_at.
func elevation_at(point: Vector2) -> float:
	var cell := _point_to_cell(point)
	return _layout.get_ground_height(cell, point / TILE - Vector2(cell))


## Returns what the ground at a point (this node's space) is made of, for
## footsteps: wood in buildings and on bridges, stone on stairs (ramps),
## dirt on paths, grass elsewhere (block tops are grass too). Pass this as
## MovementSounds.surface_at.
func surface_at(point: Vector2) -> StringName:
	var cell := _point_to_cell(point)
	if _layout.is_part_of_building(cell) or _layout.is_bridge(cell):
		return MovementSounds.WOOD
	if _layout.is_ramp(cell):
		return MovementSounds.STONE
	if _layout.get_height(cell) == 0 and _layout.get_ground(cell) == GymLayout.Ground.PATH:
		return MovementSounds.DIRT
	return MovementSounds.GRASS


## Returns the solid rectangles that may touch an area (this node's space):
## fence posts and rails, tree trunks, the footprints of characters standing
## still (add_standing_character()), placed props (add_solids()), and the
## panels and posts of doors and gates. Pass
## this as GridCharacter.get_solids. Only cells near the area are looked at,
## so the cost doesn't grow with the size of the map.
func get_solids(area: Rect2) -> Array[Rect2]:
	var solids: Array[Rect2] = []
	var first := _point_to_cell(area.position)
	var last := _point_to_cell(area.end)
	# An open panel reaches into the next cell, so passages one cell further
	# out count too.
	for y: int in range(first.y - 1, last.y + 2):
		for x: int in range(first.x - 1, last.x + 2):
			var cell := Vector2i(x, y)
			var is_in_area: bool = (
					x >= first.x and x <= last.x
					and y >= first.y and y <= last.y
			)
			if is_in_area and _fences.has(cell):
				solids.append_array(_fences[cell].get_solids())
			if is_in_area and _trees.has(cell):
				solids.append_array(_trees[cell].get_solids())
			if is_in_area and _placed_solids.has(cell):
				solids.append_array(_placed_solids[cell])
			var passage: Door = _passages.get(cell, null)
			if passage != null and passage.area.grow(TILE).intersects(area):
				solids.append_array(passage.get_solids())
	return solids


## Makes a character that stands still (an NPC) solid: others can't walk
## through its footprint (get_solids()). It counts in the cell it stands in
## now. The character must be a child of the map.
## TODO: a character that walks around would need its entry moved on
## cell_changed (and its footprint can reach into the next cell).
func add_standing_character(character: GridCharacter) -> void:
	add_solids(character.cell, [character.get_footprint()])


## Makes something placed in a cell solid (this node's space): others can't
## walk through rects (get_solids()). For things that never move, like the
## training dummy. Each rect must lie in or near the cell.
func add_solids(cell: Vector2i, rects: Array[Rect2]) -> void:
	if not _placed_solids.has(cell):
		_placed_solids[cell] = []
	_placed_solids[cell].append_array(rects)


## Lets something placed in the map cast a shadow that moves with the sun
## (set_light()), like the trees' shadows.
func add_shadow_caster(caster: ShadowCaster) -> void:
	_shadows.add_caster(caster)


static func _point_to_cell(point: Vector2) -> Vector2i:
	return Vector2i((point / TILE).floor())


func _build_cell(cell: Vector2i) -> void:
	if _layout.is_door(cell):
		_blocks.add_lintel(cell)
		_add_passage(cell, door_scene, get_face_sort_y(cell))
	elif _layout.is_gate(cell):
		_add_passage(cell, gate_scene, get_middle_sort_y(cell))
	elif _layout.is_fence(cell):
		_add_fence(cell)
	else:
		_blocks.add_block(cell)


## Places a door or gate scene on a cell. sort_y is the ground y it sorts at.
## Its panel is solid at rest (get_solids()) and moves characters it comes to
## rest on out to one side; a door's cell is also blocked while it's closed,
## and anyone in it is moved out when it shuts.
## Doors swing out of their building.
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
	passage.set_meta(BUILDING_META, _layout.get_building_of(cell))
	add_child(passage)
	var area := Rect2(Vector2(cell * TILE), Vector2.ONE * TILE)
	var opening: float = door_height if _layout.is_door(cell) else 0.0
	var is_horizontal := _layout.is_horizontal_passage(cell)
	var outward := _layout.get_outward(cell, is_horizontal)
	passage.place(area, is_horizontal, opening, get_height(cell), outward)
	_passages[cell] = passage
	passage.openable.opened.connect(_on_passage_rested.bind(passage))
	passage.openable.closed.connect(_on_passage_rested.bind(passage))
	if passage is Gate:
		return
	passage.openable.opened.connect(_on_passage_opened.bind(cell))
	passage.openable.closing_started.connect(_on_passage_closing_started.bind(cell))
	passage.openable.closed.connect(_on_door_closed.bind(passage))
	if not passage.openable.is_open:
		_closed[cell] = true


## Adds a fence cell: a post with rails toward neighbouring fences and gates.
func _add_fence(cell: Vector2i) -> void:
	var fence := GymFence.new()
	fence.name = "Fence_%d_%d" % [cell.x, cell.y]
	fence.tile = TILE
	fence.texture = fence_texture
	for side: Vector2i in GymFence.SIDES:
		if _layout.connects_fence(cell, side):
			fence.connections.append(side)
	# It sorts at the middle of the cell, moved up by FEET_OFFSET like every
	# sorted piece, and draws from the ground there.
	fence.position = Vector2(cell.x * TILE + TILE * 0.5, get_middle_sort_y(cell) - FEET_OFFSET)
	fence.ground = Vector2(0.0, FEET_OFFSET)
	fence.set_meta(BUILDING_META, -1)
	add_child(fence)
	_fences[cell] = fence


## Adds a tree: it sorts by its trunk base in the middle of the cell, its trunk
## is solid, and the see-through circle can fade it.
func _add_tree(cell: Vector2i, variant: TreeProp.Variant) -> void:
	if tree_scene == null:
		push_warning("GymMap: no tree scene set; leaving out the tree at %s." % cell)
		return
	var tree := tree_scene.instantiate() as TreeProp
	if tree == null:
		push_error("GymMap: the tree scene doesn't have a TreeProp root.")
		return
	tree.name = "Tree_%d_%d" % [cell.x, cell.y]
	tree.variant = variant
	tree.feet_offset = FEET_OFFSET
	tree.position = Vector2(cell.x * TILE + TILE * 0.5, get_middle_sort_y(cell) - FEET_OFFSET)
	tree.set_meta(BUILDING_META, -1)
	add_child(tree)
	_blocks.register_shape(tree.sprite, TREE_LEVEL)
	_shadows.add_caster(tree.get_shadow_caster())
	_trees[cell] = tree


## Adds one node that draws every bridge deck (BRIDGE_CHAR cells) flat on the
## ground, over the water and under the shadows and everything standing.
## Bridges only run east-west for now. TODO: north-south bridges need their
## own art.
func _add_bridges() -> void:
	var cells: Array[Vector2i] = []
	for y: int in size.y:
		for x: int in size.x:
			if _layout.is_bridge(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	if cells.is_empty():
		return
	_bridges = Node2D.new()
	_bridges.name = "Bridges"
	_bridges.z_index = FLOOR_Z_INDEX
	_bridges.set_meta(BUILDING_META, -1)
	add_child(_bridges)
	_bridges.draw.connect(_on_bridges_draw.bind(cells))


## Returns which piece of the bridge art a bridge cell uses.
func _get_bridge_piece(cell: Vector2i) -> BridgePiece:
	var has_west := _layout.is_bridge(cell + Vector2i.LEFT)
	var has_east := _layout.is_bridge(cell + Vector2i.RIGHT)
	if has_west and has_east:
		return BridgePiece.MIDDLE
	if has_west:
		return BridgePiece.EAST_END
	return BridgePiece.WEST_END


## Adds the layer the cast shadows are drawn on, over the floor.
func _add_shadow_layer() -> void:
	_shadows.name = "Shadows"
	_shadows.z_index = SHADOW_Z_INDEX
	_shadows.set_meta(BUILDING_META, -1)
	add_child(_shadows)


## Adds the outdoor ground: a TileMapLayer filled with grass, dirt path and
## dark grass tiles from the layout, edges matched by TerrainPainter. It's one
## complete layer: under raised blocks and ramps it carries on from the floor
## around them (GymLayout.get_floor_ground()), so their rounded corners and rims
## show the path or grass that runs under them. Cells of buildings are left
## empty: their own floors draw them.
func _add_ground() -> void:
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = ground_tileset
	ground.z_index = FLOOR_Z_INDEX
	ground.set_meta(BUILDING_META, -1)
	add_child(ground)
	_ground.paint(ground, Rect2i(Vector2i.ZERO, size), _get_ground_terrain)


## Returns the terrain of a cell for the ground layer, or -1 for building cells.
func _get_ground_terrain(cell: Vector2i) -> int:
	if _layout.is_part_of_building(cell):
		return -1
	return _layout.get_floor_ground(cell)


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
	var rect := _layout.get_building_rect(building)
	var wall_height := _layout.get_building_height(building)
	var roof := GymRoof.new()
	roof.name = "Roof_%d" % building
	var sort_y: float = rect.end.y * TILE - ROOF_SORT_INSET
	roof.position = Vector2(rect.position.x * TILE, sort_y - FEET_OFFSET)
	roof.footprint = Rect2(Vector2(rect.position * TILE) - roof.position, Vector2(rect.size * TILE))
	roof.lift = wall_height * level_height
	roof.texture = house_texture
	roof.set_meta(BUILDING_META, building)
	add_child(roof)
	# One level above the walls, so the see-through circle can fade it too.
	_blocks.register_shape(roof, wall_height + 1)
	_roofs.append(roof)
	# The house casts one shadow, as a box up to halfway up its roof (a box
	# up to the ridge would throw too much shadow off the sloping ends).
	var footprint := Rect2(Vector2(rect.position * TILE), Vector2(rect.size * TILE))
	# Its footprint stays unshaded: that's the indoor floor.
	_shadows.add_caster(BoxShadowCaster.new(footprint, roof.lift + roof.rise * 0.5, false))


## Returns the building a node of the map belongs to, or -1. Characters belong
## to the building they stand inside.
## Returns the characters in the map.
func _get_characters() -> Array[GridCharacter]:
	var characters: Array[GridCharacter] = []
	for child: Node in get_children():
		var character := child as GridCharacter
		if character != null:
			characters.append(character)
	return characters


func _building_of_node(item: CanvasItem) -> int:
	if item is GridCharacter:
		return building_at((item as GridCharacter).cell)
	var building: int = item.get_meta(BUILDING_META, -1)
	return building


## Draws the floor of one building (or of everything outside buildings, -1):
## wooden boards (house_texture) or a checkerboard over the cells of the
## building's footprint (or the map).
func _on_floor_draw(floor_node: Node2D, building: int) -> void:
	var cells := Rect2i(Vector2i.ZERO, size)
	if building >= 0:
		cells = _layout.get_building_rect(building)
	for y: int in range(cells.position.y, cells.end.y):
		for x: int in range(cells.position.x, cells.end.x):
			if _layout.get_building_of(Vector2i(x, y)) != building:
				continue
			var is_light: bool = (x + y) % 2 == 0
			var rect := Rect2(x * TILE, y * TILE, TILE, TILE)
			if building >= 0 and house_texture != null:
				var regions := GymBlockBuilder.HOUSE_FLOOR_REGIONS
				floor_node.draw_texture_rect_region(house_texture, rect, regions[int(is_light)])
				continue
			var color: Color = COLOR_FLOOR_LIGHT if is_light else COLOR_FLOOR_DARK
			if building >= 0:
				color = COLOR_INDOOR_LIGHT if is_light else COLOR_INDOOR_DARK
			floor_node.draw_rect(rect, color)


## Draws the bridge decks: their piece of bridge_texture, or a placeholder.
func _on_bridges_draw(cells: Array[Vector2i]) -> void:
	for cell: Vector2i in cells:
		var rect := Rect2(Vector2(cell * TILE), Vector2.ONE * TILE)
		if bridge_texture == null:
			_bridges.draw_rect(rect, COLOR_BRIDGE)
			continue
		var region := Rect2(_get_bridge_piece(cell) * TILE, 0.0, TILE, TILE)
		_bridges.draw_texture_rect_region(bridge_texture, rect, region)


## Moves every character the panel came to rest on out to one side of it: the
## side their feet are on, or the other side if something is in the way.
func _on_passage_rested(passage: Door) -> void:
	for character: GridCharacter in _get_characters():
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


## Moves everyone still standing in a door's cell when it shuts out of the
## cell, to the side of the door their feet are on (normally back inside, as
## the panel closes on the cell's outer edge).
func _on_door_closed(passage: Door) -> void:
	for character: GridCharacter in _get_characters():
		character.nudge(passage.get_area_push(character))


func _on_passage_opened(cell: Vector2i) -> void:
	_closed.erase(cell)


func _on_passage_closing_started(cell: Vector2i) -> void:
	_closed[cell] = true
