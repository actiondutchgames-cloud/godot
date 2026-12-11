class_name SafeArea
extends Control
## Keeps UI inside the game's base 16:9 area (1280×720, from the project's
## viewport size). The window stretches with "canvas_items" / "expand", so a
## bigger window scales everything up, and a wider or taller one adds space at
## the edges. Put HUD elements anchored to the screen's edges under a
## SafeArea so they stay in the centred base area instead of drifting to the
## far edges of an ultrawide screen.

const SETTING_WIDTH: String = "display/window/size/viewport_width"
const SETTING_HEIGHT: String = "display/window/size/viewport_height"


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_fit)
	_fit()


## Returns the base resolution the UI is laid out for.
static func get_base_size() -> Vector2:
	return Vector2(
			ProjectSettings.get_setting(SETTING_WIDTH),
			ProjectSettings.get_setting(SETTING_HEIGHT))


## Sizes and centres itself on the base area within the visible screen.
func _fit() -> void:
	var visible_rect := get_viewport().get_visible_rect()
	var area_size := get_base_size().min(visible_rect.size)
	set_anchors_preset(PRESET_TOP_LEFT)
	position = (visible_rect.position + (visible_rect.size - area_size) * 0.5).round()
	size = area_size
