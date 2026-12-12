class_name WeatherSettings
extends Resource
## The weathers that can come and how they change over. Read by WeatherCycle;
## the game's settings live in data/world/weather.tres. See
## Documentation/Weather.md.

## Every weather that can come, clear included.
@export var weathers: Array[WeatherData] = []
## The weather a scene starts with (its id). Empty: the first one.
@export var start_weather: StringName = &"clear"
## Seconds one weather takes to fade into the next, at normal speed.
@export var transition_duration: float = 20.0


## Returns the weather with an id, or null if there's none.
func find(id: StringName) -> WeatherData:
	for weather: WeatherData in weathers:
		if weather != null and weather.id == id:
			return weather
	return null
