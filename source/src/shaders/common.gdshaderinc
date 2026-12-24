// Shared look: light and fog, worked out per vertex where possible.
// The Compatibility renderer shows ALBEDO of unshaded materials as it is, so
// every colour here is a plain display colour, as on the original hardware.
global uniform vec3 sun_dir;
global uniform vec3 sun_color;
global uniform vec3 shade_color;
global uniform vec3 fog_color;
global uniform vec3 fill_tint;
global uniform float fog_near;
global uniform float fog_far;
global uniform float fx_time;

vec3 sunlit(vec3 n, float sun_seen) {
	float d = dot(n, sun_dir);
	float sky = 0.90 + 0.10 * n.y;
	return shade_color * sky + sun_color * max(d * 0.85 + 0.15, 0.0) * sun_seen;
}

float fog_amount(float dist) {
	return clamp((dist - fog_near) / (fog_far - fog_near), 0.0, 1.0);
}

// Trees are lit as rounded wholes: brighter at the top, and on the side `out`
// that faces the sun.
vec3 treelit(vec2 out_dir, float up) {
	float side = dot(out_dir, normalize(sun_dir.xz));
	return shade_color * mix(0.72, 1.06, up) + sun_color * mix(0.34, 0.92, up) * (0.72 + 0.42 * side);
}

// Different for every pixel, so two things can dissolve into each other.
float dissolve(vec2 pixel) {
	return fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
}

// Three-point texture filtering, the N64's cheap version of bilinear. It gives
// enlarged texels their characteristic soft diamond shape. Falls back to
// mipmaps once the texture is being shrunk.
vec4 tex3(sampler2D t, vec2 uv) {
	vec2 size = vec2(textureSize(t, 0));
	vec2 dx = dFdx(uv * size);
	vec2 dy = dFdy(uv * size);
	float lod = 0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 0.0001));
	if (lod > 0.7) {
		return textureLod(t, uv, lod - 0.7);
	}
	vec2 p = uv * size - 0.5;
	vec2 f = fract(p);
	vec2 b = floor(p) + 0.5;
	vec2 far = step(1.0, vec2(f.x + f.y));
	vec4 c0 = textureLod(t, (b + far) / size, 0.0);
	vec4 c1 = textureLod(t, (b + vec2(1.0, 0.0)) / size, 0.0);
	vec4 c2 = textureLod(t, (b + vec2(0.0, 1.0)) / size, 0.0);
	vec2 w = mix(f, 1.0 - f, far.x);
	return c0 + (mix(c1, c2, far.x) - c0) * w.x + (mix(c2, c1, far.x) - c0) * w.y;
}
