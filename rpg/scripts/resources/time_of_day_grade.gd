class_name TimeOfDayGrade
extends Resource
## One key of the day/night colour grading: how the screen looks, and how dark
## the world's shadows are, at one moment of the day or the night.
##
## DayNightSettings holds a list of these for the day and one for the night.
## DayNightCycle blends between the two keys around the current time, so a key
## only says what the look is at its own moment. See
## Documentation/DayNight.md.

## Where this key sits in its half of the cycle: 0 = sunrise (day keys) or
## sunset (night keys), 1 = sunset (day) or sunrise (night).
@export_range(0.0, 1.0, 0.005) var progress: float = 0.0
## Multiplies every colour on screen. White leaves the picture as drawn.
@export var tint: Color = Color.WHITE
## Light added on top, screen-blended so it lifts the darks the most: the
## golden haze of dawn, the pink of sunset. Black adds nothing. Strongest on
## the sun's side of the screen.
@export var glow: Color = Color.BLACK
## 1 keeps colours as drawn, below 1 washes them toward grey, above 1 makes
## them richer.
@export_range(0.0, 2.0, 0.01) var saturation: float = 1.0
## How dark the shadows trees, cliffs and buildings cast are (0 = none,
## 1 = solid shadow colour).
@export_range(0.0, 1.0, 0.01) var shadow_strength: float = 0.3


## Sets this key to the blend of a and b, weight (0-1) of the way from a to b.
## progress is left alone.
func set_blend(a: TimeOfDayGrade, b: TimeOfDayGrade, weight: float) -> void:
	tint = a.tint.lerp(b.tint, weight)
	glow = a.glow.lerp(b.glow, weight)
	saturation = lerpf(a.saturation, b.saturation, weight)
	shadow_strength = lerpf(a.shadow_strength, b.shadow_strength, weight)
