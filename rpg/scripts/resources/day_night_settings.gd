class_name DayNightSettings
extends Resource
## How long a day and a night last, how the sun (and the moon) cross the sky,
## and the colour grading keys over the cycle. Read by DayNightCycle; the
## game's settings live in data/world/day_night.tres. See
## Documentation/DayNight.md.
##
## Over a day the sun rises on the left of the screen, climbs in an arc over
## the back of the scene (north) and sets on the right. Over a night the moon
## takes the same path. Shadows point away from whichever is up.

## Seconds from sunrise to sunset, in real time at normal speed.
@export var day_duration: float = 600.0
## Seconds from sunset to sunrise, in real time at normal speed.
@export var night_duration: float = 180.0

@export_group("Sun and shadows")
## How high the sun (or moon) is at sunrise and sunset, in degrees. Low values
## give long shadows at the ends of the day.
@export_range(1.0, 89.0, 0.5) var low_elevation_degrees: float = 18.0
## How high it is at the top of its arc (midday, midnight), in degrees.
@export_range(1.0, 89.0, 0.5) var high_elevation_degrees: float = 60.0
## Shadows toward or away from the camera are this much shorter on screen than
## sideways ones, because the ground is seen at an angle (1 = no change).
@export_range(0.1, 1.0, 0.05) var shadow_depth_scale: float = 0.6
## Longest a shadow may get, as a multiple of the height of what casts it.
@export var max_shadow_length: float = 2.5
## The colour shadows darken toward, before the screen grade. Its alpha is
## ignored: each grade key's shadow_strength sets how dark they are.
@export var shadow_color: Color = Color("#23233d")

@export_group("Colour grading")
## Keys over the day (progress 0 = sunrise, 1 = sunset), in order of progress.
@export var day_grades: Array[TimeOfDayGrade] = []
## Keys over the night (progress 0 = sunset, 1 = sunrise), in order of
## progress. Blending runs on round the clock: after the last night key comes
## the first day key.
@export var night_grades: Array[TimeOfDayGrade] = []


## Returns the length of a whole day and night, in seconds.
func get_cycle_duration() -> float:
	return day_duration + night_duration
