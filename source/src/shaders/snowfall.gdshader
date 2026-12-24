shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never, cull_disabled;
#include "res://src/shaders/common.gdshaderinc"

// Flakes live in a box that wraps around whichever camera is drawing.
uniform sampler2D puff : filter_linear;
uniform vec3 box = vec3(26.0, 16.0, 26.0);
uniform vec3 wind = vec3(0.8, -1.7, 0.4);
uniform float flake = 1.0;
uniform vec3 eye_velocity = vec3(0.0);

varying float alpha;

void vertex() {
	vec3 seed = MODEL_MATRIX[3].xyz;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 p = seed * box + wind * fx_time;
	p.x += sin(fx_time * 1.3 + seed.y * 40.0) * 0.4;
	p = mod(p - eye, box) - box * 0.5;
	vec4 view = VIEW_MATRIX * vec4(p + eye, 1.0);
	// Streak along the apparent motion, so speed is visible in the air itself.
	vec3 rel = (VIEW_MATRIX * vec4(wind - eye_velocity, 0.0)).xyz * 0.011;
	float size = (0.022 + 0.022 * seed.x) * flake;
	view.xyz += rel * VERTEX.y;
	view.xy += VERTEX.xy * size;
	POSITION = PROJECTION_MATRIX * view;
	float d = length(p);
	alpha = smoothstep(1.0, 3.0, d) * (1.0 - smoothstep(9.0, 13.0, d));
}

void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = texture(puff, UV).r * alpha * 0.85;
}
