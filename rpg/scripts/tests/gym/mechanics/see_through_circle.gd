extends GymMechanic
## Shows the player through walls: a small circle with soft edges around the
## player, where walls that are in front of the player and higher than the
## ground they stand on turn see-through. X turns it on and off. It stays off
## while the player is in a building or its doorway.
##
## Works through GymMap.set_wall_materials(): wall shapes get this mechanic's
## shader, with one material per block height so the shader knows how high
## each wall is ("wall_level").

const SHADER_CODE: String = """
shader_type canvas_item;

// Set by SeeThroughCircle every frame, in map space.
uniform vec2 focus_position;
uniform float focus_sort_y;
uniform float focus_elevation;
uniform float radius = 20.0;
uniform float softness = 10.0;
uniform float see_through_alpha = 0.2;
uniform bool is_enabled = true;
// Height of the block the shape belongs to (one material per height).
uniform float wall_level = 0.0;

varying vec2 map_position;
varying float sort_y;

void vertex() {
	map_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	// Each wall piece sits at its sort point, the same way the player does.
	sort_y = MODEL_MATRIX[3].y;
}

void fragment() {
	bool is_in_front = sort_y > focus_sort_y && wall_level > focus_elevation + 0.01;
	if (is_enabled && is_in_front) {
		float distance_out = distance(map_position, focus_position);
		float fade = smoothstep(radius - softness, radius, distance_out);
		COLOR.a *= mix(see_through_alpha, 1.0, fade);
	}
}
"""

## Radius of the circle around the player's sprite, in pixels (map space).
@export var radius: float = 20.0
## Width of the soft edge, in pixels, inside the radius.
@export var softness: float = 10.0
## How visible walls are in the middle of the circle: 0 = fully see-through.
@export_range(0.0, 1.0, 0.05) var see_through_alpha: float = 0.2
@export var is_on_at_start: bool = true

var _is_enabled: bool = true
var _shader: Shader
## Block height -> its material. Made as the map asks for them.
var _materials: Dictionary[int, ShaderMaterial] = {}


func _process(_delta: float) -> void:
	if context == null:
		return
	var player := context.player
	# Never inside a building or its doorway: there the walls and roof are
	# meant to hide the player (going in), or are hidden (inside).
	var is_shown: bool = _is_enabled and not context.map.is_part_of_building(player.cell)
	for material: ShaderMaterial in _materials.values():
		material.set_shader_parameter(&"focus_position", player.sprite.global_position)
		material.set_shader_parameter(&"focus_sort_y", player.global_position.y)
		material.set_shader_parameter(&"focus_elevation", player.elevation)
		material.set_shader_parameter(&"is_enabled", is_shown)


func _unhandled_input(event: InputEvent) -> void:
	if context == null or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.physical_keycode == KEY_X:
		_is_enabled = not _is_enabled


func setup(new_context: GymContext) -> void:
	super(new_context)
	_is_enabled = is_on_at_start
	_shader = Shader.new()
	_shader.code = SHADER_CODE
	context.map.set_wall_materials(_get_material)


func get_help() -> String:
	return "X: see-through circle"


func _get_material(level: int) -> Material:
	if not _materials.has(level):
		var material := ShaderMaterial.new()
		material.shader = _shader
		material.set_shader_parameter(&"wall_level", float(level))
		material.set_shader_parameter(&"radius", radius)
		material.set_shader_parameter(&"softness", softness)
		material.set_shader_parameter(&"see_through_alpha", see_through_alpha)
		_materials[level] = material
	return _materials[level]
