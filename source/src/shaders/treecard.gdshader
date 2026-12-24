shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://src/shaders/common.gdshaderinc"

// Trees further off: pictures of the near ones on cards. INSTANCE_CUSTOM.x says which.
uniform sampler2DArray tex : filter_linear_mipmap, repeat_disable;
uniform float near = 40.0;
uniform bool flat_card = false;      // A whole stand on one card.

varying vec3 lit;
varying float fogged;
varying float dist;
varying float here;
varying flat float which;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 base = MODEL_MATRIX[3].xyz;
	which = INSTANCE_CUSTOM.x;
	here = smoothstep(near - 7.0, near, distance(CAMERA_POSITION_WORLD.xz, base.xz));
	vec2 off = normalize(w.xz - base.xz + vec2(0.0001));
	vec2 eye = normalize(CAMERA_POSITION_WORLD.xz - base.xz);
	lit = treelit(flat_card ? eye * 0.7 : off * 0.75 + eye * 0.35, 1.0 - UV.y);
	dist = distance(CAMERA_POSITION_WORLD, w);
	fogged = fog_amount(dist);
	// Of three crossed cards, the ones seen from the side only show their edges.
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	if (here <= 0.0 || (!flat_card && abs(dot(n.xz, eye)) < 0.30)) {
		VERTEX = vec3(0.0);
	}
}

vec4 pick(vec2 uv) {
	vec2 size = vec2(textureSize(tex, 0).xy);
	vec2 dx = dFdx(uv * size);
	vec2 dy = dFdy(uv * size);
	float lod = 0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 0.0001));
	return textureLod(tex, vec3(uv, which), max(lod - 0.6, 0.0));
}

void fragment() {
	vec4 c = pick(UV);
	// Shrunken mipmaps thin out. Ease the threshold with distance to keep trees full.
	if (c.a < mix(0.5, 0.26, clamp(dist / 150.0, 0.0, 1.0)) || dissolve(FRAGCOORD.xy) >= here) {
		discard;
	}
	ALBEDO = mix(c.rgb * COLOR.rgb * lit, fog_color, fogged);
}
