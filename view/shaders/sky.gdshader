shader_type sky;
// Near-black, with the faintest band of a galaxy.
uniform sampler2D cloud : repeat_enable, filter_linear;
uniform float dim = 1.0;
#include "res://view/shaders/dither.gdshaderinc"
void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 pole = normalize(vec3(0.42, 0.72, 0.55));
	float off = dot(d, pole);
	vec3 side = normalize(cross(pole, vec3(0.0, 0.0, 1.0)));
	float along = atan(dot(d, cross(pole, side)), dot(d, side)) / 6.2831853;
	float n = texture(cloud, vec2(along * 3.0, off * 0.9)).r;
	float fine = texture(cloud, vec2(along * 8.0, off * 2.7 + 0.4)).r;
	float band = exp(-off * off * 18.0) * smoothstep(0.15, 0.9, n * 0.65 + fine * 0.35);
	float lane = smoothstep(0.02, 0.12, abs(off + (n - 0.5) * 0.22));
	vec3 c = mix(vec3(0.030, 0.037, 0.066), vec3(0.092, 0.072, 0.072), fine) * band * mix(0.35, 1.0, lane);
	COLOR = (c + vec3(0.0006, 0.0008, 0.0016)) * dim + grain(FRAGCOORD.xy) * 0.25;
}
