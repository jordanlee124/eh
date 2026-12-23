shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// The thin bright line of air around a world. Drawn on a shell slightly larger than the globe.
#include "res://view/shaders/dither.gdshaderinc"
uniform vec3 star_color : source_color = vec3(1.0);
uniform float star_light = 1.0;
uniform vec3 air_color : source_color = vec3(0.4, 0.6, 1.0);
uniform float amount = 1.0;
uniform float glow = 0.0;
uniform vec3 centre;
uniform float radius = 1.0;
varying vec3 place;
void vertex() { place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 ray = normalize(place - CAMERA_POSITION_WORLD);
	vec3 rel = centre - CAMERA_POSITION_WORLD;
	vec3 near = CAMERA_POSITION_WORLD + ray * dot(rel, ray) - centre;
	float d = length(near);
	float high = max(d / radius - 1.0, 0.0);
	float facing = dot(near / max(d, 1e-5), normalize(-centre));
	float day = smoothstep(-0.30, 0.45, facing);
	float edge = smoothstep(0.115, 0.05, high);
	float behind = pow(max(dot(ray, normalize(-CAMERA_POSITION_WORLD)), 0.0), 10.0);
	vec3 dusk = mix(vec3(1.0, 0.45, 0.22), vec3(1.0), smoothstep(-0.1, 0.35, facing));
	vec3 c = air_color * dusk * star_color * star_light * day * exp(-high / 0.017) * amount * 0.75;
	c += mix(air_color, vec3(1.0, 0.62, 0.34), 0.55) * star_color * star_light * behind * exp(-high / 0.013) * amount * 2.2;
	c += vec3(1.0, 0.22, 0.05) * glow * exp(-high / 0.03) * 0.35;
	ALBEDO = c * edge + grain(FRAGCOORD.xy) * 0.2 * edge;
}
