shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// Debris from a collision. INSTANCE_CUSTOM: direction, speed. Everything follows from age.
uniform float age = 0.0; // 0 to 1
uniform float reach = 2.0;
uniform float size = 0.004;
varying vec3 tone;
void vertex() {
	vec3 dir = INSTANCE_CUSTOM.xyz;
	float speed = INSTANCE_CUSTOM.w;
	vec3 mid = MODEL_MATRIX[3].xyz + dir * reach * speed * (1.0 - pow(1.0 - age, 2.5));
	vec4 seen = VIEW_MATRIX * vec4(mid, 1.0);
	float px = 2.0 * -seen.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	seen.xy += VERTEX.xy * 2.0 * clamp(size * (1.3 - speed), px * 0.9, px * 3.5);
	POSITION = PROJECTION_MATRIX * seen;
	float cool = clamp(age * (0.8 + speed), 0.0, 1.0);
	tone = mix(vec3(1.0, 0.72, 0.35), vec3(0.5, 0.05, 0.01), cool) * (1.0 - cool) * 2.4;
}
void fragment() {
	ALBEDO = tone * smoothstep(1.0, 0.0, length(UV * 2.0 - 1.0));
}
