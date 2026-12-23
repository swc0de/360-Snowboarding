shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never, cull_disabled;
#include "res://src/shaders/common.gdshaderinc"

// A pressed groove: dark on one wall, lit on the other. INSTANCE_CUSTOM.x = depth.
varying float fogged;
varying float depth_a;

void vertex() {
	vec4 view = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	fogged = fog_amount(length(view.xyz));
	// Nudged towards the eye so it never fights the snow it lies on.
	view.xyz *= 1.0 - min(0.12 / max(-view.z, 0.5), 0.05);
	POSITION = PROJECTION_MATRIX * view;
	depth_a = INSTANCE_CUSTOM.x;
}

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float groove = 1.0 - smoothstep(0.55, 0.85, x);
	float lip = smoothstep(0.6, 0.8, x) * (1.0 - smoothstep(0.85, 1.0, x));
	vec3 c = mix(shade_color * vec3(0.80, 0.86, 0.96), vec3(1.0, 0.98, 0.95), lip);
	ALBEDO = mix(c, fog_color, fogged);
	ALPHA = (groove * 0.62 + lip * 0.38) * depth_a * (1.0 - fogged);
}
