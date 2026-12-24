shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, fog_disabled;
#include "res://src/shaders/common.gdshaderinc"

// Painted dome. COLOR carries the gradient, UV the brush texture.
uniform sampler2D clouds : filter_linear, repeat_enable;
uniform sampler2D strip : filter_linear, repeat_enable;
uniform float overcast = 0.0;
uniform float stars = 0.0;
uniform float sun_disc = 1.0;
uniform vec3 mist = vec3(0.7);
uniform vec3 cloud_light = vec3(1.0, 0.9, 0.8);
// A strip of low light under the cloud, brightest where the sun went. Off at 0.
uniform vec3 afterglow = vec3(0.0);

varying vec3 dir;

void vertex() {
	dir = normalize(VERTEX);
	// Pin to the camera and to the far plane, behind everything.
	vec3 eye = CAMERA_POSITION_WORLD;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX + eye, 1.0);
	POSITION.z = -POSITION.w * 0.9999;
}

void fragment() {
	vec3 c = COLOR.rgb;
	vec3 d = normalize(dir);
	// Long flat brush strokes, thinning towards the top of the sky.
	vec2 uv = vec2(atan(d.x, -d.z) * 0.9549, d.y * 3.2);
	float a = texture(clouds, uv * vec2(1.0, 1.0) + vec2(fx_time * 0.0012, 0.0)).r;
	float b = texture(clouds, uv * vec2(2.0, 2.0) + vec2(0.31, 0.17)).r;
	float stroke = smoothstep(0.50, 0.80, a * 0.68 + b * 0.32);
	stroke *= smoothstep(0.03, 0.14, d.y) * (1.0 - smoothstep(0.40, 0.85, d.y)) * COLOR.a;
	float toward = max(dot(d, sun_dir), 0.0);
	c = mix(c, mix(cloud_light * 0.93, vec3(1.0, 0.97, 0.88), toward), stroke * 0.72);
	// Sun: hot core, soft disc, wide warm haze.
	vec3 warm = vec3(1.0, 0.82, 0.55) * sun_disc;
	c += warm * (pow(toward, 9.0) * 0.20 + pow(toward, 90.0) * 0.38) * COLOR.a;
	c = mix(c, vec3(1.0, 0.98, 0.90), smoothstep(0.9965, 0.9985, toward) * COLOR.a);
	if (stars > 0.0 && d.y > 0.02) {
		vec2 grid = vec2(atan(d.x, -d.z) * 34.0, d.y * 46.0);
		vec2 cell = floor(grid);
		float h = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5);
		vec2 spot = vec2(fract(h * 17.0), fract(h * 41.0)) * 0.6 + 0.2;
		float star = smoothstep(0.13, 0.03, length(fract(grid) - spot)) * step(0.80, h);
		c += vec3(0.85, 0.90, 1.0) * star * stars * (0.4 + 0.6 * fract(h * 91.0)) * smoothstep(0.02, 0.2, d.y);
	}
	if (overcast > 0.0) {
		vec2 at = vec2(atan(d.x, -d.z) * 0.31831 + fx_time * 0.0008, 1.0 - clamp(asin(clamp(d.y, 0.0, 1.0)) / 0.95, 0.004, 0.99));
		vec3 cloud = textureLod(strip, at, 0.0).rgb;
		cloud = mix(COLOR.rgb, cloud, smoothstep(-0.01, 0.10, d.y));
		c = mix(c, cloud, overcast);
	}
	if (afterglow.r > 0.0) {
		vec2 flat_sun = normalize(sun_dir.xz);
		float near_sun = dot(normalize(d.xz), flat_sun) * 0.5 + 0.5;
		// The cloud's lower edge hangs down in rags.
		float rag = texture(clouds, vec2(atan(d.x, -d.z) * 1.9099, 0.3)).r + 0.5 * texture(clouds, vec2(atan(d.x, -d.z) * 5.7296, 0.7)).r;
		float top = mix(0.035, 0.125, near_sun * near_sun) * (0.55 + 0.6 * rag);
		float open = (1.0 - smoothstep(top * 0.72, top, d.y)) * smoothstep(-0.09, 0.0, d.y);
		vec3 band = mix(afterglow, afterglow * vec3(1.12, 1.45, 1.9), smoothstep(top * 0.7, 0.0, d.y) * near_sun);
		c = mix(c, band, open * mix(0.22, 1.0, smoothstep(0.35, 0.95, near_sun)));
		// And lights the belly of the cloud just above it.
		c += afterglow * 0.30 * (1.0 - smoothstep(top, top + 0.16, d.y)) * step(top, d.y) * near_sun * near_sun;
	}
	// A sea of mist in the valley, seen over the drop.
	float az = atan(d.x, -d.z) * 0.9549;
	float bank = texture(clouds, vec2(az * 1.5 + fx_time * 0.0006, d.y * 9.0)).r * 0.6 + texture(clouds, vec2(az * 4.0, d.y * 20.0 + 0.4)).r * 0.4;
	float low = smoothstep(-0.03, -0.09, d.y) * (1.0 - smoothstep(-0.30, -0.6, d.y));
	c = mix(c, mist, smoothstep(0.42, 0.66, bank) * low * 0.8);
	ALBEDO = c;
}
