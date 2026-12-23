shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never, cull_disabled;
#include "res://src/shaders/common.gdshaderinc"

// Each puff is written once when born. Its whole flight is computed here:
// instance origin = birthplace, basis x = velocity, basis y = (size, gravity, drag).
// INSTANCE_CUSTOM = (birth time, life, seed, opacity).
uniform sampler2D puff : filter_linear;

varying float alpha;
varying vec3 tint;

void vertex() {
	vec3 born = MODEL_MATRIX[3].xyz;
	vec3 v = MODEL_MATRIX[0].xyz;
	vec3 k = MODEL_MATRIX[1].xyz;
	float age = fx_time - INSTANCE_CUSTOM.x;
	float t = age / INSTANCE_CUSTOM.y;
	float drag = max(k.z, 0.01);
	vec3 p = born + v * (1.0 - exp(-drag * age)) / drag - vec3(0.0, 0.5 * k.y * age * age, 0.0);
	float alive = step(0.0, age) * step(t, 1.0);
	float size = k.x * (0.55 + 1.6 * t) * alive;
	float a = INSTANCE_CUSTOM.z * 6.283;
	vec2 c = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
	vec4 view = VIEW_MATRIX * vec4(p, 1.0);
	view.xy += c;
	POSITION = PROJECTION_MATRIX * view;
	alpha = INSTANCE_CUSTOM.w * (1.0 - t) * alive * smoothstep(0.3, 1.6, -view.z);
	tint = mix(shade_color + sun_color * 0.95, fog_color, fog_amount(-view.z));
}

void fragment() {
	ALBEDO = tint;
	ALPHA = texture(puff, UV).r * alpha;
}
