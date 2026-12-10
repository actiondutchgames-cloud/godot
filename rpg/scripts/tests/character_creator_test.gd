extends Control
## Test scene for character customization: cycle through every option and see
## the baked sprite update. Not the final player-facing creator screen.

## Each row: [label, CharacterAppearance property, CharacterOptions list property].
const ROWS: Array[Array] = [
	["Hair", &"hair", &"hair_styles"],
	["Hair colour", &"hair_color", &"hair_colors"],
	["Eyes", &"eyes", &"eye_styles"],
	["Skin", &"skin", &"skin_tones"],
	["Top", &"top", &"tops"],
	["Top colour", &"top_color", &"cloth_colors"],
	["Bottoms", &"bottoms", &"bottoms"],
	["Bottoms colour", &"bottoms_color", &"cloth_colors"],
	["Footwear", &"footwear", &"footwear"],
	["Footwear colour", &"footwear_color", &"leather_colors"],
]
## Colour rows and the part they colour: [part property, part list property].
## A colour row is disabled when its part has uses_palette = false.
const COLOR_FOR_PART: Dictionary[StringName, Array] = {
	&"hair_color": [&"hair", &"hair_styles"],
	&"top_color": [&"top", &"tops"],
	&"bottoms_color": [&"bottoms", &"bottoms"],
	&"footwear_color": [&"footwear", &"footwear"],
}
const PREVIEW_SCALE: int = 8

@export var options: CharacterOptions
@export var default_appearance: CharacterAppearance

var _appearance: CharacterAppearance
var _value_labels: Dictionary[StringName, Label] = {}
var _row_buttons: Dictionary[StringName, Array] = {}
var _preview: TextureRect


func _ready() -> void:
	_appearance = default_appearance.duplicate()
	_build_ui()
	_refresh()


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)

	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 32)
	margin.add_child(layout)

	_preview = TextureRect.new()
	_preview.custom_minimum_size = Vector2(CharacterSpriteBaker.SIZE * PREVIEW_SCALE, CharacterSpriteBaker.SIZE * PREVIEW_SCALE)
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	layout.add_child(_preview)

	var rows := GridContainer.new()
	rows.columns = 4
	layout.add_child(rows)
	for row: Array in ROWS:
		var property: StringName = row[1]
		var label := Label.new()
		label.text = row[0]
		rows.add_child(label)
		var previous := _make_button("<", _step.bind(property, row[2], -1))
		rows.add_child(previous)
		var value := Label.new()
		value.custom_minimum_size.x = 120
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(value)
		_value_labels[property] = value
		var next := _make_button(">", _step.bind(property, row[2], 1))
		rows.add_child(next)
		_row_buttons[property] = [previous, next]

	rows.add_child(_make_button("Random", _randomize))


func _make_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(on_pressed)
	return button


func _step(property: StringName, list_property: StringName, direction: int) -> void:
	var list: Array = options.get(list_property)
	if list.is_empty():
		return
	var index: int = _index_of(list, _appearance.get(property))
	_appearance.set(property, list[wrapi(index + direction, 0, list.size())].id)
	_refresh()


func _randomize() -> void:
	for row: Array in ROWS:
		var list: Array = options.get(row[2])
		if not list.is_empty():
			_appearance.set(row[1], list.pick_random().id)
	_refresh()


func _index_of(list: Array, option_id: StringName) -> int:
	for i: int in list.size():
		if list[i].id == option_id:
			return i
	return 0


## True if the colour row is usable, i.e. its part takes a colour.
func _is_color_enabled(color_property: StringName) -> bool:
	if not COLOR_FOR_PART.has(color_property):
		return true
	var part_info: Array = COLOR_FOR_PART[color_property]
	var part: AppearancePart = CharacterOptions.find_part(options.get(part_info[1]), _appearance.get(part_info[0]))
	return part == null or part.uses_palette


func _refresh() -> void:
	_preview.texture = CharacterSpriteBaker.bake(_appearance, options)
	for row: Array in ROWS:
		var property: StringName = row[1]
		var list: Array = options.get(row[2])
		var enabled: bool = _is_color_enabled(property)
		for button: Button in _row_buttons[property]:
			button.disabled = not enabled
		if not enabled or list.is_empty():
			_value_labels[property].text = "-"
		else:
			_value_labels[property].text = list[_index_of(list, _appearance.get(property))].display_name
