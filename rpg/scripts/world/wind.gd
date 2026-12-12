class_name Wind
extends Node
## The wind: how fast it moves the world and whether it bends whole trees.
## Trees (TreeProp) rustle and sway, and the animated tiles of the given tile
## sets (swaying grass, water ripples) play, speed times faster than normal;
## whole trees lean only as far as gusts allows. It follows the weather
## (WeatherData.wind_speed and gusts, blended while one weather fades into the
## next), so rain speeds everything up and bends the trees.
## See Documentation/Weather.md → "Wind".

## How much the tile animations' speed changes in one go. A new speed redraws
## every map layer that uses the tile set and makes its animations skip to
## another frame, so during a fade it changes in a few steps, not every frame.
const TILE_SPEED_STEP: float = 0.25

## The wind's speed right now: 1 is normal, 2 twice as fast. Read by anything
## that sways in script (TreeProp). Static because there's one sky; the Wind
## node in the scene sets it.
static var speed: float = 1.0
## How much the wind bends whole trees right now: 0 calm (only their leaves
## rustle), 1 rainy wind. Read by TreeProp; set like speed.
static var gusts: float = 0.0

## The weather the wind follows. Without one the wind stays at speed 1.
@export var weather: WeatherCycle
## Tile sets whose animated tiles (water, swaying grass) speed up with the
## wind. Changed in memory only, while the game runs.
@export var tile_sets: Array[TileSet] = []

## Every animated tile of tile_sets with the speed it was made with.
var _animated_tiles: Array[AnimatedTile] = []
## The wind speed last given to the tiles (a multiple of TILE_SPEED_STEP).
var _tile_speed: float = 1.0


func _ready() -> void:
	_find_animated_tiles()
	if weather == null:
		push_warning("Wind: no weather set; the wind stays at normal speed.")
		return
	weather.changed.connect(_update_speed)
	_update_speed()


func _exit_tree() -> void:
	speed = 1.0
	gusts = 0.0
	_set_tile_speed(1.0)


func _update_speed() -> void:
	var state := weather.get_state()
	speed = maxf(state.wind_speed, 0.0)
	gusts = clampf(state.gusts, 0.0, 1.0)
	var tile_speed: float = snappedf(speed, TILE_SPEED_STEP)
	if not is_equal_approx(tile_speed, _tile_speed):
		_set_tile_speed(tile_speed)


## Plays every animated tile at its own speed times wind_speed.
func _set_tile_speed(wind_speed: float) -> void:
	_tile_speed = wind_speed
	for tile: AnimatedTile in _animated_tiles:
		tile.source.set_tile_animation_speed(tile.coords, tile.base_speed * wind_speed)


func _find_animated_tiles() -> void:
	for tile_set: TileSet in tile_sets:
		if tile_set == null:
			continue
		for source_index: int in tile_set.get_source_count():
			var source := tile_set.get_source(tile_set.get_source_id(source_index)) as TileSetAtlasSource
			if source == null:
				continue
			for tile_index: int in source.get_tiles_count():
				var coords := source.get_tile_id(tile_index)
				if source.get_tile_animation_frames_count(coords) > 1:
					_animated_tiles.append(AnimatedTile.new(source, coords))


## One animated tile and the speed it was made with.
class AnimatedTile:
	var source: TileSetAtlasSource
	var coords: Vector2i
	var base_speed: float

	func _init(new_source: TileSetAtlasSource, new_coords: Vector2i) -> void:
		source = new_source
		coords = new_coords
		base_speed = source.get_tile_animation_speed(coords)
