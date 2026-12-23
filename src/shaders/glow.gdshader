shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, cull_disabled, depth_draw_never;

// Soft round light: lamp halos and the shine of the fire on the hearth.
uniform vec3 tint = vec3(1.0, 0.6, 0.25);
uniform float level = 1.0;
uniform float flicker = 1.0;
uniform bool face_eye = true;

void vertex() {
	if (face_eye) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}

void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = tint * d * d * level * flicker;
}
