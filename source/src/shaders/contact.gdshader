shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mul, depth_draw_never;
#include "res://src/shaders/common.gdshaderinc"

// The soft dark patch where something meets the snow. COLOR.a is how dark.
varying float dark;

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// Drawn a little nearer than it is, along the line of sight, so that it
	// lands on the snow it was laid on and never sinks into it.
	view.xyz *= 1.0 - clamp(0.5 / -view.z, 0.0, 0.03);
	POSITION = PROJECTION_MATRIX * view;
	dark = COLOR.a * (1.0 - fog_amount(-view.z)) * (1.0 - smoothstep(70.0, 110.0, -view.z));
}

void fragment() {
	ALBEDO = mix(vec3(1.0), vec3(0.34, 0.40, 0.54), dark);
}
