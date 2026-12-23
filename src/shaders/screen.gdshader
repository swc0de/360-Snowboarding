shader_type canvas_item;

// Scales the low-resolution picture up. `soft` 0 is hard pixels, 1 is full
// bilinear; in between keeps pixel shapes but takes the edge off them.
uniform float soft = 0.55;
uniform float dither = 1.0;

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * size - 0.5;
	vec2 f = fract(p);
	vec2 edge = vec2(mix(0.5, 0.0, soft));
	f = smoothstep(edge, 1.0 - edge + 0.0001, f);
	vec2 uv = (floor(p) + 0.5 + f) / size;
	vec3 c = texture(TEXTURE, uv).rgb;
	// 15-bit-style colour with a fine ordered dither, as the old hardware had.
	ivec2 q = ivec2(UV * size) % 4;
	float bayer[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	float d = (bayer[q.y * 4 + q.x] + 0.5) / 16.0 - 0.5;
	c = mix(c, floor(c * 31.0 + 0.5 + d * 0.8) / 31.0, dither);
	COLOR = vec4(c, 1.0);
}
