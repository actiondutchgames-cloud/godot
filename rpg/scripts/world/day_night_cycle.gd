class_name DayNightCycle
extends Node
## The clock of the day and night, and where the light comes from.
##
## Time runs from sunrise (0) through the day (settings.day_duration seconds)
## and the night (settings.night_duration seconds), then round again. From the
## time it works out:
## - where the sun is: it rises on the left of the screen, arcs over the back
##   of the scene and sets on the right; at night the moon takes the same path.
##   get_shadow_offset() says where shadows fall, get_sun_direction() where on
##   screen the light comes from.
## - the colour grade: the settings' keys blended around the current time
##   (get_grade()).
## Listeners (ScreenGrade, and the level, which passes the light on to its
## ShadowLayer) update on changed. See Documentation/DayNight.md.

## Emitted whenever the time moves: every frame while the clock runs, and when
## it's set; also when speed changes.
signal changed

## Durations, sun path and grading keys (data/world/day_night.tres).
@export var settings: DayNightSettings
## Seconds into the cycle when the scene starts: 0 is sunrise,
## settings.day_duration is sunset.
@export var start_time: float = 0.0
## How fast time runs: 1 is real time, 0 stops the clock. Debug tools change
## it. Changing it emits changed.
@export var speed: float = 1.0:
	set(value):
		if value == speed:
			return
		speed = value
		changed.emit()

## Seconds since sunrise, from 0 to the length of the cycle. Set it with
## set_time().
var time: float = 0.0

## The current grade: the blend of the keys around time. Owned by this node,
## so blending never changes the shared settings.
var _grade := TimeOfDayGrade.new()
## Every grade key of the day and the night, in time order, and the second of
## the cycle each one sits at.
var _keys: Array[TimeOfDayGrade] = []
var _key_times := PackedFloat32Array()
var _shadow_offset := Vector2.ZERO
var _shadow_across := Vector2.RIGHT
var _sun_direction := Vector2.UP


func _ready() -> void:
	if settings == null or settings.get_cycle_duration() <= 0.0:
		push_error("DayNightCycle: no settings (or a zero-length day and night); "
				+ "the clock is stopped.")
		set_process(false)
		return
	_collect_keys()
	set_time(start_time)


func _process(delta: float) -> void:
	if is_zero_approx(speed):
		return
	set_time(time + delta * speed)


## Moves the clock to a number of seconds after sunrise (any value: it wraps
## round the cycle) and updates the light and the grade.
func set_time(seconds: float) -> void:
	time = fposmod(seconds, settings.get_cycle_duration())
	_update_light()
	_update_grade()
	changed.emit()


## Returns true between sunrise and sunset.
func is_day() -> bool:
	return time < settings.day_duration


## Returns how long the current day or night lasts, in seconds.
func get_phase_duration() -> float:
	return settings.day_duration if is_day() else settings.night_duration


## Returns how many seconds of the current day or night have passed.
func get_phase_time() -> float:
	return time if is_day() else time - settings.day_duration


## Returns how far through the current day or night it is: 0 at its start,
## 1 at its end.
func get_phase_progress() -> float:
	var duration := get_phase_duration()
	return get_phase_time() / duration if duration > 0.0 else 0.0


## Returns where a shadow falls on the ground per pixel of height of what casts
## it: the shadow of the top of a 32 px wall reaches 32 times this from its
## foot. Points right in the morning, toward the camera at midday and left in
## the evening (also at night, for the moon).
func get_shadow_offset() -> Vector2:
	return _shadow_offset


## Returns the ground direction square to the shadows, one pixel long on the
## ground (shorter on screen toward the camera, like the shadows): how wide
## things like a tree's crown lie across their shadow.
func get_shadow_across() -> Vector2:
	return _shadow_across


## Returns the direction from the middle of the screen toward the sun (or the
## moon): (-1, 0) at sunrise, (0, -1) at midday, (1, 0) at sunset.
func get_sun_direction() -> Vector2:
	return _sun_direction


## Returns the current colour grade. Shared: read it, don't change it.
func get_grade() -> TimeOfDayGrade:
	return _grade


## Gathers the day keys, then the night keys, with the second of the cycle each
## one sits at.
func _collect_keys() -> void:
	for key: TimeOfDayGrade in settings.day_grades:
		_add_key(key, key.progress * settings.day_duration)
	for key: TimeOfDayGrade in settings.night_grades:
		_add_key(key, settings.day_duration + key.progress * settings.night_duration)
	if _keys.is_empty():
		push_warning("DayNightCycle: the settings have no grade keys; the screen stays as drawn.")


func _add_key(key: TimeOfDayGrade, key_time: float) -> void:
	if key == null:
		return
	_keys.append(key)
	_key_times.append(key_time)


## Works out the shadows and the sun's direction from how far along its arc the
## sun (or moon) is. It's lowest at the ends of the arc, where shadows are
## longest.
func _update_light() -> void:
	var arc: float = get_phase_progress() * PI
	var height: float = sin(arc)
	var elevation: float = deg_to_rad(lerpf(
			settings.low_elevation_degrees, settings.high_elevation_degrees, height))
	var length: float = minf(1.0 / tan(elevation), settings.max_shadow_length)
	_shadow_offset = Vector2(cos(arc), height * settings.shadow_depth_scale) * length
	_shadow_across = Vector2(height, -cos(arc) * settings.shadow_depth_scale)
	_sun_direction = Vector2(-cos(arc), -height)


## Blends the two keys around the current time, eased so the look settles at
## each key. After the last key comes the first one again.
func _update_grade() -> void:
	if _keys.is_empty():
		return
	var count: int = _keys.size()
	var before: int = count - 1
	for index: int in count:
		if _key_times[index] <= time:
			before = index
	var after: int = (before + 1) % count
	var cycle: float = settings.get_cycle_duration()
	var span: float = fposmod(_key_times[after] - _key_times[before], cycle)
	var elapsed: float = fposmod(time - _key_times[before], cycle)
	var weight: float = smoothstep(0.0, 1.0, elapsed / span) if span > 0.0 else 0.0
	_grade.set_blend(_keys[before], _keys[after], weight)
