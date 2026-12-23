shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://view/shaders/light.gdshaderinc"
#include "res://view/shaders/ring_bands.gdshaderinc"
#include "res://view/shaders/dither.gdshaderinc"
uniform float seed = 1.0;
uniform float amount = 1.0;
uniform float inner = 1.3;
uniform float outer = 2.3;
uniform vec3 tint : source_color = vec3(0.86, 0.78, 0.66);
uniform vec3 centre;
uniform float planet_radius = 1.0;
varying vec3 flat_place;
varying vec3 place;
void vertex() {
	flat_place = VERTEX;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float t = (length(flat_place.xz) - inner) / (outer - inner);
	float d = ring_density(clamp(t, 0.0, 1.0), seed, fwidth(t));
	vec3 sun = normalize(-place);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - place);
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	// The planet's shadow falls across the ring.
	vec3 rel = centre - place;
	float along = dot(rel, sun);
	float miss = length(rel - sun * along);
	float shade = along > 0.0 ? smoothstep(planet_radius * 0.97, planet_radius * 1.05, miss) : 1.0;
	float same_side = step(0.0, dot(eye, up) * dot(sun, up));
	float through = pow(max(dot(-eye, sun), 0.0), 6.0);
	float bright = mix(0.30 + 0.5 * (1.0 - d), 0.85, same_side) + through * 1.3 * (1.0 - d * 0.5);
	vec3 c = mix(tint, tint * vec3(0.72, 0.66, 0.62), ring_noise(t * 11.0 + seed * 5.0));
	ALBEDO = c * star_color * star_light * bright * mix(0.015, 1.0, shade * eclipse(place)) + grain(FRAGCOORD.xy) * 0.2;
	ALPHA = d * amount * 0.92;
}
