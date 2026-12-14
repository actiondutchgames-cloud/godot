extends GymMechanic
## Debug control for the weather, a cheat menu button (owner, 2026-12-14: no
## debug keys) that steps through letting it change by itself,
## then holding each weather in turn (clear, rain, fog: the order of the
## weather settings). A held weather fades in as usual. A line under the clock
## shows the weather and whether it's held. Weather time runs at the day/night
## clock's speed (the TimeOfDay mechanic's speed button), so x60 shows it
## changing too.
##
## Changes go through the Sky replicator (context.sky), so in multiplayer
## they're the host's to make, and the label shows the host's weather.

## Under the TimeOfDay clock, on the UI layer.
const LABEL_LAYER: int = 2
const LABEL_MARGIN := Vector2(12.0, 30.0)
## The cheat menu section and button (localization keys).
const SECTION_KEY: StringName = &"gym.cheat.section.weather"
const CHEAT_KEY: StringName = &"gym.cheat.next_weather"
const AUTO_KEY: StringName = &"gym.weather.auto"
const HELD_KEY: StringName = &"gym.weather.held"

var _label: Label
## Whether the label shows the weather as held, so a release (which doesn't
## start a new weather) still updates it.
var _shown_held: bool = false


func setup(new_context: GymContext) -> void:
	super(new_context)
	var layer := CanvasLayer.new()
	layer.name = "WeatherLayer"
	layer.layer = LABEL_LAYER
	add_child(layer)
	_label = UiStyle.make_label("", UiStyle.COLOR_TEXT)
	_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.offset_right = -LABEL_MARGIN.x
	_label.offset_top = LABEL_MARGIN.y
	layer.add_child(_label)
	context.weather.weather_started.connect(_on_weather_started)
	_update_label()


func add_cheats(menu: CheatMenu) -> void:
	menu.add_button(SECTION_KEY, CHEAT_KEY, _next_weather)


func _process(_delta: float) -> void:
	# Keep weather time in step with the day/night clock's debug speed.
	context.weather.speed = context.day_night.speed
	if context.weather.is_held != _shown_held:
		_update_label()


func _next_weather() -> void:
	var weather := context.weather
	if weather.settings == null:
		return
	# Changing by itself -> the first weather, held -> the next ... -> the last
	# -> changing by itself again.
	var weathers := weather.settings.weathers
	var next: int = weathers.find(weather.get_current()) + 1 if weather.is_held else 0
	context.sky.request_weather(weathers[next].id if next < weathers.size() else &"")
	_update_label()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _label != null:
		_update_label()


func _on_weather_started(_weather: WeatherData) -> void:
	_update_label()


## Shows "Weather: Rain (held)" or "(changes by itself)" in the player's
## language.
func _update_label() -> void:
	var current := context.weather.get_current()
	if current == null:
		_label.text = ""
		return
	_shown_held = context.weather.is_held
	var key: StringName = HELD_KEY if _shown_held else AUTO_KEY
	_label.text = LocalizationDB.localize_format(key, {
		"weather": LocalizationDB.localize(current.name_key),
	})
