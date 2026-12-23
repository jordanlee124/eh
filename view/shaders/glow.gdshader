shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// Soft light around the star, worlds seen from far away, and flashes. Always faces the camera.
#include "res://view/shaders/dither.gdshaderinc"
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.5);
uniform float power = 1.0;
uniform float core = 0.1; // radius of the bright body, as a share of the quad
uniform float rays = 0.0;
uniform float turn = 0.0;
uniform float tightness = 1.0;
void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec4 mid = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	MODELVIEW_MATRIX = mat4(vec4(size.x, 0, 0, 0), vec4(0, size.y, 0, 0), vec4(0, 0, 1, 0), mid);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float spikes = 1.0 + rays * (0.5 * sin(a * 7.0 + turn) * sin(a * 3.0 - turn * 0.7) + 0.35 * sin(a * 17.0 - turn * 1.3) * sin(a * 5.0 + 2.0));
	float d = max(r - core, 0.0) / (1.0 - core);
	float near = exp(-d * 15.0 * tightness / spikes);
	float wide = 0.17 * exp(-d * 4.2) / (1.0 + 30.0 * d * d * tightness);
	float fade = smoothstep(1.0, 0.35, r);
	vec3 c = mix(color, vec3(1.0), near * 0.45 * smoothstep(0.1, 0.6, color.g)) * (near * 0.8 + wide) * fade * power;
	ALBEDO = c + grain(FRAGCOORD.xy) * 0.35 * fade;
}
