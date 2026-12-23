shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A bare solid body with no air: the moons. Its relief is baked; heat and ice change how it is coloured.
#include "res://view/shaders/light.gdshaderinc"
#include "res://view/shaders/dither.gdshaderinc"
#include "res://view/shaders/crust.gdshaderinc"

uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slopes : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float heat = 0.0;
uniform float ice = 0.0;
uniform vec3 low_color : source_color = vec3(0.30, 0.26, 0.24);
uniform vec3 high_color : source_color = vec3(0.60, 0.54, 0.48);
uniform float dust = 0.0;

varying vec3 local_n;
varying vec3 place;

void vertex() {
	local_n = normalize(VERTEX);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(local_n);
	mat3 turn = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	vec3 east = normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(1e-5, 0.0, 0.0));
	vec3 north = cross(n, east);
	vec4 r = texture(relief, UV);
	vec4 s = texture(slopes, UV) - 0.5;
	float h = (r.r - 0.5) / 0.7;
	float fine = (r.g - 0.5) / 0.7;
	float bare = 1.0 - smoothstep(0.1, 0.6, heat);

	Marks marks = marks_at(n, east, north, fine, h, 1.0);
	vec2 slope = s.xy * 1.1 + s.zw * 2.6 * bare + marks.slope;
	vec3 bump = normalize(n - (east * slope.x + north * slope.y));

	vec3 color = mix(low_color, high_color, smoothstep(-0.35, 0.45, h + fine * 0.35)) * (1.0 + fine * 0.55);
	color = mix(color, color * vec3(0.72, 0.70, 0.72), bare * smoothstep(0.05, -0.25, h));
	color *= 1.0 - marks.ash;
	float cold = abs(n.y) + fine * 0.14 + h * 0.10;
	float frost = smoothstep(0.0, 0.07, cold - mix(1.12, -0.25, ice)) * (1.0 - smoothstep(0.1, 0.3, heat));
	vec3 snow = vec3(0.74, 0.82, 0.90) * (1.0 + fine * 0.18) - vec3(0.30, 0.18, 0.08) * smoothstep(0.10, 0.0, r.a) * ice;
	color = mix(color, snow, frost);
	color = mix(color, vec3(0.030, 0.020, 0.020) * (1.0 + fine), smoothstep(0.0, 0.25, heat) * 0.9);
	vec3 glow = molten_glow(melt_at(heat, r.a, h, fine, marks.ember), fine, r.a);

	vec3 sun = normalize(-place);
	float flat_light = dot(normalize(turn * n), sun);
	float lit = dot(normalize(turn * bump), sun);
	float shade = eclipse(place);
	vec3 lamp = star_color * star_light;
	float day = smoothstep(-0.03, 0.22, flat_light) * (0.10 + 0.95 * max(lit, 0.0)) * shade;
	vec3 result = color * day * lamp + glow;
	result = mix(result, vec3(0.20, 0.14, 0.09) * smoothstep(-0.18, 0.6, flat_light) * shade * lamp, dust * 0.75);
	result += vec3(0.012, 0.015, 0.022) * (0.10 + color) * star_light;
	ALBEDO = result + grain(FRAGCOORD.xy) * 0.25;
}
