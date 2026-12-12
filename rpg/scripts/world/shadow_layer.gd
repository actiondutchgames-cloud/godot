class_name ShadowLayer
extends CanvasGroup
## Draws the shadows that trees, cliffs and buildings cast on the ground, for a
## light that moves (the sun and moon of a DayNightCycle).
##
## Each thing that casts one adds a ShadowCaster. Every shadow is drawn into
## this one group and shown as one (assets/shaders/world_shadow.gdshader), so
## overlapping shadows don't get darker. Put it on the floor: over the ground,
## under everything that stands. Character shadows are separate (GroundShadow)
## and don't move with the light. See Documentation/DayNight.md.

const SHADER: Shader = preload("res://assets/shaders/world_shadow.gdshader")
const CONTACT_SHADER: Shader = preload("res://assets/shaders/shadow_contact.gdshader")
## The shapes are only redrawn once the light has moved this much (per pixel of
## height): under a pixel at the top of a tall tree. The sun moves slowly, so
## this keeps them from being redrawn every frame.
const REDRAW_STEP: float = 0.01

var _casters: Array[ShadowCaster] = []
var _material := ShaderMaterial.new()
## For art that stands over the shadows but should look shaded like the ground
## (get_contact_material()).
var _contact_material := ShaderMaterial.new()
## Draws the shapes; the group itself draws them as one.
var _shapes := Node2D.new()
## The light the shapes were last drawn for.
var _drawn_offset := Vector2.ZERO
var _drawn_across := Vector2.RIGHT


func _init() -> void:
	_material.shader = SHADER
	material = _material
	_contact_material.shader = CONTACT_SHADER
	_shapes.name = "Shapes"
	add_child(_shapes)
	_shapes.draw.connect(_on_shapes_draw)


## Adds something that casts a shadow.
func add_caster(caster: ShadowCaster) -> void:
	_casters.append(caster)
	_shapes.queue_redraw()


## Sets the light: offset is where a shadow falls per pixel of height
## (DayNightCycle.get_shadow_offset()), across the ground direction square to
## it (get_shadow_across()), strength how dark shadows are (0-1), color the
## colour they darken toward.
func set_light(offset: Vector2, across: Vector2, strength: float, color: Color) -> void:
	for shared: ShaderMaterial in [_material, _contact_material]:
		shared.set_shader_parameter(&"strength", strength)
		shared.set_shader_parameter(&"shadow_color", color)
	visible = strength > 0.0
	if offset.distance_to(_drawn_offset) < REDRAW_STEP:
		return
	_drawn_offset = offset
	_drawn_across = across
	_shapes.queue_redraw()


## Returns a material that darkens a shape like the ground in shadow, kept in
## step with set_light(). For bits of standing art that belong to the ground,
## like the grassy foot of a cliff, which draw over the shadows. Shared:
## don't change it.
func get_contact_material() -> ShaderMaterial:
	return _contact_material


func _on_shapes_draw() -> void:
	for caster: ShadowCaster in _casters:
		caster.draw_shadow(_shapes, _drawn_offset, _drawn_across)
