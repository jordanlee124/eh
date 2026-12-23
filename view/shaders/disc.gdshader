shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Glowing gas in the plane where planets form. Growing planets sweep dark lanes through it.
#include "res://view/shaders/dither.gdshaderinc"
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform float amount = 0.0;
uniform float clock = 0.0;
uniform float star_power = 0.0;
uniform float shelf = 0.0; // which slice of the stack this is
uniform vec3 star_color : source_color = vec3(1.0, 0.8, 0.5);
uniform vec3 far_color : source_color = vec3(0.32, 0.20, 0.34);
uniform vec3 near_color : source_color = vec3(1.0, 0.50, 0.20);
uniform vec4 lanes[10]; // distance, half width, depth, angle of the planet
uniform float reach = 19.0;
varying vec3 at;
void vertex() { at = VERTEX; }
float swirl(float r, float a, float phase) {
	float turned = a + phase * 2.6 / pow(r, 1.2) * 6.0 + log(r) * 2.6;
	vec2 uv = vec2(turned / 6.2831853 * 2.0, log(r) * 0.9 + shelf * 0.31);
	return texture(cloud, uv).r * 0.65 + texture(cloud, uv * vec2(3.0, 3.1) + 0.37).r * 0.35;
}
void fragment() {
	float r = length(at.xz);
	float a = atan(at.z, at.x);
	float p1 = fract(clock * 80.0 / 7200.0);
	float p2 = fract(clock * 80.0 / 7200.0 + 0.5);
	float gas = mix(swirl(r, a, p1 - 0.5), swirl(r, a, p2 - 0.5), abs(p1 * 2.0 - 1.0));
	gas = smoothstep(0.22 + abs(shelf) * 0.2, 0.85, gas);
	float lane = 1.0;
	for (int i = 0; i < 10; i++) {
		if (lanes[i].z <= 0.0) continue;
		float off = (r - lanes[i].x) / lanes[i].y;
		lane *= 1.0 - lanes[i].z * exp(-off * off);
	}
	float body = smoothstep(1.0, 2.2, r) * smoothstep(reach, reach * 0.35, r) / (0.6 + r * 0.075);
	vec3 c = mix(near_color, far_color, smoothstep(1.5, 9.0, r)) * (0.25 + star_power);
	c += star_color * star_power * 0.55 * exp(-r * 0.35);
	vec3 view_dir = normalize(VIEW);
	float slant = 0.35 + 0.65 * abs(dot(view_dir, normalize(NORMAL)));
	ALBEDO = c * gas * lane * body * amount * slant * exp(-shelf * shelf * 1.6) * 0.75 + grain(FRAGCOORD.xy) * 0.2 * body;
}
