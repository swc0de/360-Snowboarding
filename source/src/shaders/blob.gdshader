shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mul, depth_draw_never;

// A soft dark patch under anything standing on the boards. COLOR.r is how dark.
uniform float dark = 0.62;

void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = vec3(1.0 - dark * COLOR.r * smoothstep(0.0, 0.7, d));
}
