shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// The line a world leaves behind it. UV.x is how far round the orbit, 0 to 1.
uniform float head = 0.0;
uniform float amount = 1.0;
uniform vec3 color : source_color = vec3(0.45, 0.55, 0.75);
void fragment() {
	float behind = fract(head - UV.x);
	ALBEDO = color * (0.10 + 0.55 * pow(1.0 - behind, 3.0)) * amount;
}
