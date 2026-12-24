shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, cull_disabled, depth_draw_never;
#include "res://src/shaders/common.gdshaderinc"

// Flames on a card, worked out on a coarse grid at 14 frames a second so they
// look like a small looping sprite.
uniform float shift = 0.0;

float cell(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell(i), cell(i + vec2(1.0, 0.0)), f.x), mix(cell(i + vec2(0.0, 1.0)), cell(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 g = (floor(UV * vec2(40.0, 44.0)) + 0.5) / vec2(40.0, 44.0);
	float t = floor(fx_time * 14.0) / 14.0 + shift;
	float up = 1.0 - g.y;
	float n = soft(vec2(g.x * 5.0 + shift, g.y * 4.0 + t * 2.6)) * 0.65 + soft(vec2(g.x * 11.0, g.y * 8.0 + t * 4.4)) * 0.35;
	float side = abs(g.x - 0.5) * 2.0;
	float heat = n * 1.5 + 0.35 - up * 1.25 - side * side * 0.9;
	heat = floor(clamp(heat, 0.0, 1.0) * 6.0) / 6.0;
	vec3 c = mix(vec3(0.75, 0.10, 0.0), vec3(1.0, 0.55, 0.08), smoothstep(0.1, 0.5, heat));
	c = mix(c, vec3(1.0, 0.95, 0.60), smoothstep(0.5, 0.9, heat));
	ALBEDO = c * smoothstep(0.0, 0.25, heat);
}
