shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled;
#include "res://src/shaders/common.gdshaderinc"

varying float glow;

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	float n = fract(sin(dot(home.xz, vec2(12.99, 78.23))) * 43758.5);
	float t = fract(fx_time * (0.10 + 0.10 * n) + n * 7.0);
	vec3 at = home + vec3(sin(fx_time * 1.7 + n * 40.0) * 1.6 * t, t * 20.0, cos(fx_time * 1.3 + n * 30.0) * 1.6 * t);
	vec4 view = VIEW_MATRIX * vec4(at, 1.0);
	view.xy += VERTEX.xy * mix(0.16, 0.05, t);
	POSITION = PROJECTION_MATRIX * view;
	glow = (1.0 - t) * smoothstep(0.0, 0.08, t) * (1.0 - fog_amount(-view.z));
}

void fragment() {
	ALBEDO = vec3(1.0, 0.52, 0.14) * glow;
}
