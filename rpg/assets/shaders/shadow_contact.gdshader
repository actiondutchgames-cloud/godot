// Darkens a shape like the ground in shadow (ShadowLayer.get_contact_material()):
// for bits of standing art that belong to the ground, like a cliff's grassy
// foot, which draw over the floor's shadows. Kept in step with the cast
// shadows' colour and strength.
shader_type canvas_item;
render_mode unshaded;

uniform vec3 shadow_color : source_color = vec3(0.137, 0.137, 0.239);
uniform float strength : hint_range(0.0, 1.0) = 0.3;

void fragment() {
	// COLOR comes in as the shape's colour and modulate (InteriorView darkens with it).
	COLOR *= vec4(shadow_color, strength);
}
