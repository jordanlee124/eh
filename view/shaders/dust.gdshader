shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// Every grain's path is worked out from its own numbers, so thousands cost the processor nothing.
// INSTANCE_CUSTOM: final distance, starting angle, height, size.
#include "res://view/shaders/clock.gdshaderinc"
uniform float fall = 0.0; // 0 a wide cloud, 1 a flat disc
uniform float clock = 0.0;
uniform float amount = 1.0;
uniform float star_power = 0.0;
uniform vec3 star_color : source_color = vec3(1.0, 0.8, 0.5);
uniform vec3 cold_color : source_color = vec3(0.28, 0.36, 0.62);
uniform vec3 warm_color : source_color = vec3(0.86, 0.46, 0.24);
varying vec3 tone;
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	float late = clamp(fall * 1.35 - k.w * 0.35, 0.0, 1.0);
	late = late * late * (3.0 - 2.0 * late);
	float wide = 5.0 + k.x * 1.5 + 9.0 * fract(k.y * 7.31);
	float r = mix(wide, k.x, late);
	float ang = k.y * 6.2831853 + clock * whole_turns(0.293 / pow(k.x, 1.5)) + late * 9.0 / sqrt(k.x);
	float y = k.z * mix(wide * 0.62, 0.055 * r, late);
	vec3 at = vec3(cos(ang) * r, y, sin(ang) * r);
	float px = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	vec4 mid = VIEW_MATRIX * vec4(at, 1.0);
	float size = mix(0.026, 0.011, late) * (0.5 + k.w);
	float least = px * -mid.z * 0.9;
	float thin = min(1.0, size / least);
	size = clamp(size, least, least * 1.9);
	mid.xy += VERTEX.xy * size * 2.0;
	POSITION = PROJECTION_MATRIX * mid;
	float warmth = star_power * 2.4 / (1.0 + r * 0.30) + late * 0.35 / (1.0 + r * 0.2);
	vec3 c = mix(cold_color * 0.75, warm_color, clamp(warmth * 0.8, 0.0, 1.0)) + mix(star_color, warm_color, 0.6) * star_power * 0.6 / (1.0 + r * r * 0.05);
	tone = c * amount * thin * thin * (0.25 + 0.75 * fract(k.y * 91.7)) * smoothstep(0.4, 2.0, -mid.z) * smoothstep(0.4, 1.4, r);
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = tone * smoothstep(1.0, 0.0, r);
}
