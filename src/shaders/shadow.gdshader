shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never, cull_disabled;
#include "res://src/shaders/common.gdshaderinc"

uniform sampler2D puff : filter_linear;
uniform float strength = 0.6;

void vertex() {
	vec4 view = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	view.xyz *= 1.0 - min(0.25 / max(-view.z, 0.5), 0.09);
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	ALBEDO = shade_color * vec3(0.45, 0.50, 0.68);
	ALPHA = texture(puff, UV).r * strength;
}
