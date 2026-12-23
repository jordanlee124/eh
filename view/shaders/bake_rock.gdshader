shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Paints one solid world's relief into a texture, once, so the globe itself is cheap to draw.
#include "res://view/shaders/noise.gdshaderinc"

uniform vec3 offset;
// 0: height, fine grain, cloud, cracks. 1: slope of the land (rg), slope of the craters (ba).
// 2, only for worlds that may come alive: dryness, rivers, patches, and a second set of patches.
uniform int layer = 0;

float land(vec3 q) {
	vec3 warp = vec3(noise3(q * 2.0 + 3.3), noise3(q * 2.0 + 9.1), noise3(q * 2.0 + 21.7));
	return fbm(q * 1.5 + warp * 0.55, 7);
}

float craters(vec3 q) {
	float sum = 0.0;
	float scale = 2.6;
	float amp = 1.0;
	for (int o = 0; o < 4; o++) {
		vec3 p = q * scale + float(o) * 13.7;
		ivec3 cell = ivec3(floor(p));
		for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
			ivec3 c = cell + ivec3(x, y, z);
			vec3 h = hash_unit(c);
			float r = 0.18 + 0.36 * h.x * h.x;
			float d = length(vec3(c) + 0.2 + 0.6 * h.zxy - p) / r;
			if (d < 1.6) {
				float bowl = min(d * d - 1.0, 0.0) * 0.75 + 0.28 * exp(-pow((d - 1.0) / 0.2, 2.0));
				sum += amp * r * bowl * smoothstep(1.6, 1.2, d) * step(0.35, h.y);
			}
		}
		scale *= 2.1;
		amp *= 0.5;
	}
	return sum;
}

void fragment() {
	float lon = UV.x * 6.2831853;
	float lat = (0.5 - UV.y) * 3.14159265;
	vec3 n = vec3(sin(lon) * cos(lat), sin(lat), cos(lon) * cos(lat));
	vec3 q = n + offset;
	if (layer == 0) {
		float h = land(q);
		float fine = fbm(q * 7.0 + 31.0, 5);
		vec3 swirl = vec3(noise3(q * 1.6 + 40.0), noise3(q * 1.6 + 50.0), noise3(q * 1.6 + 60.0));
		float cloud = fbm((q + swirl * 0.7) * vec3(1.9, 3.6, 1.9) + 70.0, 6);
		float crack = abs(fbm(q * 2.6 + swirl * 0.4 + 5.0, 5));
		COLOR = vec4(h * 0.7 + 0.5, fine * 0.7 + 0.5, cloud * 0.7 + 0.5, crack * 2.0);
	} else if (layer == 2) {
		float dryness = fbm(q * 1.3 + 55.0, 4);
		vec3 bend = vec3(noise3(q * 5.0 + 3.0), noise3(q * 5.0 + 13.0), noise3(q * 5.0 + 23.0)) * 0.22;
		// Rivers run along the creases of a rough surface, big ones first, then what feeds them.
		float main = abs(fbm(q * 1.9 + bend + 33.0, 3));
		float feeder = abs(fbm(q * 5.6 + bend * 1.6 + 63.0, 3));
		float river = max(exp(-pow(main / 0.016, 2.0)), 0.60 * exp(-pow(feeder / 0.022, 2.0)) * smoothstep(0.17, 0.03, main));
		river *= smoothstep(-0.12, 0.10, noise3(q * 2.7 + 110.0)); // broken up, or they would close into rings
		COLOR = vec4(dryness * 0.7 + 0.5, river, fbm(q * 3.1 + 80.0, 5) * 0.7 + 0.5, fbm(q * 2.2 + bend + 90.0, 4) * 0.7 + 0.5);
	} else {
		vec3 east = normalize(vec3(cos(lon), 0.0, -sin(lon)));
		vec3 north = cross(n, east);
		float e = 0.004;
		float h = land(q);
		float c = craters(q);
		vec2 slope = vec2(land(q + east * e) - h, land(q + north * e) - h) / e;
		vec2 pit = vec2(craters(q + east * e) - c, craters(q + north * e) - c) / e;
		COLOR = vec4(slope * 0.12 + 0.5, pit * 0.2 + 0.5);
	}
}
