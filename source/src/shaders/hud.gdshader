shader_type canvas_item;
render_mode blend_premul_alpha;

// Enlarges the 360-line lettering and HUD in square pixels. Only the last screen pixel of each
// edge is blended, so they stay even when the window is not an exact multiple.
void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * size - 0.5;
	vec2 f = clamp((fract(p) - 0.5) / max(fwidth(p), vec2(0.001)) + 0.5, 0.0, 1.0);
	COLOR = texture(TEXTURE, (floor(p) + 0.5 + f) / size);
}
