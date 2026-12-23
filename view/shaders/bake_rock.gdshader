shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Paints one solid world's relief into a texture, once, so the globe itself is cheap to draw.
#include "res://view/shaders/noise.gdshaderinc"

uniform vec3 offset;
// 0: height, fine grain, cloud, cracks. 1: slope of the land (rg), slope of the craters (ba).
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
