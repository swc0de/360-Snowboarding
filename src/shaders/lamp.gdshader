shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://src/shaders/common.gdshaderinc"

// A prop with lights painted into it: where the texture's alpha is low the
// colour glows by itself, and carries a little further through the mist.
uniform sampler2D tex : filter_linear_mipmap, repeat_enable;

varying vec3 lit;
varying float dist;

void vertex() {
	lit = sunlit(normalize(MODEL_NORMAL_MATRIX * NORMAL), 1.0);
	dist = distance(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	vec4 c = tex3(tex, UV);
	float on = 1.0 - c.a;
	vec3 shaded = c.rgb * COLOR.rgb * lit;
	ALBEDO = mix(mix(shaded, c.rgb * 1.08, on), fog_color, fog_amount(dist * mix(1.0, 0.7, on)));
}
