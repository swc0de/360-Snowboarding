shader_type canvas_item;
render_mode blend_premul_alpha;

// Enlarges the 240-line HUD with plain soft filtering, like a console on a television.
void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * size - 0.5;
	vec2 f = smoothstep(vec2(0.12), vec2(0.88), fract(p));
	COLOR = texture(TEXTURE, (floor(p) + 0.5 + f) / size);
}
