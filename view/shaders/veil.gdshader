shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// Large soft puffs that give the first cloud its body.
#include "res://view/shaders/dither.gdshaderinc"
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform float fall = 0.0;
uniform float clock = 0.0;
uniform float amount = 1.0;
uniform float star_power = 0.0;
uniform vec3 star_color : source_color = vec3(1.0, 0.8, 0.5);
varying vec4 kin;
varying vec3 tone;
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	float r = mix(3.0 + k.x * 9.0, 1.0 + k.x * 3.0, smoothstep(0.0, 1.0, fall));
	float ang = k.y * 6.2831853 + clock * 23.0 * 6.2831853 / 7200.0 + fall * (2.5 - k.x);
	vec3 at = vec3(cos(ang) * r, k.z * mix(5.5, 0.3, fall), sin(ang) * r);
	vec4 mid = VIEW_MATRIX * vec4(at, 1.0);
	float size = mix(4.0 + k.w * 5.0, 2.4 + k.w * 2.4, fall);
	mid.xy += VERTEX.xy * size * 2.0;
	POSITION = PROJECTION_MATRIX * mid;
	kin = k;
	vec3 blue = mix(vec3(0.06, 0.13, 0.30), vec3(0.24, 0.07, 0.17), k.w);
	tone = (blue + vec3(1.0, 0.42, 0.16) * (star_power + fall * 1.1) / (1.0 + r * r * 0.35)) * amount * smoothstep(1.0, 6.0, -mid.z);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float s = sin(kin.y * 40.0);
	float c = cos(kin.y * 40.0);
	vec2 q = mat2(vec2(c, s), vec2(-s, c)) * p * 0.33 + kin.yw * 5.0;
	float n = texture(cloud, q + clock * 4.0 / 7200.0).r * 0.7 + texture(cloud, q * 2.7 - clock * 6.0 / 7200.0).r * 0.3;
	float puff = smoothstep(0.30, 0.85, n) * smoothstep(1.0, 0.1, r);
	ALBEDO = tone * puff + grain(FRAGCOORD.xy) * 0.12 * smoothstep(1.0, 0.8, r);
}
