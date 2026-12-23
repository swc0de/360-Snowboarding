// Shared look: light and fog, worked out per vertex where possible.
// The Compatibility renderer shows ALBEDO of unshaded materials as it is, so
// every colour here is a plain display colour, as on the original hardware.
global uniform vec3 sun_dir;
global uniform vec3 sun_color;
global uniform vec3 shade_color;
global uniform vec3 fog_color;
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
