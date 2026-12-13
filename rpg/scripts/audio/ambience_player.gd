class_name AmbiencePlayer
extends Node
## The world's background sound, from the weather, the time of day and
## whether the player is indoors (owner, 2026-12-13).
##
## - Rain: a rain loop that follows the weather's rain_amount. Indoors it
##   fades over to a muffled rain loop (rain on the roof).
## - Wind: in clear weather a light breeze passes now and then; in gusty
##   weather (rain) gusts of wind come instead, more often the gustier it is.
##   No wind loop (owner, 2026-12-13: one-shots, not a constant loop).
## - Clear weather: birds call by day and crickets chirp at night, now and
##   then (owner, 2026-12-13: rarely), from a random spot around the camera.
##   Rain heavier than quiet_rain silences breezes, birds and crickets.
## - Indoors (set_indoors(), from the level): everything outside goes through
##   the Outdoors bus, which turns dull and quieter (a low-pass filter), so
##   birds and wind sound like they're through the walls.
##
## Each one-shot (an _Occasional) waits a random time, plays if the weather
## and time allow it, and waits again. The rain loops fade toward their
## target volume and are paused while silent; targets are worked out when
## the weather or indoors changes, not every frame. It keeps playing while the game is paused (inventory, pause
## menu). Each game plays its own ambience from its own (shared) weather and
## clock; nothing is sent (Documentation/Netcode.md). Sounds and their files:
## Sounds, Documentation/Audio.md.

const RAIN: StringName = &"amb_rain_loop"
const RAIN_MUFFLED: StringName = &"amb_rain_muffled_loop"
const BREEZE: StringName = &"amb_breeze"
const GUST: StringName = &"amb_wind_gust"
const BIRDS: StringName = &"amb_birds"
const CRICKETS: StringName = &"amb_crickets"
## The loops and the bus each plays on.
const LOOPS: Dictionary[StringName, StringName] = {
	RAIN: Sounds.BUS_OUTDOORS,
	RAIN_MUFFLED: Sounds.BUS_AMBIENCE,
}
## Gusts (WeatherData.gusts, 0-1) below this bring no gusts of wind.
const MIN_GUSTS: float = 0.05
## Loudness (0-1) below which a loop counts as silent and is paused.
const SILENT: float = 0.001
## The Outdoors bus's low-pass cutoff outside, in Hz: nothing is filtered.
const OPEN_CUTOFF_HZ: float = 20000.0
## How loud gusts are in still weather (0-1, linear), rising to 1 at the
## gustiest.
const CALM_GUST_VOLUME: float = 0.5
## How near an occasional sound can play, as a part (0-1) of its distance.
const NEAREST_DISTANCE: float = 0.3
## The least an occasional sound's waits are divided by (a speed-up of 0
## would wait forever).
const MIN_SPEED_UP: float = 0.01
## The shortest fade, in seconds (a fade of 0 would divide by zero).
const MIN_FADE_SECONDS: float = 0.001

## The clock (day or night) and the weather it follows. Without them it's a
## clear day.
@export var day_night: DayNightCycle
@export var weather: WeatherCycle
## Seconds a loop takes to fade fully in or out.
@export var fade_seconds: float = 3.0
## Seconds going in or out of a building takes to muffle or clear the sound.
@export var indoor_fade_seconds: float = 0.6
## Indoors, the Outdoors bus is cut above this many Hz and lowered by
## indoor_volume_db.
@export var indoor_cutoff_hz: float = 600.0
@export var indoor_volume_db: float = -8.0
## Rain (WeatherData.rain_amount, 0-1) above which breezes, birds and
## crickets stop.
@export_range(0.0, 1.0, 0.01) var quiet_rain: float = 0.2
## Seconds between breezes, bird calls, cricket chirps and gusts: a random
## time between x and y. Gusts come up to gust_speed_up times as often at
## full gusts. TODO: placeholder timings (owner, 2026-12-13: birds and
## crickets rarely), tune by ear.
@export var breeze_wait: Vector2 = Vector2(10.0, 25.0)
@export var bird_wait: Vector2 = Vector2(15.0, 40.0)
@export var cricket_wait: Vector2 = Vector2(12.0, 35.0)
@export var gust_wait: Vector2 = Vector2(8.0, 20.0)
@export var gust_speed_up: float = 2.0
## How far from the camera's centre birds and crickets are heard from, at
## most, in pixels.
@export var creature_distance: float = 220.0

