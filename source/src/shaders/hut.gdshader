shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://src/shaders/common.gdshaderinc"

// Indoors: the hearth, three lamps and the window light every vertex, as a
// console of the time would have done it. COLOR is tint and baked shade; UV2.x is
// how far the tint goes over 1, which COLOR cannot hold (see MeshKit.build).
uniform sampler2D tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec3 window_color = vec3(0.30, 0.42, 0.66);
uniform float flicker = 1.0;
uniform float level = 1.0;     // Dims everything but the thing being chosen.
uniform float lift = 0.0;      // A light from the viewer's side, for that thing.
uniform vec3 warm = vec3(1.0); // How the wood and stone take the firelight.

const vec3 FIRE_AT = vec3(-0.6, 0.62, -2.72);
const vec3 LAMPS[3] = vec3[](vec3(0.7, 2.05, 0.3), vec3(2.9, 2.62, -2.75), vec3(3.6, 2.60, -0.3));
const vec3 WINDOW_AT = vec3(-4.1, 1.8, 0.2);

varying vec3 lit;

float shine(vec3 at, vec3 n, vec3 from, float reach) {
	vec3 to = from - at;
	float d2 = dot(to, to);
	return max(dot(n, to / sqrt(d2 + 0.01)) * 0.75 + 0.25, 0.0) / (1.0 + d2 / (reach * reach));
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	lit = vec3(0.45, 0.36, 0.31);
	lit += vec3(1.45, 0.66, 0.22) * flicker * shine(w, n, FIRE_AT, 2.1);
	for (int i = 0; i < 3; i++) {
		lit += vec3(0.92, 0.66, 0.36) * shine(w, n, LAMPS[i], 1.6);
	}
	lit += window_color * shine(w, n, WINDOW_AT, 1.7);
	lit *= level;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - w);
	lit += lift * vec3(0.98, 0.94, 0.90) * (0.25 + 0.75 * max(dot(n, eye), 0.0));
	lit = min(lit, vec3(1.5)) * COLOR.rgb * (1.0 + UV2.x) * warm;
}

void fragment() {
	vec4 c = tex3(tex, UV);
	if (c.a < 0.5) discard;
	ALBEDO = c.rgb * lit;
}
