shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A solid world. Its relief is baked; heat, water, ice and air slide it from molten rock to blue sea.
#include "res://view/shaders/light.gdshaderinc"
#include "res://view/shaders/ring_bands.gdshaderinc"
#include "res://view/shaders/dither.gdshaderinc"

uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slopes : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float heat = 0.0;
uniform float water = 0.0;
uniform float ice = 0.0;
uniform float air = 0.0;
uniform vec3 low_color : source_color = vec3(0.30, 0.26, 0.24);
uniform vec3 high_color : source_color = vec3(0.60, 0.54, 0.48);
uniform vec3 sea_color : source_color = vec3(0.05, 0.17, 0.30);
uniform vec3 air_color : source_color = vec3(0.40, 0.62, 0.95);
uniform float dust = 0.0;
uniform float volcanoes = 0.0;
// Craters from the story, not the painting: xyz points at the middle, w is the size.
uniform vec4 scars[6];
uniform float scar_glow[6];
uniform float cloud_turn = 0.0;
uniform vec4 ring; // inner, outer, seed, how much of it there is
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
	mat3 turn = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	vec3 east = normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(1e-5, 0.0, 0.0));
	vec3 north = cross(n, east);
	vec4 r = texture(relief, UV);
	vec4 s = texture(slopes, UV) - 0.5;
	float h = (r.r - 0.5) / 0.7;
	float fine = (r.g - 0.5) / 0.7;

	float bare = (1.0 - smoothstep(0.0, 0.45, air)) * (1.0 - water) * (1.0 - smoothstep(0.1, 0.6, heat));
	float level = mix(-0.75, 0.38, water);
	float wet = smoothstep(0.02, 0.06, water) * (1.0 - smoothstep(0.35, 0.6, heat));
	float sea = wet * smoothstep(level + 0.012, level - 0.012, h);

	vec2 slope = s.xy * mix(1.1, 0.7, air) + s.zw * 2.6 * bare;
	float ember = 0.0;
	float ash = 0.0;
	for (int i = 0; i < 6; i++) {
		if (scars[i].w <= 0.0) continue;
		vec3 off = n - scars[i].xyz;
		float d = length(off) / scars[i].w * (1.0 + fine * 0.35);
		if (d > 2.6) continue;
		vec3 way = normalize(off + vec3(1e-5));
		float wall = exp(-pow((d - 0.88) / 0.16, 2.0)) - 0.8 * exp(-pow((d - 1.14) / 0.16, 2.0));
		slope -= vec2(dot(way, east), dot(way, north)) * -wall * 0.9 * (1.0 - air * 0.4);
		ash = max(ash, smoothstep(1.0, 0.75, d) * 0.45 + smoothstep(2.6, 1.0, d) * 0.2 * smoothstep(-0.1, 0.3, fine));
		ember = max(ember, scar_glow[i] * smoothstep(1.25, 0.2, d));
	}
	vec3 bump = normalize(n - (east * slope.x + north * slope.y) * (1.0 - sea));

	vec3 ground = mix(low_color, high_color, smoothstep(-0.35, 0.45, h + fine * 0.35));
	ground *= 1.0 + fine * 0.55;
	ground = mix(ground, ground * vec3(0.72, 0.70, 0.72), bare * smoothstep(0.05, -0.25, h));
	ground *= 1.0 - ash;
	vec3 deep = mix(sea_color * 0.35, sea_color * 1.5, smoothstep(-0.32, 0.0, h - level));
	vec3 color = mix(ground, deep, sea);

	float cold = abs(n.y) + fine * 0.14 + h * 0.10 * (1.0 - sea);
	float frost = smoothstep(0.0, 0.07, cold - mix(1.12, -0.25, ice)) * (1.0 - smoothstep(0.1, 0.3, heat));
	vec3 snow = vec3(0.74, 0.82, 0.90) * (1.0 + fine * 0.18) - vec3(0.30, 0.18, 0.08) * smoothstep(0.10, 0.0, r.a) * ice;
	color = mix(color, snow, frost);

	// Molten rock: dark crust floats on glow, and the cracks widen with heat.
	float crust = smoothstep(0.0, 0.25, heat);
	color = mix(color, vec3(0.030, 0.020, 0.020) * (1.0 + fine), crust * 0.9);
	float open = mix(0.02, 0.95, heat * heat);
	float melt = smoothstep(open, open * 0.15, r.a + max(h, 0.0) * 0.5) * smoothstep(0.02, 0.2, heat);
	melt = max(melt, smoothstep(0.55, 1.0, heat) * smoothstep(0.25, -0.35, h + fine * 0.3));
	melt = max(melt, ember * smoothstep(0.75, 0.15, r.a - ember * 0.5));
	melt = max(melt, volcanoes * 0.9 * smoothstep(0.10, 0.02, r.a) * smoothstep(0.22, 0.45, h + fine * 0.3) * (1.0 - sea));
	float swell = clamp(0.62 + fine * 0.9 + (0.5 - r.a) * 0.5, 0.0, 1.0);
	vec3 glow = mix(vec3(0.42, 0.022, 0.003), vec3(1.0, 0.40, 0.08), melt * melt * swell) * melt * (0.55 + swell * 0.8);

	vec3 wn = normalize(turn * bump);
	vec3 wn0 = normalize(turn * n);
	vec3 sun = normalize(-place);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - place);
	float flat_light = dot(wn0, sun);
	float lit = dot(wn, sun);
	float shade = eclipse(place);
	if (ring.w > 0.0) {
		float t = -dot(place - centre, ring_up) / dot(sun, ring_up);
		float at = (length(place + sun * t - centre) - ring.x) / (ring.y - ring.x);
		if (t > 0.0 && at > 0.0 && at < 1.0) shade *= 1.0 - 0.8 * ring.w * ring_density(at, ring.z, 0.01);
	}
	float day = smoothstep(-0.03 - 0.14 * air, 0.22, flat_light) * (0.10 + 0.95 * max(lit, 0.0)) * shade;

	float cover = air * smoothstep(0.0, 0.5, water + ice * 0.4) + smoothstep(0.75, 1.0, air) * 0.6;
	vec2 cuv = UV + vec2(cloud_turn, 0.0);
	float c = (texture(relief, cuv).b - 0.5) / 0.7;
	float cloud = smoothstep(0.30 - cover * 0.28, 0.62 - cover * 0.2, c) * min(cover * 1.3, 0.92);
	float cloud_shadow = smoothstep(0.30 - cover * 0.28, 0.62 - cover * 0.2, (texture(relief, cuv + vec2(0.004, 0.003)).b - 0.5) / 0.7) * min(cover, 0.8);
	color *= 1.0 - 0.45 * cloud_shadow;

	vec3 lamp = star_color * star_light;
	vec3 result = color * day * lamp;
	vec3 half_way = normalize(sun + eye);
	float shine = pow(max(dot(wn0, half_way), 0.0), 180.0) * 0.9 + pow(max(dot(wn0, half_way), 0.0), 22.0) * 0.12;
	result += lamp * shine * sea * (1.0 - frost) * shade * smoothstep(0.0, 0.1, flat_light) * (1.0 - cloud);
	float soft_day = smoothstep(-0.18, 0.6, flat_light) * shade;
	vec3 dusk = mix(vec3(1.0, 0.50, 0.26), vec3(1.0), smoothstep(-0.05, 0.35, flat_light));
	vec3 cloud_color = mix(vec3(0.93), air_color, 0.22);
	result = mix(result, cloud_color * dusk * soft_day * lamp, cloud);
	result += glow * (1.0 - cloud * 0.75);

	float rim = pow(1.0 - max(dot(wn0, eye), 0.0), 3.0);
	float haze = min(air, 1.0) * (0.10 + 0.95 * rim);
	result = mix(result, air_color * dusk * soft_day * lamp, haze * 0.85 * smoothstep(-0.2, 0.2, flat_light));
	result = mix(result, vec3(0.20, 0.14, 0.09) * soft_day * lamp, dust * 0.75);
	result += vec3(0.012, 0.015, 0.022) * (0.10 + color) * star_light;
	ALBEDO = result + grain(FRAGCOORD.xy) * 0.25;
}
