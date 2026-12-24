shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://src/shaders/common.gdshaderinc"

uniform sampler2D tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float glow = 0.0;
// Soft light from the viewer's side. Keeps riders bold against a low sun.
uniform float fill = 0.0;

// UV2.x is how far COLOR went over 1 (MeshKit.build). It is 0 where a mesh has none.
varying vec3 lit;
varying float fogged;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	lit = sunlit(n, 1.0);
	float facing = max(dot(n, normalize(CAMERA_POSITION_WORLD - w)), 0.0);
	lit = mix(lit, (vec3(0.62, 0.62, 0.68) + 0.48 * facing) * fill_tint + 0.30 * sun_color * max(dot(n, sun_dir), 0.0), fill);
	lit = mix(lit, vec3(1.0), glow);
	lit *= 1.0 + UV2.x;
	fogged = fog_amount(distance(CAMERA_POSITION_WORLD, w));
}

void fragment() {
	vec3 c = tex3(tex, UV).rgb * COLOR.rgb * lit;
	ALBEDO = mix(c, fog_color, fogged);
}
