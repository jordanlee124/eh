shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Paints a gas giant's cloud belts: r picks the colour, g is fine streaks, b is small storms, a is the great one.
#include "res://view/shaders/noise.gdshaderinc"

uniform vec3 offset;
uniform float bands = 6.0;

vec3 spin(vec3 n, vec3 axis, float a) {
	return n * cos(a) + cross(axis, n) * sin(a) + axis * dot(axis, n) * (1.0 - cos(a));
}

void fragment() {
	float lon = UV.x * 6.2831853;
	float lat = (0.5 - UV.y) * 3.14159265;
	vec3 n = vec3(sin(lon) * cos(lat), sin(lat), cos(lon) * cos(lat));
	float oval = 0.0;
	float great = 0.0;
	// A few whirlpools, one of them large.
	for (int i = 0; i < 9; i++) {
		vec3 h = hash_unit(ivec3(offset * 7.0) + ivec3(i * 17, i * 5, 3));
		float slat = i == 0 ? mix(-0.45, -0.25, h.x) : (h.x - 0.5) * 1.9;
		float slon = h.y * 6.2831853;
		vec3 centre = vec3(sin(slon) * cos(slat), sin(slat), cos(slon) * cos(slat));
		float size = i == 0 ? 0.24 : 0.05 + 0.07 * h.z;
		vec3 d = (n - centre) * vec3(1.0, 1.75, 1.0);
		float r = length(d) / size;
		n = normalize(spin(n, centre, 3.6 * exp(-r * r * 1.6) * (slat < 0.0 ? 1.0 : -1.0)));
		float spot = exp(-pow(r, 4.0) * 1.3);
		if (i == 0) great = spot;
		else oval = max(oval, spot * 0.65);
	}
	vec3 q = n + offset;
	vec3 stretch = vec3(1.0, 5.0, 1.0);
	float push = fbm(q * stretch * 1.3, 4);
	float curl = fbm(q * stretch * 3.0 + push * 2.2 + 11.0, 5);
	float y = n.y + push * 0.05 + curl * 0.022;
	float belt = noise3(vec3(offset.x, y * bands, offset.z)) * 0.9 + noise3(vec3(offset.z, y * bands * 2.7, 4.2)) * 0.45;
	float streak = fbm(q * vec3(2.0, 26.0, 2.0) + curl * 1.5, 5);
	COLOR = vec4(clamp(belt + curl * 0.10 + 0.5, 0.0, 1.0), streak * 0.7 + 0.5, oval, great);
}
