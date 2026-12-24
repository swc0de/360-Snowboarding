shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://src/shaders/common.gdshaderinc"

// A tree close by. Past `near` metres it dissolves into its picture (treecard).
// INSTANCE_CUSTOM.xy leads from here to the middle of the stand it belongs to,
// so that a stand changes as one, and .z lights the snow round its foot.
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform float near = 40.0;

varying vec3 lit;
varying float fogged;
varying float gone;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 base = MODEL_MATRIX[3].xyz;
	float d = distance(CAMERA_POSITION_WORLD.xz, base.xz + INSTANCE_CUSTOM.xy);
	gone = smoothstep(near - 7.0, near, d);
	vec2 off = w.xz - base.xz;
	lit = treelit(off / max(length(off), 0.6), clamp((w.y - base.y) / 7.5, 0.0, 1.0)) * (1.0 + UV2.x);
	if (UV.x < 0.25 && UV.y > 0.75) {
		lit = sunlit(normalize(mix(MODEL_NORMAL_MATRIX * NORMAL, vec3(0.0, 1.0, 0.0), 0.5)), 1.0) * INSTANCE_CUSTOM.z;
	}
	fogged = fog_amount(distance(CAMERA_POSITION_WORLD, w));
	if (gone >= 1.0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec4 c = tex3(tex, UV);
	if (c.a < 0.45 || dissolve(FRAGCOORD.xy) < gone) {
		discard;
	}
	// The undersides are bare and dark: the snow is all on top.
	vec3 leaf = FRONT_FACING ? c.rgb : mix(vec3(0.05, 0.07, 0.065), c.rgb, 0.22);
	ALBEDO = mix(leaf * COLOR.rgb * lit, fog_color, fogged);
}
