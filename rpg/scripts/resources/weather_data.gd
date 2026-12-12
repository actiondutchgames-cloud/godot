class_name WeatherData
extends Resource
## One kind of weather (clear, rain, fog): how often it comes, how long it
## lasts, and how it changes the look on top of the day/night grade. Listed in
## WeatherSettings (data/world/weather.tres). See Documentation/Weather.md.
##
## The look fields are relative to the day/night grade: a white tint,
## saturation 1, glow and shadow scales 1 and no fog or rain leave the picture
## as the time of day makes it (that's clear weather). Wind speed 1 and no
## gusts is a calm day.

## Name used in code and debug tools (&"rain").
@export var id: StringName = &""
## The weather's name for players (localization key).
@export var name_key: StringName = &""

@export_group("How often")
## How likely this weather is to come next, against the others' weights. The
## current weather can come again, which just makes it last longer.
@export var weight: float = 1.0
## How long it lasts once it comes, in seconds at normal speed: a random time
## between these.
@export var min_duration: float = 120.0
@export var max_duration: float = 240.0

@export_group("Look")
## Multiplies the day/night tint (white: no change).
@export var tint: Color = Color.WHITE
## Multiplies the day/night saturation (below 1 greys the world).
@export_range(0.0, 2.0, 0.01) var saturation: float = 1.0
## Multiplies the day/night glow: clouds dim the golden and pink light.
@export_range(0.0, 2.0, 0.01) var glow_scale: float = 1.0
## Multiplies how dark the cast shadows are: clouds soften them.
@export_range(0.0, 1.0, 0.01) var shadow_scale: float = 1.0
## The fog's colour (before the day/night grade, so it turns blue at night).
@export var fog_color: Color = Color(0.85, 0.87, 0.9)
## How thick the fog is: 0 none, 1 the fog colour covers everything.
@export_range(0.0, 1.0, 0.01) var fog_density: float = 0.0
## How heavy the rain is: 0 none, 1 the most streaks.
@export_range(0.0, 1.0, 0.01) var rain_amount: float = 0.0
## The colour of the rain streaks; alpha is how strongly they show.
@export var rain_color: Color = Color(0.75, 0.82, 0.92, 0.55)

@export_group("Wind")
## How fast the wind moves things (Wind): trees' leaves and sway, the swaying
## grass and the water animate this many times faster than normal. 1 is a
## calm day.
@export_range(0.0, 4.0, 0.05) var wind_speed: float = 1.0
## How much the wind bends whole trees (Wind.gusts): 0 calm, only their leaves
## rustle; 1 they lean their full sway_distance in gusts.
@export_range(0.0, 1.0, 0.05) var gusts: float = 0.0


## Sets this weather's look to the blend of a and b, weight (0-1) of the way
## from a to b. The other fields are left alone.
func set_blend(a: WeatherData, b: WeatherData, blend_weight: float) -> void:
	tint = a.tint.lerp(b.tint, blend_weight)
	saturation = lerpf(a.saturation, b.saturation, blend_weight)
	glow_scale = lerpf(a.glow_scale, b.glow_scale, blend_weight)
	shadow_scale = lerpf(a.shadow_scale, b.shadow_scale, blend_weight)
	fog_color = a.fog_color.lerp(b.fog_color, blend_weight)
	fog_density = lerpf(a.fog_density, b.fog_density, blend_weight)
	rain_amount = lerpf(a.rain_amount, b.rain_amount, blend_weight)
	rain_color = a.rain_color.lerp(b.rain_color, blend_weight)
	wind_speed = lerpf(a.wind_speed, b.wind_speed, blend_weight)
	gusts = lerpf(a.gusts, b.gusts, blend_weight)