## Loop id -> its player and fade state.
var _loops: Dictionary[StringName, _Loop] = {}
var _is_indoors: bool = false
## 0 = outdoor sound, 1 = fully muffled indoors.
var _indoor_amount: float = 0.0
var _is_day: bool = true
var _rain: float = 0.0
## How windy it is, 0-1 (from the weather's gusts).
var _gustiness: float = 0.0
## The sounds that play now and then (kept here: their timers call them).
var _occasionals: Array[_Occasional] = []
## The Outdoors bus and its low-pass filter, or -1 / null without them.
var _outdoors_bus: int = -1
var _low_pass: AudioEffectLowPassFilter = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_outdoors_bus = AudioServer.get_bus_index(Sounds.BUS_OUTDOORS)
	if _outdoors_bus >= 0 and AudioServer.get_bus_effect_count(_outdoors_bus) > 0:
		_low_pass = AudioServer.get_bus_effect(_outdoors_bus, 0) as AudioEffectLowPassFilter
	# The bus is shared: undo any muffling left by an earlier AmbiencePlayer.
	_apply_indoors()
	for id: StringName in LOOPS:
		_loops[id] = _Loop.new(Sounds.make_player(id, LOOPS[id]), Sounds.get_volume_db(id))
		add_child(_loops[id].player)
	_add_occasional(BREEZE, 0.0, breeze_wait, _is_breezy)
	_add_occasional(GUST, 0.0, gust_wait, _is_gusty, _get_gust_volume, _get_gust_speed_up)
	_add_occasional(BIRDS, creature_distance, bird_wait, _is_quiet_day)
	_add_occasional(CRICKETS, creature_distance, cricket_wait, _is_quiet_night)
	if weather != null:
		weather.changed.connect(_update_targets)
	if day_night != null:
		day_night.changed.connect(_on_day_night_changed)
		_is_day = day_night.is_day()
	_update_targets()
	# Start at the right volumes, not faded in from silence.
	for loop: _Loop in _loops.values():
		loop.amount = loop.target
		loop.apply()


func _exit_tree() -> void:
	# The bus outlives this node: leave the next scene's outdoors unmuffled.
	_indoor_amount = 0.0
	_apply_indoors()


func _process(delta: float) -> void:
	var is_settled: bool = true
	var step: float = delta / maxf(fade_seconds, MIN_FADE_SECONDS)
	for loop: _Loop in _loops.values():
		if loop.amount != loop.target:
			loop.amount = move_toward(loop.amount, loop.target, step)
			loop.apply()
			is_settled = is_settled and loop.amount == loop.target
	var indoor_target: float = 1.0 if _is_indoors else 0.0
	if _indoor_amount != indoor_target:
		var indoor_step: float = delta / maxf(indoor_fade_seconds, MIN_FADE_SECONDS)
		_indoor_amount = move_toward(_indoor_amount, indoor_target, indoor_step)
		_apply_indoors()
		is_settled = is_settled and _indoor_amount == indoor_target
	if is_settled:
		set_process(false)


## Muffles the outdoors (true) or clears it (false): the player walked into
## or out of a building.
func set_indoors(is_now_indoors: bool) -> void:
	if is_now_indoors == _is_indoors:
		return
	_is_indoors = is_now_indoors
	_update_targets()


## Works out every loop's target volume from the weather, the time of day
## and indoors, and starts fading toward them.
func _update_targets() -> void:
	if weather != null:
		var state := weather.get_state()
		_rain = state.rain_amount
		_gustiness = state.gusts
	var indoors: float = 1.0 if _is_indoors else 0.0
	_loops[RAIN].target = _rain * (1.0 - indoors)
	_loops[RAIN_MUFFLED].target = _rain * indoors
	set_process(true)


## Applies how far indoors the sound is: the Outdoors bus's filter and volume.
func _apply_indoors() -> void:
	if _outdoors_bus < 0:
		return
	AudioServer.set_bus_volume_db(_outdoors_bus, lerpf(0.0, indoor_volume_db, _indoor_amount))
	if _low_pass != null:
		# Eased in pitch (log of the frequency), so the change sounds even.
		var log_cutoff: float = lerpf(log(OPEN_CUTOFF_HZ), log(indoor_cutoff_hz), _indoor_amount)
		_low_pass.cutoff_hz = exp(log_cutoff)


