shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Curtains of light round the magnetic poles, seen only against the night.
uniform float amount = 0.0;
uniform float drift = 0.0; // 0 to 1, and round again
uniform vec3 low_light : source_color = vec3(0.20, 1.0, 0.45);
uniform vec3 high_light : source_color = vec3(0.55, 0.20, 0.90);
uniform vec3 centre;
varying vec3 place;

float wave(float a) {
	float d = drift * 6.2831853;
	return sin(a * 3.0 + d) * 0.5 + sin(a * 7.0 - d * 3.0) * 0.3 + sin(a * 16.0 + d * 5.0) * 0.12;
}

void vertex() {
	// UV.x runs round the pole, UV.y up the curtain. The foot of the curtain folds as it drifts.
	float a = UV.x * 6.2831853;
	float side = sign(VERTEX.y);
	float reach = 0.40 + 0.055 * wave(a + side) + 0.05 * sin(a + side * 1.3);
	vec3 way = normalize(vec3(sin(a) * reach, side * sqrt(1.0 - reach * reach), cos(a) * reach));
	VERTEX = way * mix(1.008, 1.115, UV.y);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = UV.x * 6.2831853;
	float d = drift * 6.2831853;
	float rays = 0.55 + 0.25 * sin(a * 41.0 + 5.0 * sin(a * 9.0 + d * 4.0)) + 0.15 * sin(a * 97.0 - d * 9.0);
	float gaps = smoothstep(-0.55, 0.45, sin(a * 2.0 + d * 2.0) * 0.6 + sin(a * 5.0 - d) * 0.5);
	float tall = smoothstep(0.0, 0.10, UV.y) * exp(-UV.y * mix(4.5, 1.8, rays));
	float night = smoothstep(0.12, -0.22, dot(normalize(place - centre), normalize(-place)));
	vec3 color = mix(low_light, high_light, smoothstep(0.10, 0.75, UV.y));
	ALBEDO = color * tall * rays * gaps * night * amount * 1.6;
}
