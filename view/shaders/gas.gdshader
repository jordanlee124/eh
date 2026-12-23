shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A gas giant. Neighbouring belts drift at different speeds, blended so the pattern never smears.
#include "res://view/shaders/light.gdshaderinc"
#include "res://view/shaders/ring_bands.gdshaderinc"
#include "res://view/shaders/dither.gdshaderinc"

uniform sampler2D belts : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 dark_color : source_color = vec3(0.55, 0.36, 0.24);
uniform vec3 mid_color : source_color = vec3(0.80, 0.64, 0.47);
uniform vec3 pale_color : source_color = vec3(0.94, 0.88, 0.78);
uniform vec3 storm_color : source_color = vec3(0.78, 0.38, 0.24);
uniform vec3 air_color : source_color = vec3(0.90, 0.75, 0.55);
uniform float heat = 0.0;
uniform float storm = 0.0;
uniform float flow = 0.0;
uniform vec4 ring;
uniform vec3 ring_up = vec3(0.0, 1.0, 0.0);
uniform vec3 centre;

varying vec3 local_n;
varying vec3 place;

void vertex() {
	local_n = normalize(VERTEX);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(local_n);
	float jet = sin(n.y * 17.0) * 0.6 + sin(n.y * 31.0 + 1.0) * 0.4;
	float a = fract(flow);
	float b = fract(flow + 0.5);
	vec4 one = texture(belts, UV + vec2(jet * (a - 0.5) * 0.05, 0.0));
	vec4 two = texture(belts, UV + vec2(jet * (b - 0.5) * 0.05, 0.0));
	vec4 m = mix(one, two, abs(a * 2.0 - 1.0));
	float tone = m.r + (m.g - 0.5) * 0.35;
	vec3 color = mix(dark_color, mid_color, smoothstep(0.22, 0.48, tone));
	color = mix(color, pale_color, smoothstep(0.50, 0.78, tone));
	color = mix(color, storm_color * (0.8 + 0.5 * m.g), smoothstep(0.15, 0.95, m.b) * 0.6);
	color = mix(color, storm_color * (0.75 + 0.6 * m.g), smoothstep(0.1, 0.8, m.a) * storm * 0.9);
	color = mix(color, dark_color * 0.75, smoothstep(0.72, 1.0, abs(n.y)) * 0.6);

	mat3 turn = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	vec3 wn = normalize(turn * n);
	vec3 sun = normalize(-place);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - place);
	float facing = dot(wn, sun);
	float shade = eclipse(place);
	if (ring.w > 0.0) {
		float t = -dot(place - centre, ring_up) / dot(sun, ring_up);
		float at = (length(place + sun * t - centre) - ring.x) / (ring.y - ring.x);
		if (t > 0.0 && at > 0.0 && at < 1.0) shade *= 1.0 - 0.85 * ring.w * ring_density(at, ring.z, 0.01);
	}
	float day = smoothstep(-0.10, 0.9, facing) * shade;
	float edge = max(dot(wn, eye), 0.0);
	vec3 lamp = star_color * star_light;
	vec3 result = color * day * lamp * mix(0.55, 1.05, sqrt(edge));
	result += air_color * lamp * pow(1.0 - edge, 3.5) * smoothstep(-0.1, 0.5, facing) * shade * 0.30;
	result += heat * mix(vec3(0.45, 0.03, 0.01), vec3(1.0, 0.33, 0.08), 1.0 - tone) * (1.0 - tone) * 0.9;
	result += color * vec3(0.012, 0.014, 0.020) * star_light * (1.0 + 1.5 * ring.w);
	ALBEDO = result + grain(FRAGCOORD.xy) * 0.25;
}
