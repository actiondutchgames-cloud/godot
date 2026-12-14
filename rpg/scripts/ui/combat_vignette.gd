class_name CombatVignette
extends ColorRect
## A small red vignette over the screen while the player is in combat, fading
## in when it engages and out when combat ends (owner, 2026-12-14: "add a small
## red vignette to the screen when in the combat state, and remove it when
## combat ends").
##
## Fills its parent (a CanvasLayer under the HUD) and draws with
## combat_vignette.gdshader. Follows the local player's CombatComponent: only
## shown on this player's screen, nothing is sent over the network.
## Documentation/Combat.md.

const SHADER: Shader = preload("res://assets/shaders/combat_vignette.gdshader")
const STRENGTH_PARAMETER: StringName = &"strength"

## The player's combat state.
@export var combat: CombatComponent
## Seconds to fade fully in or out. TODO: placeholder (owner to tune).
@export var fade_seconds: float = 0.4

var _strength: float = 0.0
var _goal: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader_material := ShaderMaterial.new()
	shader_material.shader = SHADER
	material = shader_material
	_apply()
	set_process(false)
	if combat == null:
		push_warning("CombatVignette: no combat set, doing nothing.")
		return
	combat.engaged_changed.connect(_on_combat_engaged_changed)
	_on_combat_engaged_changed(combat.is_engaged())


## Fades toward the goal; stops once there.
func _process(delta: float) -> void:
	_strength = move_toward(_strength, _goal, delta / maxf(fade_seconds, 0.01))
	_apply()
	if is_equal_approx(_strength, _goal):
		set_process(false)


func _apply() -> void:
	visible = _strength > 0.0
	(material as ShaderMaterial).set_shader_parameter(STRENGTH_PARAMETER, _strength)


func _on_combat_engaged_changed(is_engaged: bool) -> void:
	_goal = 1.0 if is_engaged else 0.0
	set_process(not is_equal_approx(_strength, _goal))
