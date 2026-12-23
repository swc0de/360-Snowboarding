shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://src/shaders/common.gdshaderinc"

// Flat painted cards with holes: trees and netting.
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;

varying vec3 lit;
varying float fogged;
varying float dist;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Lit as a whole, brighter at the top, so crossed cards never show their edges.
	lit = shade_color * 0.95 + sun_color * mix(0.30, 0.85, 1.0 - UV.y);
	dist = distance(CAMERA_POSITION_WORLD, w);
	fogged = fog_amount(dist);
}

void fragment() {
	vec4 c = tex3(tex, UV);
	// Shrunken mipmaps thin out. Ease the threshold with distance to keep trees full.
	if (c.a < mix(0.5, 0.28, clamp(dist / 160.0, 0.0, 1.0))) {
		discard;
	}
	ALBEDO = mix(c.rgb * COLOR.rgb * lit, fog_color, fogged);
}
