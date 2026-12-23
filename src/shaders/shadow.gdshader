shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://src/shaders/common.gdshaderinc"

// The rider's own mesh, flattened onto the snow along a fixed light. One flat
// tone, as period hardware drew it.
uniform vec3 plane_point;
uniform vec3 plane_normal = vec3(0.0, 1.0, 0.0);
uniform vec3 cast = vec3(0.35, -1.0, 0.2);

varying float fogged;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = dot(plane_point - w, plane_normal) / dot(cast, plane_normal);
	w += cast * max(t, 0.0);
	vec4 view = VIEW_MATRIX * vec4(w, 1.0);
	view.xyz *= 1.0 - min(0.09 / max(-view.z, 0.5), 0.04);
	fogged = fog_amount(-view.z);
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	ALBEDO = mix(shade_color * vec3(0.66, 0.68, 0.74), fog_color, fogged);
}
