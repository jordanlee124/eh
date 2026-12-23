shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// Background stars, always a set number of pixels wide. COLOR holds tint, INSTANCE_CUSTOM.x size.
varying vec3 tone;
uniform float dim = 1.0;
void vertex() {
	vec3 far = (VIEW_MATRIX * vec4(INSTANCE_CUSTOM.xyz, 0.0)).xyz;
	vec4 p = PROJECTION_MATRIX * vec4(far * 400.0, 1.0);
	float size = INSTANCE_CUSTOM.w * max(VIEWPORT_SIZE.y / 1080.0, 0.6);
	p.xy += VERTEX.xy * 2.0 * size * 2.0 / VIEWPORT_SIZE * p.w;
	POSITION = p;
	tone = COLOR.rgb * dim * 2.1;
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = tone * pow(max(1.0 - r, 0.0), 2.2);
}
