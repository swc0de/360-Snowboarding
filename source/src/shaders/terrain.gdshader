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
// 1 where the rock lies in beds: two sizes of it are mixed so that no repeat shows,
// and the texture's alpha says where there is a ledge for snow to lie on.
uniform float rock_beds = 0.0;
uniform vec3 glow_light = vec3(1.3, 0.84, 0.52);
uniform float glow_flicker = 0.1;
// Volcanic ash on the snow: thin grey streaks that lie the way the wind blew. Off at 0.
uniform float ash = 0.0;
// The half-pipe, as in CourseDef: (from, to, half its width, height).
uniform vec4 pipe = vec4(0.0);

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
	// Snow has blown over the edges of the ice, further in some places than in others.
	float frozen = clamp(UV2.x + (broad - fine * 0.6 - 0.22) * 2.6 * UV2.x * (1.0 - UV2.x), 0.0, 1.0);
	c = mix(c, tex3(ice_tex, UV * vec2(0.09, 0.035)).rgb, frozen);
	if (pipe.w > 0.0) {
		// Cut by a machine: hard, faintly blue walls with the teeth's lines along
		// them and a seam where each pass began, and corduroy on the floor.
		float in_pipe = smoothstep(pipe.x + 4.0, pipe.x + 18.0, UV.y) * (1.0 - smoothstep(pipe.y - 18.0, pipe.y - 4.0, UV.y));
		float a = abs(UV.x);
		float t = clamp((a - pipe.z * 0.4) / (pipe.z * 0.6), 0.0, 1.0);
		float wall = in_pipe * smoothstep(0.05, 0.35, t) * (1.0 - smoothstep(pipe.z - 0.1, pipe.z + 0.2, a));
		float near = 1.0 - smoothstep(25.0, 70.0, distance(CAMERA_POSITION_WORLD, world));
		float up = asin(t * 0.985) * 6.7;
		float teeth = abs(fract(up / 0.62) - 0.5) * 2.0;
		float seam = abs(fract((UV.y + up * 0.35) / 7.0) - 0.5) * 14.0;
		vec3 cut = vec3(0.86, 0.93, 1.0) * (0.80 + 0.22 * broad);
		cut *= 1.0 - near * 0.10 * smoothstep(0.45, 0.95, teeth) - 0.13 * (1.0 - smoothstep(0.10, 0.45, seam));
		c = mix(c, cut, wall * 0.85);
		float rib = abs(fract(a / 0.34) - 0.5) * 2.0;
		c *= 1.0 - in_pipe * (1.0 - smoothstep(0.0, 0.3, t)) * near * 0.10 * smoothstep(0.35, 0.95, rib);
	}
	if (ash > 0.0) {
		vec2 blown = vec2(world.x * 0.8 + world.z * 0.6, world.z * 0.8 - world.x * 0.6);
		float thin = tex3(packed_tex, blown.yx * vec2(0.125, 0.012)).g;
		float patchy = tex3(powder_tex, world.xz * 0.013).g;
		float grey = smoothstep(0.93, 0.74, thin) * smoothstep(0.84, 0.97, patchy) + 0.30 * smoothstep(0.80, 0.66, patchy);
		c *= mix(vec3(1.0), vec3(0.62, 0.60, 0.60), clamp(grey, 0.0, 1.0) * ash * (1.0 - 0.6 * frozen));
	}
	vec3 bare = min(c * 1.06, vec3(1.0));
	c = bare * lit + sun_color * shine * 0.7;
	// Stone shows where the bank is steep, with a ragged edge under the snow.
	if (COLOR.g > 0.02) {
		// Measured along the face, not straight down, so that nothing is stretched.
		vec2 at = vec2(UV.y, -abs(UV.x) - world.y);
		vec4 r = tex3(rock_tex, at * rock_scale);
		if (rock_beds > 0.0) {
			at.y += 2.2 * sin(at.x * 0.019) + 1.1 * sin(at.x * 0.047 + 1.0);      // the beds dip and rise
			r = tex3(rock_tex, at * rock_scale);
			vec4 big = tex3(rock_tex, at * rock_scale * vec2(0.41, 0.47) + vec2(0.3, 0.55));
			float which = tex3(packed_tex, at * vec2(0.0043, 0.011) + 0.6).g;
			r = mix(r, big, clamp(smoothstep(0.42, 0.60, which) + smoothstep(90.0, 220.0, distance(CAMERA_POSITION_WORLD, world)), 0.0, 1.0));
			r.rgb *= 0.72 + 0.56 * tex3(powder_tex, at * vec2(0.009, 0.021)).g;       // and are stained in broad patches
		}
		float ragged = COLOR.g + (r.r - 0.35) * 0.55;
		float stone = smoothstep(0.44, 0.56, ragged);
		if (rock_beds > 0.0) {
			// Swept bare by the wind here, deep there; far off the ledges run into the grey.
			float swept = tex3(powder_tex, at * vec2(0.031, 0.052) + 0.2).g + 0.55 * (tex3(packed_tex, at * vec2(0.012, 0.007)).g - 0.5);
			float lies = smoothstep(0.42, 0.62, r.a * smoothstep(0.46, 0.60, swept) + (1.0 - COLOR.g) * 0.25);
			stone *= 1.0 - rock_beds * lies * mix(1.0, 0.35, smoothstep(90.0, 260.0, distance(CAMERA_POSITION_WORLD, world)));
		}
		c = mix(c, r.rgb * lit * 1.12, stone);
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
