shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_mix;
#include "res://src/shaders/common.gdshaderinc"

// Painted mountain strip, wrapped round the horizon.
uniform sampler2D tex : filter_linear, repeat_enable;

void vertex() {
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX + CAMERA_POSITION_WORLD, 1.0);
	POSITION.z = -POSITION.w * 0.9998;
}

void fragment() {
	vec4 c = tex3(tex, vec2(UV.x, clamp(UV.y, 0.016, 0.984)));
	ALBEDO = c.rgb;
	ALPHA = smoothstep(0.15, 0.85, c.a) * (1.0 - smoothstep(0.90, 0.99, UV.y));
}
