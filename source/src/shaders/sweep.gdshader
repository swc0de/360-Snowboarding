shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, cull_disabled, depth_draw_never;

// A lighthouse's beams: ribbons that turn about the lamp, bright at the glass and
// gone at the far end. UV.x runs across one, UV.y along it.
#include "common.gdshaderinc"

uniform float turning = 0.7;
varying float seen;

void vertex() {
	float a = fx_time * turning;
	VERTEX.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xz;
	float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	seen = (1.0 - fog_amount(dist * 0.8)) * smoothstep(3.0, 20.0, dist);
}

void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	float along = 1.0 - UV.y;
	ALBEDO = COLOR.rgb * across * across * along * along * seen;
}
