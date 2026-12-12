class_name RainRipples
extends Node
## Raindrops landing on water: while it rains, small rings pop up and spread
## on the water tiles on screen, more the heavier the rain
## (WeatherData.rain_amount). See Documentation/Weather.md → "Raindrops on
## water".
##
## It finds the water by itself: every TileMapLayer in the scene whose tile set
## has an atlas source with water_texture. Each one gets a RippleDrawer child,
## so the rings draw right over the water, under anything added to the map
## after it (bridges, shadows, everything standing). A drop only lands where
## the tile's own pixel is water (bluish), not on the grass and banks at its
## edges.

## The size of the area drops_per_cell counts for, in pixels.
const CELL_AREA: float = 32.0 * 32.0
## The ring at each stage of a ripple, as pixel offsets from where the drop
## landed: a splash, a small ring, a wider flat one.
const STAGES: Array[Array] = [
	[Vector2(0, 0)],
	[Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1)],
	[Vector2(-2, 0), Vector2(2, 0), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
]
## The ring's pixels must all be water to land there: the widest stage, and
## its middle.
const LANDING_CHECKS: Array[Vector2] = [
	Vector2(0, 0), Vector2(-2, 0), Vector2(2, 0), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1),
]

## How many drops land per second on one 32×32 px area of water in the
## heaviest rain.
@export var drops_per_cell: float = 1.2
## Seconds a ring takes from the splash until it's gone.
@export var ripple_time: float = 0.5
## The ring's colour (the water's accent); alpha is how strongly it shows.
@export var color: Color = Color(0.62, 0.82, 0.9, 0.9)

## The weather whose rain makes the drops.
@export var weather: WeatherCycle
## The water tiles' texture (tile_water.png): the layers using it get drops.
@export var water_texture: Texture2D

## One per water layer.
var _drawers: Array[RippleDrawer] = []
## The water texture's pixels, to check where a drop may land.
var _water_image: Image
## Drops still to land, carried over from earlier frames (a fraction).
var _pending_drops: float = 0.0
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.randomize()
	if weather == null or water_texture == null:
		push_warning("RainRipples: no weather or water texture set; no drops on water.")
		set_process(false)
		return
	_water_image = water_texture.get_image()
	if _water_image.is_compressed():
		_water_image.decompress()
	# The level builds its map in its own _ready, after this one.
	_find_water_layers.call_deferred()


func _process(delta: float) -> void:
	var rain: float = weather.get_state().rain_amount
	for drawer: RippleDrawer in _drawers:
		drawer.advance(delta / maxf(ripple_time, 0.01))
	if rain <= 0.0 or _drawers.is_empty():
		_pending_drops = 0.0
		return
	var view := _get_visible_rect()
	_pending_drops += drops_per_cell * rain * view.get_area() / CELL_AREA * delta
	while _pending_drops >= 1.0:
		_pending_drops -= 1.0
		var point := Vector2(
				_random.randf_range(view.position.x, view.end.x),
				_random.randf_range(view.position.y, view.end.y))
		for drawer: RippleDrawer in _drawers:
			if drawer.try_drop(point.floor(), _water_image):
				break


## The part of the world on screen, in canvas (global) coordinates.
func _get_visible_rect() -> Rect2:
	var viewport := get_viewport()
	return viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect()


func _find_water_layers() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	for node: Node in scene.find_children("*", "TileMapLayer", true, false):
		var layer := node as TileMapLayer
		var source_id := _get_water_source(layer.tile_set)
		if source_id < 0:
			continue
		var drawer := RippleDrawer.new(layer, source_id, color)
		drawer.name = "RainRipples"
		layer.add_child(drawer)
		_drawers.append(drawer)


## Returns the id of the tile set's atlas source drawn from water_texture, or
## -1.
func _get_water_source(tile_set: TileSet) -> int:
	if tile_set == null:
		return -1
	for index: int in tile_set.get_source_count():
		var source_id := tile_set.get_source_id(index)
		var source := tile_set.get_source(source_id) as TileSetAtlasSource
		if source != null and source.texture == water_texture:
			return source_id
	return -1


## Draws the rings on one water layer, in its own space.
class RippleDrawer extends Node2D:

	var _layer: TileMapLayer
	var _source_id: int
	var _color: Color
	## Each ring: x, y where it landed, z how far through it is (0 to 1).
	var _ripples: PackedVector3Array = []

	func _init(layer: TileMapLayer, source_id: int, ring_color: Color) -> void:
		_layer = layer
		_source_id = source_id
		_color = ring_color

	## Lands a drop at a global point if it's on this layer's water. Returns
	## whether it landed.
	func try_drop(global_point: Vector2, water_image: Image) -> bool:
		var point := _layer.to_local(global_point).floor()
		for check: Vector2 in RainRipples.LANDING_CHECKS:
			if not _is_water(point + check, water_image):
				return false
		_ripples.append(Vector3(point.x, point.y, 0.0))
		return true

	## Moves every ring on by step (of its whole life) and drops the finished
	## ones. Redraws only while there are rings, and once more to clear them.
	func advance(step: float) -> void:
		if _ripples.is_empty():
			return
		var kept := PackedVector3Array()
		for ripple: Vector3 in _ripples:
			ripple.z += step
			if ripple.z < 1.0:
				kept.append(ripple)
		_ripples = kept
		queue_redraw()

	func _draw() -> void:
		var stages: int = RainRipples.STAGES.size()
		for ripple: Vector3 in _ripples:
			var stage: int = mini(int(ripple.z * stages), stages - 1)
			var ring_color := _color
			# The last ring fades as it spreads.
			if stage == stages - 1:
				ring_color.a *= 0.6
			var origin := Vector2(ripple.x, ripple.y)
			for offset: Vector2 in RainRipples.STAGES[stage]:
				draw_rect(Rect2(origin + offset, Vector2.ONE), ring_color)

	## Whether the pixel at a point (layer space) is open water: on a tile of
	## the water source, and bluish in its first frame.
	func _is_water(point: Vector2, water_image: Image) -> bool:
		var cell := _layer.local_to_map(point)
		if _layer.get_cell_source_id(cell) != _source_id:
			return false
		var source := _layer.tile_set.get_source(_source_id) as TileSetAtlasSource
		var region := source.get_tile_texture_region(_layer.get_cell_atlas_coords(cell))
		var in_tile := Vector2i(point - _layer.map_to_local(cell)) + region.size / 2
		var pixel := water_image.get_pixelv(region.position + in_tile)
		return pixel.a > 0.5 and pixel.b > pixel.r + 0.15 and pixel.b >= pixel.g
