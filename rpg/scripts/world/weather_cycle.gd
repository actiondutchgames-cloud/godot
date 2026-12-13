class_name WeatherCycle
extends Node
## Changes the weather now and then: when one weather's time is up it picks the
## next by weight (the same one can come again) and fades over to it. Its
## look (get_state()) sits on top of the day/night grade: ScreenGrade draws
## the fog and rain and multiplies the grade by it, and the level dims its
## cast shadows by shadow_scale. See Documentation/Weather.md.

## Emitted when the look changes: while a weather fades in, and when one is
## set.
signal changed
## Emitted when a new weather starts coming in.
signal weather_started(weather: WeatherData)

## The weathers and how they change (data/world/weather.tres).
@export var settings: WeatherSettings
## How fast weather time runs: 1 is real time, 0 stops it. Debug tools change
## it.
@export var speed: float = 1.0

## True while a debug tool holds a weather: it stays until released.
var is_held: bool = false
## True while something else decides the weather (a multiplayer host, through
## set_weather()): it never changes by itself, but still fades.
var is_remote: bool = false

## The weather coming in (or here), and the one it's fading from.
var _current: WeatherData
var _previous: WeatherData
## 0 = still the previous weather's look, 1 = fully the current one's.
var _amount: float = 1.0
## Seconds until the current weather makes way for the next.
var _time_left: float = 0.0
## The blended look. Owned by this node, so blending never changes the shared
## settings.
var _state := WeatherData.new()
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	if settings == null or settings.weathers.is_empty():
		push_error("WeatherCycle: no weathers set; the weather stays clear.")
		set_process(false)
		return
	_random.randomize()
	var start := settings.find(settings.start_weather)
	_start(start if start != null else settings.weathers[0], true)


func _process(delta: float) -> void:
	var step: float = delta * speed
	if step <= 0.0:
		return
	if _amount < 1.0:
		var duration: float = maxf(settings.transition_duration, 0.001)
		_amount = minf(_amount + step / duration, 1.0)
		_update_state()
	if is_held or is_remote:
		return
	_time_left -= step
	if _time_left <= 0.0:
		_start(_pick_next(), false)


## Brings in the weather with an id and holds it (no changes until release())
## when is_hold is true. is_instant skips the fade. Debug tools use this.
func set_weather(id: StringName, is_hold: bool, is_instant: bool = false) -> void:
	var weather := settings.find(id) if settings != null else null
	if weather == null:
		push_warning("WeatherCycle: no weather with id %s." % id)
		return
	is_held = is_hold
	_start(weather, is_instant)


## Lets the weather change by itself again after set_weather() (unless
## is_remote).
func release() -> void:
	is_held = false


## Returns the weather coming in (or here).
func get_current() -> WeatherData:
	return _current


## Returns the current look, blended while one weather fades into the next.
## Shared: read it, don't change it.
func get_state() -> WeatherData:
	return _state


## Starts a weather coming in, fading from the look on screen (even mid-fade),
## or at once if is_instant. The same weather again just lasts longer.
func _start(weather: WeatherData, is_instant: bool) -> void:
	if is_instant or _current == null:
		_previous = weather
		_amount = 1.0
	elif weather != _current:
		_previous = _state.duplicate() as WeatherData
		_amount = 0.0
	if weather != _current:
		_current = weather
		weather_started.emit(weather)
	_time_left = _random.randf_range(
			weather.min_duration, maxf(weather.max_duration, weather.min_duration))
	_update_state()


## Returns a weather picked by weight.
func _pick_next() -> WeatherData:
	var total: float = 0.0
	for weather: WeatherData in settings.weathers:
		total += maxf(weather.weight, 0.0)
	var roll: float = _random.randf() * total
	for weather: WeatherData in settings.weathers:
		roll -= maxf(weather.weight, 0.0)
		if roll < 0.0:
			return weather
	return _current


func _update_state() -> void:
	var from: WeatherData = _previous if _previous != null else _current
	_state.set_blend(from, _current, smoothstep(0.0, 1.0, _amount))
	changed.emit()
