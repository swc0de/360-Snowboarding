shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, cull_disabled, depth_draw_never;

// Sunlight made visible by dust: flat ribbons, bright in the middle and gone at
// their edges. UV.x runs across one, UV.y along it.
#include "common.gdshaderinc"

varying float seen;

void vertex() {
	float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	seen = (1.0 - fog_amount(dist)) * smoothstep(2.0, 9.0, dist);
}

void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	ALBEDO = COLOR.rgb * across * (1.0 - UV.y * 0.75) * seen;
}
