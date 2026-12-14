// The red edge of the screen while the player is in combat (CombatVignette,
// Documentation/Combat.md): see-through in the middle, fading to color toward
// the edges and corners. strength fades the whole thing in and out.
shader_type canvas_item;
render_mode unshaded;

uniform vec3 color : source_color = vec3(0.75, 0.05, 0.05);
// 0 hidden, 1 fully shown.
uniform float strength : hint_range(0.0, 1.0) = 0.0;
// Most opacity, at the very corners.
uniform float max_alpha : hint_range(0.0, 1.0) = 0.35;
// Where the red starts and where it's strongest, from the middle (0) to a
// corner (1).
uniform float inner : hint_range(0.0, 1.0) = 0.6;
uniform float outer : hint_range(0.0, 1.5) = 1.0;

void fragment() {
	// 0 in the middle, 1 at a corner, round on any screen shape.
	float distance_out = length(UV - 0.5) / length(vec2(0.5));
	float amount = smoothstep(inner, outer, distance_out);
	COLOR = vec4(color, amount * max_alpha * strength);
}
