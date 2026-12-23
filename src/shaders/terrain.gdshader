shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://src/shaders/common.gdshaderinc"

// COLOR.rgb = tint, COLOR.a = sunlight reaching this point.
// UV = course (across, along) in metres. UV2 = (ice, powder).
uniform sampler2D packed_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D powder_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D ice_tex : filter_linear_mipmap, repeat_enable;

varying vec3 lit;
varying vec2 ground;
varying float fogged;
varying float shine;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = NORMAL;
	lit = sunlit(n, COLOR.a);
	ground = w.xz;
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - w);
	fogged = fog_amount(distance(CAMERA_POSITION_WORLD, w));
	// Low sun skating off ice.
	shine = pow(max(dot(reflect(-sun_dir, n), to_eye), 0.0), 14.0) * UV2.x * COLOR.a;
}

void fragment() {
	vec3 packed = texture(packed_tex, UV * vec2(0.25, 0.125)).rgb;
	vec3 soft = texture(powder_tex, ground * 0.11).rgb;
	vec3 hard = texture(ice_tex, UV * vec2(0.09, 0.05)).rgb;
	vec3 c = mix(packed, soft, UV2.y);
	c = mix(c, hard, UV2.x);
	c *= COLOR.rgb * lit;
	c += sun_color * shine * 0.9;
	ALBEDO = mix(c, fog_color, fogged);
}
