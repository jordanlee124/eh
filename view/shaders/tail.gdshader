shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// A comet's tail: a strip that turns to face the camera. UV.x runs along it, UV.y across.
#include "res://view/shaders/dither.gdshaderinc"
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 head;
uniform vec3 away = vec3(1.0, 0.0, 0.0);
uniform vec3 lag = vec3(0.0); // how far the far end bends back along the orbit
uniform float reach = 4.0;
uniform float head_width = 0.05;
uniform float end_width = 0.7;
uniform float streaks = 0.5;
uniform float power = 1.0;
uniform float clock = 0.0;
uniform vec3 color : source_color = vec3(0.5, 0.7, 1.0);
void vertex() {
	float t = UV.x;
	vec3 at = head + away * reach * t + lag * t * t;
	vec3 along = normalize(away * reach + lag * 2.0 * t);
	vec3 side = normalize(cross(along, CAMERA_POSITION_WORLD - at));
	at += side * (UV.y - 0.5) * 2.0 * mix(head_width, end_width, pow(t, 0.8));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}
void fragment() {
	float across = abs(UV.y * 2.0 - 1.0);
	float body = pow(max(1.0 - across * across, 0.0), 2.0);
	float thread = texture(cloud, vec2(UV.x * 0.35 - clock * 216.0 / 7200.0, (UV.y - 0.5) * 1.3 + 0.2)).r;
	float fade = pow(1.0 - UV.x, 2.2);
	ALBEDO = color * body * fade * mix(1.0, thread * 1.9, streaks * smoothstep(0.0, 0.2, UV.x)) * power + grain(FRAGCOORD.xy) * 0.2 * body * fade;
}
