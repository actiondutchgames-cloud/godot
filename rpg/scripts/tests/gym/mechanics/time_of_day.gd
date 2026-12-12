extends GymMechanic
## Debug controls for the day/night cycle: N changes how fast time runs (x1,
## x10, x60, stopped), and holding , or . scrubs time backward or forward
## (Shift: faster). A clock in the top-right corner shows whether it's day or
## night, how far through it is and the speed.

## The speeds N steps through. 0 stops the clock.
const SPEEDS: Array[float] = [1.0, 10.0, 60.0, 0.0]
## Scrubbing with Shift held is this many times faster.
const FAST_SCRUB_FACTOR: float = 4.0
## The clock sits on the UI layer (the Gym's UI), above the screen grade.
const CLOCK_LAYER: int = 2
## Gap between the clock and the top-right corner of the screen, in pixels.
const CLOCK_MARGIN := Vector2(12.0, 8.0)
const DAY_KEY: StringName = &"gym.time_of_day.day"
const NIGHT_KEY: StringName = &"gym.time_of_day.night"
const STOPPED_KEY: StringName = &"gym.time_of_day.stopped"

## Seconds of the cycle that pass per real second while , or . is held.
@export var scrub_speed: float = 60.0

var _speed_index: int = 0
## -1 while , is held, 1 while . is held, 0 otherwise.
var _scrub_direction: int = 0
var _clock: Label
## What the clock shows (phase, whole seconds, speed), so its text is only
## rebuilt when that changes, not every frame.
var _shown_state := Vector3i(-1, -1, -1)


func setup(new_context: GymContext) -> void:
	super(new_context)
	var layer := CanvasLayer.new()
	layer.name = "ClockLayer"
	layer.layer = CLOCK_LAYER
	add_child(layer)
	_clock = UiStyle.make_label("", UiStyle.COLOR_TEXT)
	_clock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.offset_right = -CLOCK_MARGIN.x
	_clock.offset_top = CLOCK_MARGIN.y
	layer.add_child(_clock)
	context.day_night.speed = SPEEDS[_speed_index]
	context.day_night.changed.connect(_update_clock)
	_update_clock()
	set_process(false)


func get_help() -> String:
	return LocalizationDB.localize(&"gym.help.time_of_day")


func _process(delta: float) -> void:
	var rate: float = scrub_speed
	if Input.is_physical_key_pressed(KEY_SHIFT):
		rate *= FAST_SCRUB_FACTOR
	var day_night := context.day_night
	day_night.set_time(day_night.time + _scrub_direction * rate * delta)


func _unhandled_input(event: InputEvent) -> void:
	if _get_pressed_key(event) == KEY_N:
		_speed_index = (_speed_index + 1) % SPEEDS.size()
		context.day_night.speed = SPEEDS[_speed_index]
		_update_clock()
		return
	var key := event as InputEventKey
	if context == null or key == null:
		return
	if key.physical_keycode == KEY_COMMA or key.physical_keycode == KEY_PERIOD:
		# Pressed or released: read both keys, so holding both scrubs neither way.
		_scrub_direction = (
				int(Input.is_physical_key_pressed(KEY_PERIOD))
				- int(Input.is_physical_key_pressed(KEY_COMMA))
		)
		set_process(_scrub_direction != 0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _clock != null:
		_shown_state = Vector3i(-1, -1, -1)
		_update_clock()


## Shows "Day 3:12 / 10:00   x10" (or Night, or stopped) in the player's
## language, when any of it has changed.
func _update_clock() -> void:
	var day_night := context.day_night
	if day_night.settings == null:
		return
	var state := Vector3i(int(day_night.is_day()), int(day_night.get_phase_time()), _speed_index)
	if state == _shown_state:
		return
	_shown_state = state
	var speed: float = SPEEDS[_speed_index]
	var speed_text: String = (
			LocalizationDB.localize(STOPPED_KEY) if is_zero_approx(speed)
			else "x%d" % int(speed)
	)
	_clock.text = LocalizationDB.localize_format(DAY_KEY if day_night.is_day() else NIGHT_KEY, {
		"time": _format_minutes(day_night.get_phase_time()),
		"length": _format_minutes(day_night.get_phase_duration()),
		"speed": speed_text,
	})


## Returns seconds as minutes and seconds, like "3:07".
static func _format_minutes(seconds: float) -> String:
	var whole: int = int(seconds)
	return "%d:%02d" % [floori(whole / 60.0), whole % 60]
