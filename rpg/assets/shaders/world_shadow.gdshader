// The world's cast shadows (ShadowLayer, a CanvasGroup): every shadow shape is
// drawn into the group, and this draws the group as one, in the shadow colour
// at the current strength. So where two shadows overlap the ground gets no
// darker, and the shapes' own colours don't matter, only where they cover.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec3 shadow_color : source_color = vec3(0.137, 0.137, 0.239);
// 0 = no shadow, 1 = solid shadow colour.
uniform float strength : hint_range(0.0, 1.0) = 0.3;

void fragment() {
	float coverage = step(0.5, textureLod(screen_texture, SCREEN_UV, 0.0).a);
	// COLOR comes in as the group's modulate (InteriorView darkens with it).
	COLOR *= vec4(shadow_color, coverage * strength);
}
