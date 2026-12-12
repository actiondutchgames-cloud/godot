// The day/night and weather look (ScreenGrade, Documentation/DayNight.md and
// Weather.md): reads what's on screen, draws the weather's fog and rain over
// it, then (de)saturates it, multiplies it by the tint and lifts it with the
// glow, strongest on the side of the screen the sun is on. Fog and rain are
// drawn before the grade, so they turn blue at night like everything else.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
// Multiplies every colour: white leaves the picture as drawn.
uniform vec3 tint : source_color = vec3(1.0);
// Light screen-blended on top: lifts the darks the most. Black adds nothing.
uniform vec3 glow : source_color = vec3(0.0);
// 1 keeps colours, below 1 washes them toward grey, above 1 makes them richer.
uniform float saturation = 1.0;
// From the middle of the screen toward the sun: (-1, 0) left, (0, -1) up.
uniform vec2 sun_direction = vec2(0.0, -1.0);
// How much weaker the glow is on the far side of the screen from the sun
// (0 = the same everywhere).
uniform float glow_falloff : hint_range(0.0, 1.0) = 0.6;

// Weather. canvas_origin and pixel_scale place the world on screen (the
// viewport's canvas transform), so fog and rain stay fixed to the world and
// line up with its pixels.
uniform vec2 canvas_origin = vec2(0.0);
uniform float pixel_scale = 1.0;
uniform vec3 fog_color : source_color = vec3(0.85, 0.87, 0.9);
uniform float fog_density : hint_range(0.0, 1.0) = 0.0;
// Size of the fog's billows, in world pixels, and how fast they drift
// (world pixels per second).
uniform float fog_scale = 64.0;
uniform vec2 fog_drift = vec2(6.0, 1.5);
uniform float rain_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rain_color : source_color = vec4(0.75, 0.82, 0.92, 0.55);
// How fast drops fall (world pixels per second), how far they lean sideways
// per pixel of fall, and how long a streak is (world pixels).
uniform float rain_speed = 260.0;
uniform float rain_slant = 0.25;
uniform float rain_length = 6.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(cell);
	float b = hash(cell + vec2(1.0, 0.0));
	float c = hash(cell + vec2(0.0, 1.0));
	float d = hash(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Soft billows from 0 to 1: three layers of noise.
float fog_billows(vec2 world) {
	vec2 p = world / fog_scale;
	return value_noise(p) * 0.55 + value_noise(p * 2.1 + 7.3) * 0.3 + value_noise(p * 4.3 - 3.1) * 0.15;
}

// 1 on a rain streak, 0 elsewhere. One possible drop per 3-pixel column.
float rain_mask(vec2 world) {
	vec2 p = world;
	p.x += p.y * rain_slant;
	float column = floor(p.x / 3.0);
	if (mod(p.x, 3.0) >= 1.0) {
		return 0.0;
	}
	// Separate random values per column for the gap between drops, their speed
	// and where they start, so no row of drops lines up across columns.
	float period = 40.0 + hash(vec2(column, 1.7)) * 40.0;
	float speed = rain_speed * (0.85 + 0.3 * hash(vec2(column, 4.1)));
	float fall = p.y - TIME * speed + hash(vec2(column, 8.9)) * 400.0;
	float along = mod(fall, period);
	// Fewer columns carry drops in light rain.
	float has_drop = step(hash(vec2(column, floor(fall / period))), rain_amount * 0.6);
	return has_drop * step(along, rain_length);
}

void fragment() {
	vec3 color = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	if (fog_density > 0.0 || rain_amount > 0.0) {
		// This pixel's world position, snapped to world pixels.
		vec2 screen_pixel = SCREEN_UV / SCREEN_PIXEL_SIZE;
		vec2 world = floor((screen_pixel - canvas_origin) / pixel_scale);
		if (fog_density > 0.0) {
			float billows = fog_billows(world - fog_drift * TIME);
			color = mix(color, fog_color, clamp(fog_density * (0.55 + 0.75 * billows), 0.0, 1.0));
		}
		if (rain_amount > 0.0) {
			color = mix(color, rain_color.rgb, rain_mask(world) * rain_color.a);
		}
	}
	float luma = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(vec3(luma), color, saturation) * tint;
	// The sun sits just past the edge of the screen in its direction.
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 sun_uv = vec2(0.5) + sun_direction * 0.75;
	float distance_to_sun = length((SCREEN_UV - sun_uv) * aspect);
	float reach = 1.0 - glow_falloff * clamp(distance_to_sun / (1.5 * aspect.x), 0.0, 1.0);
	color = 1.0 - (1.0 - color) * (1.0 - glow * reach);
	COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
}
