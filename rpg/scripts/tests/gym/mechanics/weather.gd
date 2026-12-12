extends GymMechanic
## Debug control for the weather: J steps through letting it change by itself,
## then holding each weather in turn (clear, rain, fog: the order of the
## weather settings). A held weather fades in as usual. A line under the clock
## shows the weather and whether it's held. Weather time runs at the day/night
## clock's speed (the TimeOfDay mechanic's N), so x60 shows it changing too.

## _index when the weather changes by itself.
const AUTO_INDEX: int = -1
## Under the TimeOfDay clock, on the UI layer.
const LABEL_LAYER: int = 2
const LABEL_MARGIN := Vector2(12.0, 30.0)
const AUTO_KEY: StringName = &"gym.weather.auto"
const HELD_KEY: StringName = &"gym.weather.held"

## -1: changes by itself; otherwise the index of the held weather.
var _index: int = AUTO_INDEX
var _label: Label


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


func get_help() -> String:
	return LocalizationDB.localize(&"gym.help.weather")


func _process(_delta: float) -> void:
	# Keep weather time in step with the day/night clock's debug speed.
	context.weather.speed = context.day_night.speed


func _unhandled_input(event: InputEvent) -> void:
	if _get_pressed_key(event) != KEY_J:
		return
	var weather := context.weather
	if weather.settings == null:
		return
	var weathers := weather.settings.weathers
	_index += 1
	if _index >= weathers.size():
		_index = AUTO_INDEX
	if _index == AUTO_INDEX:
		weather.release()
	else:
		weather.set_weather(weathers[_index].id, true)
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
	var key: StringName = AUTO_KEY if _index == AUTO_INDEX else HELD_KEY
	_label.text = LocalizationDB.localize_format(key, {
		"weather": LocalizationDB.localize(current.name_key),
	})
