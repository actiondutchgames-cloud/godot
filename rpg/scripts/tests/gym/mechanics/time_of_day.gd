extends GymMechanic
## Debug controls for the day/night cycle, in the cheat menu (owner,
## 2026-12-14: no debug keys): one button changes how fast time runs (x1,
## x10, x60, stopped), and holding the backward or forward button scrubs
## time. A clock in the top-right corner shows whether it's day or night,
## how far through it is and the speed.
##
## Changes go through the Sky replicator (context.sky), so in multiplayer
## they're the host's to make: on a client they show at once and are sent to
## the host, which makes them everyone's.

## The speeds N steps through. 0 stops the clock.
const SPEEDS: Array[float] = [1.0, 10.0, 60.0, 0.0]
## The cheat menu section and buttons (localization keys).
const SECTION_KEY: StringName = &"gym.cheat.section.time"
const SPEED_CHEAT_KEY: StringName = &"gym.cheat.time_speed"
const BACKWARD_CHEAT_KEY: StringName = &"gym.cheat.time_backward"
const FORWARD_CHEAT_KEY: StringName = &"gym.cheat.time_forward"
## The clock sits on the UI layer (the Gym's UI), above the screen grade.
const CLOCK_LAYER: int = 2
## Gap between the clock and the top-right corner of the screen, in pixels.
const CLOCK_MARGIN := Vector2(12.0, 8.0)
const DAY_KEY: StringName = &"gym.time_of_day.day"
const NIGHT_KEY: StringName = &"gym.time_of_day.night"
const STOPPED_KEY: StringName = &"gym.time_of_day.stopped"

## Seconds of the cycle that pass per real second while a scrub button is
## held.
@export var scrub_speed: float = 60.0

## -1 while the backward button is held, 1 while forward is, 0 otherwise.
var _scrub_direction: int = 0
var _clock: Label
## What the clock shows (phase, whole seconds, speed index), so its text is only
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
	context.day_night.changed.connect(_update_clock)
	_update_clock()
	set_process(false)


func add_cheats(menu: CheatMenu) -> void:
	menu.add_button(SECTION_KEY, SPEED_CHEAT_KEY, _next_speed)
	menu.add_hold_button(SECTION_KEY, BACKWARD_CHEAT_KEY, _scrub.bind(-1), _scrub.bind(0))
	menu.add_hold_button(SECTION_KEY, FORWARD_CHEAT_KEY, _scrub.bind(1), _scrub.bind(0))


func _process(delta: float) -> void:
	context.sky.request_time(context.day_night.time + _scrub_direction * scrub_speed * delta)


func _next_speed() -> void:
	context.sky.request_speed(SPEEDS[(_get_speed_index() + 1) % SPEEDS.size()])


## Scrubs time while direction isn't 0 (-1 backward, 1 forward).
func _scrub(direction: int) -> void:
	_scrub_direction = direction
	set_process(direction != 0)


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
	var state := Vector3i(
			int(day_night.is_day()), int(day_night.get_phase_time()), _get_speed_index())
	if state == _shown_state:
		return
	_shown_state = state
	var speed: float = day_night.speed
	var speed_text: String = (
			LocalizationDB.localize(STOPPED_KEY) if is_zero_approx(speed)
			else "x%d" % int(speed)
	)
	_clock.text = LocalizationDB.localize_format(DAY_KEY if day_night.is_day() else NIGHT_KEY, {
		"time": _format_minutes(day_night.get_phase_time()),
		"length": _format_minutes(day_night.get_phase_duration()),
		"speed": speed_text,
	})


## Returns the index in SPEEDS of the clock's speed, or -1 for another speed.
func _get_speed_index() -> int:
	return SPEEDS.find(context.day_night.speed)


## Returns seconds as minutes and seconds, like "3:07".
static func _format_minutes(seconds: float) -> String:
	var whole: int = int(seconds)
	return "%d:%02d" % [floori(whole / 60.0), whole % 60]
