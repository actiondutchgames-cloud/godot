class_name HeldUmbrella
extends CharacterComponent
## Component: an umbrella the character pulls out when it starts raining,
## holds while it rains, and puts away when the rain clears.
##
## It follows a WeatherCycle (weather, set by the level: in the Gym,
## gym.gd → _set_up_npcs()). When the weather's rain gets heavy enough
## (open_rain_amount) the character waits a random moment (min_delay to
## max_delay, so a crowd doesn't move in step), then plays the pull-out
## animation and holds the umbrella; now and then a drop runs off its edge.
## When the rain thins out (close_rain_amount) it waits again and plays the
## same animation backwards to put it away. If the rain comes back halfway
## through, it turns around from the frame it's on.
##
## The umbrella is two Sprite2Ds added to the character's sprite, so they
## follow its height, hops and size (ElevationView): the back sheet draws
## behind the character (the shaft behind the head and body), the front sheet
## over it (the canopy and the handle under the hand). The canopy is drawn in
## the grey keys and recoloured with palette; recoloured sheets are shared by
## every umbrella of the same colour. West-facing views flip the east-facing
## rows, like the character sheets.
## Art: assets/sprites/characters/held/ (tools/sprite_gen/build_umbrella.py).
## See Documentation/CharacterArt.md → "Held umbrella".
##
## Pulling it out and putting it away each make a sound (owner, 2026-12-13),
## at the character, on every game.
##
## In multiplayer the host's umbrellas decide: out_changed says when one
## starts coming out or going away, and on the other games is_remote makes
## it ignore the weather and follow set_out() instead.

## Emitted when it starts coming out (is_now_out true) or going away, after
## its random wait. Not emitted by set_weather() or set_out().
signal out_changed(is_now_out: bool)

const FRONT_TEXTURE: Texture2D = preload("res://assets/sprites/characters/held/char_umbrella_front.png")
const BACK_TEXTURE: Texture2D = preload("res://assets/sprites/characters/held/char_umbrella_back.png")
## The sheets' grid: columns of the animation, one row per drawn direction
## (CharacterSheet.DRAWN_ROWS). Must match build_umbrella.py.
const COLUMNS: int = 10
## Columns 0 to OPEN_FRAMES - 1 pull it out; backwards they put it away.
const OPEN_FRAMES: int = 6
## The still frame while it's held.
const HOLD_FRAME: int = 6
## A drop running off the canopy's edge while it's held.
const DRIP_FIRST_FRAME: int = 7
const DRIP_FRAMES: int = 3
## From the character frame's centre to the umbrella frame's centre: the
## character's 32 px frame sits 8 px in from the 48 px frame's sides and 16 px
## down from its top, leaving room for the canopy above the head.
const FRAME_OFFSET := Vector2(0.0, -8.0)
## Sounds of pulling it out and putting it away (Sounds ids).
const OPEN_SOUND: StringName = &"sfx_umbrella_open"
const CLOSE_SOUND: StringName = &"sfx_umbrella_close"

## The weather it follows. Without one the umbrella stays away.
@export var weather: WeatherCycle:
	set = set_weather
## The canopy's colour (grey keys → this palette). Null leaves it grey.
@export var palette: SpritePalette:
	set = set_palette
## Rain (WeatherData.rain_amount, 0-1) heavy enough to pull it out, and light
## enough to put it away. The gap keeps it from flickering during a fade.
@export_range(0.0, 1.0, 0.01) var open_rain_amount: float = 0.3
@export_range(0.0, 1.0, 0.01) var close_rain_amount: float = 0.1
## Seconds it waits before reacting to the rain: a random time between these.
@export var min_delay: float = 0.3
@export var max_delay: float = 2.5
## Speed of pulling it out and putting it away.
@export var frames_per_second: float = 10.0
## Speed of a drop running off, and the seconds held between drops: a random
## time between min_drip_wait and max_drip_wait.
@export var drip_frames_per_second: float = 8.0
@export var min_drip_wait: float = 1.5
@export var max_drip_wait: float = 4.0

## True while something else (a multiplayer host) decides when it comes out:
## the weather is ignored and set_out() moves it. Turning it off follows the
## weather again, at once.
var is_remote: bool = false:
	set = set_remote

## Recoloured [front, back] textures for each palette, shared by every
## umbrella of that colour so each colour is recoloured once.
static var _textures: Dictionary = {}

var _front: Sprite2D = null
var _back: Sprite2D = null
## Whether the rain calls for the umbrella.
var _wants_out: bool = false
## Whether it's coming out (or out). Follows _wants_out after the delay.
var _is_out: bool = false
## Seconds left before it reacts to _wants_out; negative when not waiting.
var _delay_left: float = -1.0
## How far it's been pulled out: 0 put away, OPEN_FRAMES fully open.
var _progress: float = 0.0
## Seconds until the next drop, and seconds into the drop running now (-1:
## none).
var _drip_wait: float = 0.0
var _drip_time: float = -1.0
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	super()
	set_process(false)
	if not has_character():
		return
	_random.randomize()
	# Deferred: the character is still setting up its children.
	_build.call_deferred()


func _process(delta: float) -> void:
	if _delay_left >= 0.0:
		_delay_left -= delta
		if _delay_left < 0.0 and _is_out != _wants_out:
			_is_out = _wants_out
			_play_sound()
			out_changed.emit(_is_out)
	var target: float = float(OPEN_FRAMES) if _is_out else 0.0
	_progress = move_toward(_progress, target, delta * frames_per_second)
	if _progress <= 0.0 and not _is_out and _delay_left < 0.0:
		_set_shown(false)
		set_process(false)
		return
	_show_column(_get_column(delta))


