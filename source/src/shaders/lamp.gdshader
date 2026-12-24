shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://src/shaders/common.gdshaderinc"

// A prop with lights painted into it: where the texture's alpha is low the
// colour glows by itself, and carries a little further through the mist.
uniform sampler2D tex : filter_linear_mipmap, repeat_enable;
// Soft light from the viewer's side, as in prop.gdshader.
uniform float fill = 0.0;
// 1 for smouldering wood, whose glow pulses slowly, out of step with itself.
uniform float pulse = 0.0;

varying vec3 lit;
varying vec3 tint;
varying float dist;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	lit = sunlit(n, 1.0);
	float facing = max(dot(n, normalize(CAMERA_POSITION_WORLD - w)), 0.0);
	lit = mix(lit, (vec3(0.62, 0.62, 0.68) + 0.48 * facing) * fill_tint + 0.30 * sun_color * max(dot(n, sun_dir), 0.0), fill);
	tint = COLOR.rgb * (1.0 + UV2.x);
	dist = distance(CAMERA_POSITION_WORLD, w);
}

void fragment() {
	vec4 c = tex3(tex, UV);
	float on = 1.0 - c.a;
	c.rgb *= tint * mix(1.0, 0.84 + 0.16 * sin(fx_time * 2.6 + UV.y * 9.0) + 0.07 * sin(fx_time * 11.0 + UV.x * 5.0), pulse * on);
	ALBEDO = mix(mix(c.rgb * lit, c.rgb * 1.08, on), fog_color, fog_amount(dist * mix(1.0, 0.7, on)));
}
