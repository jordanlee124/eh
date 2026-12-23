shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A world that can change: molten rock, first seas, ice, clouds, the colours of life and what is left when it dies.
// The land never moves. Everything else is worked out from a few numbers that slide as the rules change.
#include "res://view/shaders/light.gdshaderinc"
#include "res://view/shaders/ring_bands.gdshaderinc"
#include "res://view/shaders/dither.gdshaderinc"
#include "res://view/shaders/crust.gdshaderinc"

uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slopes : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D country : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_black;

uniform float heat = 0.0;
uniform float water = 0.0;
uniform float ice = 0.0;
uniform float air = 0.0;
uniform float haze = 0.0;
uniform float clouds = 0.0;
uniform float grit = 0.0; // 1 where the clouds are blown sand
uniform float dust = 0.0;
uniform float volcanoes = 0.0;
uniform float microbes = 0.0;
uniform float plants = 0.0;
uniform float animals = 0.0;
uniform float withered = 0.0;
uniform vec3 low_color : source_color = vec3(0.30, 0.26, 0.24);
uniform vec3 high_color : source_color = vec3(0.60, 0.54, 0.48);
uniform vec3 sea_color : source_color = vec3(0.05, 0.17, 0.30);
uniform vec3 air_color : source_color = vec3(0.40, 0.62, 0.95);
uniform vec3 microbe_color : source_color = vec3(0.69, 0.29, 0.17);
uniform vec3 microbe_other : source_color = vec3(0.49, 0.29, 0.48);
uniform vec3 leaf_color : source_color = vec3(0.10, 0.25, 0.10);
uniform vec3 grass_color : source_color = vec3(0.35, 0.45, 0.18);

uniform float cloud_turn = 0.0;
uniform float cloud_turn_high = 0.0;
uniform float herd_walk = 0.0;
uniform vec4 storms[3]; // xyz points at the eye, w is the strength, negative where it turns the other way
uniform vec4 bolts[4];  // xyz points at the flash, w is how bright it is now
uniform vec4 ring; // inner, outer, seed, how much of it there is
uniform vec3 ring_up = vec3(0.0, 1.0, 0.0);
uniform vec3 centre;
uniform float close = 0.0; // 1 when the camera is near enough to need finer grain

varying vec3 local_n;
varying vec3 place;

