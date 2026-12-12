class_name ScreenGrade
extends CanvasLayer
## Colour-grades the world by the time of day and the weather: a full-screen
## shader that draws the weather's fog and rain, then tints, lifts and
## (de)saturates everything drawn on the layers below this one. The look is a
## DayNightCycle's grade with a WeatherCycle's look on top. UI on higher
## layers isn't graded, so keep this layer under the UI (the Gym's UI is
## layer 2). See Documentation/DayNight.md and Weather.md.

const SHADER: Shader = preload("res://assets/shaders/screen_grade.gdshader")

## The clock the grade follows.
@export var cycle: DayNightCycle
## The weather drawn over it. Optional: none keeps clear weather.
@export var weather: WeatherCycle

var _material := ShaderMaterial.new()
## A clear look, used when there's no weather.
var _clear := WeatherData.new()


func _ready() -> void:
	_material.shader = SHADER
	var screen := ColorRect.new()
	screen.name = "Screen"
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.material = _material
	add_child(screen)
	if cycle == null:
		push_warning("ScreenGrade: no cycle set; the screen stays as drawn.")
		return
	cycle.changed.connect(_refresh)
	if weather != null:
		weather.changed.connect(_refresh)
	_refresh()


## While there's fog or rain, keeps them fixed to the world as the camera
## moves (they're drawn in screen space).
func _process(_delta: float) -> void:
	var view := get_viewport().get_canvas_transform()
	_material.set_shader_parameter(&"canvas_origin", view.origin)
	_material.set_shader_parameter(&"pixel_scale", view.x.x)


func _refresh() -> void:
	var grade := cycle.get_grade()
	var look: WeatherData = weather.get_state() if weather != null else _clear
	_material.set_shader_parameter(&"tint", grade.tint * look.tint)
	_material.set_shader_parameter(&"glow", grade.glow * look.glow_scale)
	_material.set_shader_parameter(&"saturation", grade.saturation * look.saturation)
	_material.set_shader_parameter(&"sun_direction", cycle.get_sun_direction())
	_material.set_shader_parameter(&"fog_color", look.fog_color)
	_material.set_shader_parameter(&"fog_density", look.fog_density)
	_material.set_shader_parameter(&"rain_amount", look.rain_amount)
	_material.set_shader_parameter(&"rain_color", look.rain_color)
	set_process(look.fog_density > 0.0 or look.rain_amount > 0.0)
