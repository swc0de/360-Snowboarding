shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://src/shaders/common.gdshaderinc"

// The best run so far: a stippled rider made of frost.
uniform sampler2D tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float glow = 0.0;
uniform float fill = 0.0;

varying float rim;
varying float dist;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - w;
	dist = length(to_eye);
	rim = 1.0 - max(dot(normalize(MODEL_NORMAL_MATRIX * NORMAL), to_eye / dist), 0.0);
}

void fragment() {
	// Thins out as it comes close, so it never hides the way ahead.
	ivec2 p = ivec2(FRAGCOORD.xy) % 2;
	float step_at = float(p.x ^ p.y) * 0.5 + float(p.y) * 0.25 + 0.125;
	if (step_at > clamp((dist - 2.0) / 7.0, 0.15, 0.62)) discard;
	float v = dot(tex3(tex, UV).rgb * COLOR.rgb, vec3(0.33));
	ALBEDO = mix(vec3(0.20, 0.44, 0.72), vec3(0.82, 0.96, 1.0), clamp(v * 0.7 + rim * 0.7, 0.0, 1.0));
}