void vertex() {
	local_n = normalize(VERTEX);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 map_of(vec3 n) {
	return vec2(atan(n.x, n.z) / 6.2831853, 0.5 - asin(clamp(n.y, -1.0, 1.0)) / 3.14159265);
}

// Lays the map over the globe many times. The map smears at its poles, so only its middle half is used,
// folded back and forth to hide the joins.
vec2 repeated(vec2 at, float times) {
	return vec2(at.x * times, 0.25 + 0.5 * abs(fract(at.y * times) * 2.0 - 1.0));
}

float cloud_part(vec2 at) {
	return (texture(relief, at).b - 0.5) / 0.7;
}

void fragment() {
	vec3 n = normalize(local_n);
	mat3 turn = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	vec3 east = normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(1e-5, 0.0, 0.0));
	vec3 north = cross(n, east);
	vec4 r = texture(relief, UV);
	vec4 s = texture(slopes, UV) - 0.5;
	vec4 c = texture(country, UV);
	// The map is pinched toward the poles, so the finer grain stops short of them.
	float near_grain = close * smoothstep(0.86, 0.60, abs(n.y));
	float detail = near_grain > 0.01 ? (texture(relief, repeated(UV, 9.0)).g - 0.5) / 0.7 * near_grain : 0.0;
	float fine = (r.g - 0.5) / 0.7 + detail * 0.45;
	float h = (r.r - 0.5) / 0.7 + detail * 0.022;

	// --- land and sea ---
	float cool = 1.0 - smoothstep(0.1, 0.35, heat);
	float bare = (1.0 - smoothstep(0.0, 0.45, air)) * (1.0 - water) * (1.0 - smoothstep(0.1, 0.6, heat));
	float level = mix(-0.75, 0.38, water);
	float wet = smoothstep(0.02, 0.06, water) * (1.0 - smoothstep(0.35, 0.6, heat));
	float up = h - level; // how far above the sea
	float sea = wet * smoothstep(0.012, -0.012, up);
	Marks marks = marks_at(n, east, north, fine, h, 1.0 - air * 0.4);
	vec2 slope = s.xy * mix(1.1, 0.7, air) + s.zw * 2.6 * bare + marks.slope;
	vec3 bump = normalize(n - (east * slope.x + north * slope.y) * (1.0 - sea));

	vec3 ground = mix(low_color, high_color, smoothstep(-0.35, 0.45, h + fine * 0.35)) * (1.0 + fine * 0.55);
	ground = mix(ground, ground * vec3(0.72, 0.70, 0.72), bare * smoothstep(0.05, -0.25, h));
	ground *= 1.0 - marks.ash;

	// --- life ---
	float around = abs(n.y);
	float cold = around + fine * 0.14 + h * 0.10 * (1.0 - sea);
	float frost = smoothstep(0.0, 0.07, cold - mix(1.12, -0.25, ice)) * cool;
	// Rain falls at the middle and in the cool belts. Between them lie the deserts.
	float belt = smoothstep(0.16, 0.34, around) * smoothstep(0.66, 0.46, around);
	float dry = clamp(0.28 + (c.r - 0.5) * 1.9 + belt * 0.38 + up * 0.35, 0.0, 1.0);
	float river = c.g * wet * smoothstep(0.50, 0.15, up) * (1.0 - sea) * (1.0 - frost);
	float patchy = (c.b - 0.5) * 1.6;

	float shore = exp(-pow(up / mix(0.02, 0.085, microbes), 2.0)) + river * 0.7;
	float slime = clamp(shore * 1.5 * smoothstep(-0.42, 0.10, patchy + fine * 0.6 + microbes * 0.45), 0.0, 1.0) * smoothstep(0.0, 0.35, microbes);
	vec3 slime_color = mix(microbe_color, microbe_other, smoothstep(-0.12, 0.16, (c.a - 0.5) * 1.6)) * (1.0 + fine * 0.6);

	float hard = up * 1.7 + dry * 0.85 - river * 0.6 + patchy * 0.22 - fine * 0.25 + smoothstep(0.66, 0.95, around) * 0.45;
	float grown = smoothstep(0.0, 0.20, plants * 1.25 - 0.10 - hard) * smoothstep(0.0, 0.08, plants) * (1.0 - marks.basalt * 0.8);
	vec3 green = mix(leaf_color, grass_color, smoothstep(0.12, 0.72, dry + fine * 0.35 - river * 0.4)) * (1.0 + fine * 0.5);
	// Herds: faint paler lines that wander over the grass.
	float trod = texture(country, repeated(UV, 3.0) + vec2(herd_walk, 0.0)).a;
	float herd = smoothstep(0.022, 0.0, abs(trod - 0.5)) * smoothstep(0.25, 0.6, dry) * animals;
	green = mix(green, green * 1.5 + vec3(0.05, 0.035, 0.015), herd * 0.55);
	// Death comes in patches: leaves first turn to straw, then the ground is ash.
	float dead = smoothstep(-0.25, 0.25, withered * 1.3 - 0.40 - patchy - fine * 0.4) * smoothstep(0.0, 0.1, withered);
	vec3 ruin = mix(vec3(0.135, 0.105, 0.090), vec3(0.30, 0.22, 0.145), smoothstep(-0.25, 0.3, fine + patchy)) * (1.0 + fine * 0.4);
	float touched = clamp(max(grown, smoothstep(0.55, 0.0, hard - 0.35) * dead), 0.0, 1.0);

	ground = mix(ground, slime_color, slime * (1.0 - grown) * 0.9);
	ground = mix(ground, mix(green, ruin, dead), touched);
	ground = mix(ground, vec3(0.050, 0.046, 0.050) * (1.0 + fine * 1.2), marks.basalt * 0.80);
	vec3 deep = mix(sea_color * 0.35, sea_color * 1.5, smoothstep(-0.32, 0.0, up));
	deep = mix(deep, deep * 1.25 + vec3(0.0, 0.025, 0.03), smoothstep(-0.05, 0.0, up) * (1.0 - haze));
	deep = mix(deep, slime_color * 0.75, slime * 0.75);
	ground = mix(ground, deep * 0.8, smoothstep(0.55, 0.95, river) * 0.75);
	vec3 color = mix(ground, deep, sea);

	vec3 snow = vec3(0.74, 0.82, 0.90) * (1.0 + fine * 0.18) - vec3(0.30, 0.18, 0.08) * smoothstep(0.10, 0.0, r.a) * ice;
	// Life that waits under the ice shows only where the ice has cracked.
	snow = mix(snow, slime_color, smoothstep(0.16, 0.03, r.a) * smoothstep(-0.25, 0.15, patchy) * smoothstep(0.0, 0.3, microbes) * smoothstep(0.7, 1.0, ice) * 0.75);
	color = mix(color, snow, frost);

	// --- fire ---
	color = mix(color, vec3(0.030, 0.020, 0.020) * (1.0 + fine), smoothstep(0.0, 0.25, heat) * 0.9);
	float melt = melt_at(heat, r.a, h, fine, marks.ember);
	melt = max(melt, melt_at(marks.flow * 0.42, r.a, h + 0.4, fine, 0.0) * (1.0 - sea));
	melt = max(melt, volcanoes * 0.9 * smoothstep(0.055, 0.010, r.a) * smoothstep(0.24, 0.48, h + fine * 0.5) * (1.0 - sea));
	vec3 glow = molten_glow(melt, fine, r.a);

	// --- light ---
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

	// --- weather ---
	vec3 sky = n;
	float gather = 0.0;
	float hole = 0.0;
	for (int i = 0; i < 3; i++) {
		float power = abs(storms[i].w);
		if (power < 0.01) continue;
		vec3 pole = storms[i].xyz;
		float d = length(n - pole);
		if (d > 0.6) continue;
		float bend = storms[i].w * 5.0 * exp(-d * 11.0);
		sky = sky * cos(bend) + cross(pole, sky) * sin(bend) + pole * dot(pole, sky) * (1.0 - cos(bend));
		float arms = 0.5 + 0.5 * sin(atan(dot(n, normalize(cross(pole, vec3(0.0, 1.0, 0.0)))), dot(n, normalize(cross(cross(pole, vec3(0.0, 1.0, 0.0)), pole)))) * 2.0 + sign(storms[i].w) * log(d + 0.01) * 5.0);
		gather += power * (0.36 * exp(-pow(d / 0.075, 2.0)) + 0.42 * arms * exp(-pow(d / 0.19, 2.0)));
		hole = max(hole, power * 0.8 * smoothstep(0.020, 0.006, d));
	}
	vec2 flat_sky = map_of(sky);
	flat_sky.x += round(UV.x - flat_sky.x); // keeps the map whole where its two ends meet
	vec2 low_at = flat_sky + vec2(cloud_turn, 0.0);
	// Two layers slide past each other, so the weather never repeats while anyone watches.
	float mass = cloud_part(low_at) * 0.85 + cloud_part(vec2(cloud_turn_high - flat_sky.x, flat_sky.y)) * 0.45;
	float from = 0.34 - clouds * 0.40 - 0.9 * smoothstep(0.8, 1.0, clouds);
	float to = 0.64 - clouds * 0.26 - 0.3 * smoothstep(0.8, 1.0, clouds);
	float thick = min(clouds * 1.7, 0.94);
	float cloud = smoothstep(from, to, mass + gather + detail * 0.10) * thick * (1.0 - hole);
	float shadow = smoothstep(from, to, cloud_part(low_at + vec2(0.004, 0.003)) + gather) * thick;
	color *= 1.0 - 0.45 * shadow;

	vec3 lamp = star_color * star_light;
	vec3 result = color * day * lamp;
	vec3 half_way = normalize(sun + eye);
	float toward = max(dot(wn0, half_way), 0.0);
	float shine = pow(toward, 220.0) * 0.30 + pow(toward, 26.0) * 0.09;
	result += lamp * shine * sea * (1.0 - frost) * shade * smoothstep(0.0, 0.1, flat_light) * (1.0 - cloud) * (1.0 - haze * 0.7);
	float soft_day = smoothstep(-0.18, 0.6, flat_light) * shade;
	vec3 dusk = mix(vec3(1.0, 0.50, 0.26), vec3(1.0), smoothstep(-0.05, 0.35, flat_light));
	vec3 cloud_color = mix(vec3(0.93), air_color, max(0.12 + haze * 0.45, grit)) * (0.90 + 0.35 * clamp(mass, -0.5, 0.4));
	result = mix(result, cloud_color * dusk * soft_day * lamp, cloud);
	result += glow * (1.0 - cloud * 0.75);

	float rim = pow(1.0 - max(dot(wn0, eye), 0.0), 3.0);
	float veil = min(air, 1.0) * (0.10 + 0.95 * rim) * 0.85 + haze * 0.34;
	result = mix(result, air_color * dusk * soft_day * lamp, min(veil, 0.95) * smoothstep(-0.2, 0.2, flat_light));
	result = mix(result, vec3(0.20, 0.14, 0.09) * soft_day * lamp, dust * 0.75);

	// --- night ---
	// Going round to the dark side, the eye gets used to it, and starlight is enough to make out the land.
	float dark = smoothstep(0.10, -0.12, flat_light);
	float used = smoothstep(0.15, -0.75, dot(normalize(CAMERA_POSITION_WORLD - centre), normalize(-centre)));
	vec3 pale = mix(color, vec3(0.75), cloud * 0.8);
	result += vec3(0.012, 0.015, 0.022) * (0.10 + pale) * star_light * (1.0 + used * dark * 7.0);
	for (int i = 0; i < 4; i++) {
		if (bolts[i].w <= 0.0) continue;
		float d = length(n - bolts[i].xyz);
		float flash = exp(-pow(d / 0.022, 2.0)) * 1.8 + exp(-pow(d / 0.10, 2.0)) * (0.12 + 0.75 * cloud);
		result += vec3(0.62, 0.74, 1.0) * flash * bolts[i].w * (0.12 + 0.88 * dark);
	}
	ALBEDO = result + grain(FRAGCOORD.xy) * 0.25;
}
