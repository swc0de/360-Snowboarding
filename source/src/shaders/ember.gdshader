shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://src/shaders/common.gdshaderinc"

// Smouldering wood: the painted cracks pulse slowly, out of step with each other.
uniform sampler2D tex : filter_linear_mipmap, repeat_enable;
varying float dist;

void vertex() {
	dist = distance(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	vec3 c = tex3(tex, UV).rgb;
	float heat = 0.82 + 0.18 * sin(fx_time * 2.6 + UV.y * 9.0) + 0.07 * sin(fx_time * 11.0 + UV.x * 5.0);
	// Firelight carries through the mist further than anything else.
	ALBEDO = mix(c * heat, fog_color, fog_amount(dist * 0.55));
}
