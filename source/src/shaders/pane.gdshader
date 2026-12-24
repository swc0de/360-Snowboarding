shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://src/shaders/common.gdshaderinc"

// Glass with the chosen slope behind it. The picture hangs `deep` metres beyond
// the glass, so it shifts as the camera moves; snow falls past and frost creeps
// in from the corners of each pane.
uniform sampler2D now : filter_linear, repeat_disable;
uniform sampler2D was : filter_linear, repeat_disable;
uniform float change = 1.0;      // 0 shows the last course, 1 the current one.
uniform float side = 1.0;        // Which way the picture slides.
uniform vec3 middle;             // Centre of the picture, on the glass.
uniform vec3 across = vec3(0.0, 0.0, -1.0);
uniform vec2 size = vec2(4.6, 2.6);
uniform float deep = 0.7;
uniform float frost = 1.0;
uniform float bright = 1.0;

varying vec3 at;

float cell(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float flakes(vec2 uv, float many, float fall, float seed) {
	uv.x += sin(fx_time * 0.6 + uv.y * 3.0 + seed) * 0.03;
	uv.y -= fx_time * fall;
	vec2 g = floor(uv * many);
	vec2 q = vec2(cell(g + seed), cell(g + seed + 9.0)) * 0.7 + 0.15;
	return step(length(fract(uv * many) - q), 0.07 + 0.07 * cell(g + 3.0)) * step(0.5, cell(g + seed + 5.0));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 ray = normalize(at - CAMERA_POSITION_WORLD);
	vec3 out_dir = cross(across, vec3(0.0, 1.0, 0.0)) * -1.0;
	vec3 hit = at + ray * deep / max(abs(dot(ray, out_dir)), 0.25) - middle;
	vec2 uv = clamp(vec2(dot(hit, across), -hit.y) / size + 0.5, 0.0, 1.0);
	float x = uv.x - side * (1.0 - change);
	vec3 c = x >= 0.0 && x <= 1.0 ? tex3(now, vec2(x, uv.y)).rgb : tex3(was, vec2(x + side, uv.y)).rgb;
	vec2 wide = vec2(uv.x * 1.8, uv.y);
	c = mix(c, vec3(0.95, 0.97, 1.0), 0.85 * max(flakes(wide, 10.0, 0.14, 1.0), flakes(wide, 19.0, 0.08, 4.0)));
	// Thickest where two edges of a pane meet, and lower down.
	vec2 e = min(UV, 1.0 - UV);
	float corner = min(e.x + e.y, 0.45) * 0.62 + min(e.x, e.y) * 0.45;
	float rime = smoothstep(0.22, 0.02, corner + 0.07 * cell(floor(UV * vec2(34.0, 28.0))) - 0.09 * UV.y);
	c = mix(c, vec3(0.80, 0.88, 0.98), rime * 0.8 * frost);
	ALBEDO = c * bright;
}
