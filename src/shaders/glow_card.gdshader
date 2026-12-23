shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled;
#include "res://src/shaders/common.gdshaderinc"

// Light you can see in the air: beams and halos. COLOR is the light, UV.y runs
// from the lamp to where the beam gives out.
uniform bool halo = false;
varying float dist;

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (halo) {
		// NORMAL carries nothing useful on a halo, UV holds its corner.
		view.xy += (UV * 2.0 - 1.0) * COLOR.a * 6.0;
	}
	dist = -view.z;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	float a;
	if (halo) {
		float r = length(UV * 2.0 - 1.0);
		a = pow(max(1.0 - r, 0.0), 2.2);
	} else {
		float side = 1.0 - abs(UV.x * 2.0 - 1.0);
		a = side * side * (1.0 - UV.y) * (1.0 - UV.y) * COLOR.a;
	}
	ALBEDO = COLOR.rgb * a * (1.0 - fog_amount(dist * 0.6));
}