## Adds a sound that plays now and then (see _Occasional).
func _add_occasional(
		id: StringName,
		distance: float,
		wait: Vector2,
		is_allowed: Callable,
		get_volume_db: Callable = Callable(),
		get_speed_up: Callable = Callable(),
) -> void:
	var occasional := _Occasional.new(id, wait, is_allowed)
	occasional.distance = distance
	occasional.get_volume_db = get_volume_db
	occasional.get_speed_up = get_speed_up
	occasional.get_listener_position = _get_listener_position
	_occasionals.append(occasional)
	add_child(occasional.player)
	add_child(occasional.timer)
	occasional.wait_again()


## Returns where the camera looks, in global coordinates (where the
## listener is), or the origin without a camera.
func _get_listener_position() -> Vector2:
	var camera := get_viewport().get_camera_2d()
	return camera.get_screen_center_position() if camera != null else Vector2.ZERO


func _on_day_night_changed() -> void:
	# Sent every frame while the clock runs; only day turning to night matters.
	if day_night.is_day() == _is_day:
		return
	_is_day = day_night.is_day()
	_update_targets()


func _is_quiet() -> bool:
	return _rain <= quiet_rain


func _is_breezy() -> bool:
	return _is_quiet() and _gustiness < MIN_GUSTS


func _is_gusty() -> bool:
	return _gustiness >= MIN_GUSTS


func _is_quiet_day() -> bool:
	return _is_quiet() and _is_day


func _is_quiet_night() -> bool:
	return _is_quiet() and not _is_day


## Gusts are louder the gustier the weather, in dB.
func _get_gust_volume() -> float:
	return linear_to_db(lerpf(CALM_GUST_VOLUME, 1.0, _gustiness))


func _get_gust_speed_up() -> float:
	return lerpf(1.0, gust_speed_up, _gustiness)


## One loop: its player, its own volume, and how loud it is now and should be
## (0-1).
class _Loop:
	var player: AudioStreamPlayer
	var base_db: float = 0.0
	var amount: float = 0.0
	var target: float = 0.0

	func _init(loop_player: AudioStreamPlayer, volume_db: float) -> void:
		player = loop_player
		base_db = volume_db
		player.volume_db = linear_to_db(0.0)

	## Sets the player's volume from amount, pausing it while silent. Starts
	## it (at a random point, so loops don't line up) the first time it's
	## heard.
	func apply() -> void:
		if player.stream == null:
			return
		var is_heard: bool = amount > SILENT
		player.volume_db = base_db + linear_to_db(maxf(amount, SILENT))
		if is_heard and not player.playing:
			player.play(randf() * player.stream.get_length())
		player.stream_paused = not is_heard


## A sound that plays now and then: waits a random time between wait.x and
## wait.y (divided by get_speed_up's answer, if set), plays one of its
## variants if is_allowed says so, and waits again. It's heard from a random
## spot up to distance pixels from the camera (0: right at the camera, for
## wind all around).
class _Occasional:
	var id: StringName
	var wait: Vector2
	var is_allowed: Callable
	var distance: float = 0.0
	## Optional: extra volume in dB, and how many times as often it comes.
	var get_volume_db: Callable = Callable()
	var get_speed_up: Callable = Callable()
	## Returns where the camera looks (global): func() -> Vector2.
	var get_listener_position: Callable = Callable()
	var player: AudioStreamPlayer2D
	var timer := Timer.new()

	func _init(sound_id: StringName, wait_range: Vector2, allowed: Callable) -> void:
		id = sound_id
		wait = wait_range
		is_allowed = allowed
		player = Sounds.make_world_player(id)
		player.bus = Sounds.BUS_OUTDOORS
		timer.one_shot = true
		timer.timeout.connect(_on_timer_timeout)

	## Starts the wait for the next time.
	func wait_again() -> void:
		var speed_up: float = get_speed_up.call() if get_speed_up.is_valid() else 1.0
		timer.start(randf_range(wait.x, wait.y) / maxf(speed_up, MIN_SPEED_UP))

	func _play() -> void:
		var stream := Sounds.get_stream(id)
		if stream == null:
			return
		var extra_db: float = get_volume_db.call() if get_volume_db.is_valid() else 0.0
		var offset := Vector2.from_angle(randf() * TAU) * randf_range(NEAREST_DISTANCE, 1.0) * distance
		player.global_position = get_listener_position.call() + offset
		player.stream = stream
		player.volume_db = Sounds.get_volume_db(id) + extra_db
		player.pitch_scale = Sounds.get_play_pitch(id)
		player.play()

	func _on_timer_timeout() -> void:
		if is_allowed.call():
			_play()
		wait_again()
