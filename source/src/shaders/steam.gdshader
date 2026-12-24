shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never, cull_disabled;
#include "res://src/shaders/common.gdshaderinc"

// Steam: a few big soft puffs that rise from where each instance stands, spread
// and thin out. COLOR of the instance is (how high it rises, how big it gets,
// how thick it is, where in its rise it starts).
uniform sampler2D puff : filter_linear;
uniform vec3 drift = vec3(0.6, 0.0, 0.25);
uniform vec3 tint = vec3(0.78, 0.78, 0.80);

varying float alpha;
varying vec2 at;
varying float up;

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	float n = fract(sin(dot(home.xz, vec2(12.99, 78.23)) + COLOR.a * 17.0) * 43758.5);
	float high = COLOR.r * 40.0;
	float t = fract(fx_time * (0.9 + 0.5 * n) / (2.0 + high * 0.35) + COLOR.a);
	vec3 p = home + vec3(0.0, high * (1.0 - (1.0 - t) * (1.0 - t)), 0.0) + drift * high * t * t * (0.7 + 0.6 * n);
	float size = COLOR.g * 10.0 * (0.25 + 0.75 * sqrt(t));
	float turn = n * 6.28 + t * (n - 0.5) * 2.0;
	vec4 view = VIEW_MATRIX * vec4(p, 1.0);
	view.xy += mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * size;
	POSITION = PROJECTION_MATRIX * view;
	at = UV;
	up = t;
	// Never a wall in the rider's face.
	alpha = COLOR.b * smoothstep(0.0, 0.10, t) * (1.0 - t) * smoothstep(3.0, 12.0, -view.z) * (1.0 - fog_amount(-view.z * 0.8));
}

void fragment() {
	float v = texture(puff, at).r;
	ALBEDO = mix(tint, fog_color, up * 0.4) * (0.82 + 0.22 * v);
	ALPHA = v * alpha;
}
