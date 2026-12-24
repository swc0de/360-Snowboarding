shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://src/shaders/common.gdshaderinc"

// COLOR = (hollow shading, bare rock, firelight, sunlight reaching this point).
// UV = course (across, along) in metres. UV2 = (ice, powder).
uniform sampler2D packed_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D powder_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D ice_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_tex : filter_linear_mipmap, repeat_enable;

uniform vec2 rock_scale = vec2(0.125, 0.125);
uniform vec3 glow_light = vec3(1.3, 0.84, 0.52);
uniform float glow_flicker = 0.1;

varying vec3 lit;
varying vec3 world;
varying float fogged;
varying float shine;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lit = sunlit(NORMAL, COLOR.a) * mix(vec3(0.80, 0.86, 0.96), vec3(1.0), clamp(COLOR.r, 0.0, 1.0));
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - world);
	fogged = fog_amount(distance(CAMERA_POSITION_WORLD, world));
	shine = pow(max(dot(reflect(-sun_dir, NORMAL), to_eye), 0.0), 10.0) * UV2.x * COLOR.a;
}

void fragment() {
	// Streaks run with the piste, so speed smears the snow. A fine copy gives
	// grain underfoot and a broad one breaks up the repeat.
	float fine = tex3(packed_tex, UV * vec2(0.31, 0.105)).g;
	float broad = tex3(packed_tex, UV * vec2(0.055, 0.017) + 0.37).g;
	vec3 c = vec3(0.965, 0.98, 1.0) * (0.16 + 0.60 * fine + 0.26 * broad);
	c = mix(c, tex3(powder_tex, world.xz * 0.115).rgb, UV2.y);
	c = mix(c, tex3(ice_tex, UV * vec2(0.09, 0.035)).rgb, UV2.x);
	vec3 bare = min(c * 1.06, vec3(1.0));
	c = bare * lit + sun_color * shine * 0.7;
	// Stone shows where the bank is steep, with a ragged edge under the snow.
	if (COLOR.g > 0.02) {
		// Measured along the face, not straight down, so that nothing is stretched.
		vec3 r = tex3(rock_tex, vec2(UV.y, -abs(UV.x) - world.y) * rock_scale).rgb;
		float ragged = COLOR.g + (r.r - 0.35) * 0.55;
		c = mix(c, r * lit * 1.12, smoothstep(0.44, 0.56, ragged));
	}
	float flicker = 1.0 - glow_flicker + glow_flicker * sin(fx_time * 9.0 + sin(fx_time * 5.3) * 2.0);
	// Lamplight. Blue gives way first and red last: mixed evenly, blue snow would
	// pass through pink on its way to amber.
	float g = clamp(COLOR.b * flicker, 0.0, 1.0);
	float warm = clamp(1.8 * (1.0 - glow_light.b / glow_light.r), 0.0, 1.0);
	vec3 share = mix(vec3(g), vec3(g, pow(g, 0.75), min(g * 2.4, 1.0) * mix(0.6, 1.0, g)), warm);
	c = mix(c, max(c * mix(vec3(1.0), vec3(1.0, 0.86, 0.0), warm), bare * glow_light), share);
	ALBEDO = mix(c, fog_color, fogged);
}