## Follows a weather (or none). The umbrella snaps to what that weather calls
## for right away, without the animation, so a scene that starts in the rain
## starts with umbrellas up. While is_remote it only remembers the weather.
func set_weather(value: WeatherCycle) -> void:
	if weather != null and weather.changed.is_connected(_on_weather_changed):
		weather.changed.disconnect(_on_weather_changed)
	weather = value
	if weather != null:
		weather.changed.connect(_on_weather_changed)
	if is_remote:
		return
	_wants_out = _is_rainy()
	_is_out = _wants_out
	_delay_left = -1.0
	_progress = float(OPEN_FRAMES) if _is_out else 0.0
	_drip_wait = _random.randf_range(min_drip_wait, max_drip_wait)
	_refresh()


## Starts it coming out or going away now, or with is_instant puts it there
## without the animation (for a game joining while it's out).
func set_out(is_now_out: bool, is_instant: bool = false) -> void:
	var is_turning: bool = is_now_out != _is_out
	_wants_out = is_now_out
	_is_out = is_now_out
	if is_turning and not is_instant:
		_play_sound()
	_delay_left = -1.0
	if is_instant:
		_progress = float(OPEN_FRAMES) if _is_out else 0.0
	_refresh()


## Returns true while it's out or coming out (not going away).
func is_out() -> bool:
	return _is_out


func set_remote(value: bool) -> void:
	if value == is_remote:
		return
	is_remote = value
	if not is_remote:
		set_weather(weather)


func set_palette(value: SpritePalette) -> void:
	palette = value
	_apply_textures()


## Returns true while the umbrella is out or on its way in or out.
func is_shown() -> bool:
	return _is_out or _progress > 0.0


## Adds the two sprites to the character's sprite, behind and over it.
func _build() -> void:
	if character.sprite == null:
		push_warning("HeldUmbrella: the character has no sprite, doing nothing.")
		return
	_back = _make_sprite("UmbrellaBack")
	_back.show_behind_parent = true
	_front = _make_sprite("UmbrellaFront")
	_apply_textures()
	_refresh()


func _make_sprite(sprite_name: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = sprite_name
	sprite.hframes = COLUMNS
	sprite.vframes = CharacterSheet.DRAWN_ROWS
	sprite.position = FRAME_OFFSET
	sprite.visible = false
	character.sprite.add_child(sprite)
	return sprite


## Gives the sprites the sheets recoloured for palette.
func _apply_textures() -> void:
	if _front == null:
		return
	var pair: Array = [FRONT_TEXTURE, BACK_TEXTURE]
	if palette != null:
		if not _textures.has(palette):
			_textures[palette] = [
				CharacterSpriteBaker.recolor_texture(FRONT_TEXTURE, palette),
				CharacterSpriteBaker.recolor_texture(BACK_TEXTURE, palette),
			]
		pair = _textures[palette]
	_front.texture = pair[0]
	_back.texture = pair[1]


## Shows the umbrella as it is now and processes only while it's out or
## changing.
func _refresh() -> void:
	if _front == null:
		return
	var is_busy: bool = is_shown() or _delay_left >= 0.0
	set_process(is_busy)
	if is_shown():
		_show_column(_get_column(0.0))
	else:
		_set_shown(false)


## Returns true if the weather's rain calls for the umbrella. Between the two
## thresholds it keeps what it wanted before.
func _is_rainy() -> bool:
	if weather == null:
		return false
	var rain: float = weather.get_state().rain_amount
	if rain >= open_rain_amount:
		return true
	if rain <= close_rain_amount:
		return false
	return _wants_out


## Returns the sheet column to show: a pull-out frame, or the held frame with
## a drop now and then.
func _get_column(delta: float) -> int:
	if _progress < OPEN_FRAMES:
		return mini(int(_progress), OPEN_FRAMES - 1)
	if _drip_time < 0.0:
		_drip_wait -= delta
		if _drip_wait > 0.0:
			return HOLD_FRAME
		_drip_time = 0.0
	_drip_time += delta
	var drip_frame: int = int(_drip_time * drip_frames_per_second)
	if drip_frame >= DRIP_FRAMES:
		_drip_time = -1.0
		_drip_wait = _random.randf_range(min_drip_wait, max_drip_wait)
		return HOLD_FRAME
	return DRIP_FIRST_FRAME + drip_frame


## Shows a column in the row for the character's facing (flipping the
## east-facing rows for west), or hides it during an action (a jump, a climb).
func _show_column(column: int) -> void:
	if _front == null:
		return
	if not character.action.is_empty():
		_set_shown(false)
		return
	var row := CharacterSheet.get_drawn_row(character.facing)
	var is_flipped := CharacterSheet.is_mirrored(character.facing)
	for sprite: Sprite2D in [_front, _back]:
		sprite.flip_h = is_flipped
		sprite.frame_coords = Vector2i(column, row)
		sprite.visible = true


func _set_shown(shown: bool) -> void:
	if _front == null:
		return
	_front.visible = shown
	_back.visible = shown


## Plays the sound of it coming out or going away, as _is_out says.
func _play_sound() -> void:
	if has_character():
		Sounds.play_at(OPEN_SOUND if _is_out else CLOSE_SOUND, character.get_global_feet_position())


func _on_weather_changed() -> void:
	if is_remote:
		return
	var wants: bool = _is_rainy()
	if wants == _wants_out:
		return
	_wants_out = wants
	_delay_left = _random.randf_range(min_delay, maxf(max_delay, min_delay))
	set_process(true)
