shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Belts and unclaimed rocks. INSTANCE_CUSTOM: distance, angle, height, size.
#include "res://view/shaders/clock.gdshaderinc"
uniform float clock = 0.0;
uniform float amount = 1.0;
uniform float heat = 0.0;
uniform float star_light = 1.0;
uniform vec3 star_color : source_color = vec3(1.0);
uniform vec3 rock_color : source_color = vec3(0.52, 0.46, 0.41);
varying vec3 tone;
varying vec3 at;
varying vec3 up;
mat3 tumble(vec3 v) {
	vec3 s = sin(v);
	vec3 c = cos(v);
	return mat3(vec3(c.y * c.z, c.y * s.z, -s.y), vec3(s.x * s.y * c.z - c.x * s.z, s.x * s.y * s.z + c.x * c.z, s.x * c.y), vec3(c.x * s.y * c.z + s.x * s.z, c.x * s.y * s.z - s.x * c.z, c.x * c.y));
}
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	float ang = k.y + clock * whole_turns(0.293 / pow(k.x, 1.5));
	vec3 mid = vec3(cos(ang) * k.x, k.z, sin(ang) * k.x);
	vec4 seen = VIEW_MATRIX * vec4(mid, 1.0);
	float px = 2.0 * -seen.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float size = k.w * step(fract(k.y * 53.7), amount);
	float thin = min(1.0, size / (px * 0.3));
	size = size > 0.0 ? max(size, px * 1.1) : 0.0;
	size *= smoothstep(0.8, 3.0, -seen.z); // never a black lump in front of the lens
	mat3 m = tumble(vec3(k.y * 9.0, k.x * 7.0, k.y * 5.0) + clock * whole_turns(0.02 + 0.05 * fract(k.y * 31.0)));
	vec3 v = m * (VERTEX * vec3(1.0, 0.68 + 0.3 * fract(k.y * 17.0), 0.8)) * size;
	at = mid + v;
	up = m * NORMAL;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	tone = rock_color * (0.55 + 0.7 * fract(k.y * 91.0)) * thin;
}
void fragment() {
	float day = max(dot(normalize(up), normalize(-at)), 0.0);
	ALBEDO = tone * star_color * star_light * (day * 1.5 + 0.05) + vec3(0.8, 0.16, 0.03) * heat * tone;
}
