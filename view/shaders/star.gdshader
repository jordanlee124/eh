shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://view/shaders/noise.gdshaderinc"
uniform vec3 color : source_color = vec3(1.0, 0.85, 0.6);
uniform float power = 1.0;
uniform float age = 0.0;
varying vec3 local_n;
void vertex() { local_n = normalize(VERTEX); }
void fragment() {
	vec3 n = normalize(local_n);
	float slow = age * 0.05;
	float big = noise3(n * 3.0 + vec3(0.0, slow, 0.0));
	float cells = noise3(n * 9.0 + big * 1.4 + vec3(slow * 2.0, 0.0, 0.0)) + 0.6 * noise3(n * 22.0 - vec3(0.0, slow * 4.0, 0.0));
	float spots = smoothstep(0.28, 0.46, noise3(n * 2.4 + vec3(7.0, 0.0, slow * 0.5))) * (1.0 - abs(n.y));
	float edge = max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
	vec3 hot = mix(color, vec3(1.0), mix(0.12, 0.80, smoothstep(0.15, 0.6, color.g)));
	vec3 cool = color * vec3(1.0, 0.80, 0.62);
	vec3 c = mix(cool, hot, clamp(pow(edge, 0.45) + 0.12 + cells * 0.42 - spots * 0.5, 0.0, 1.0));
	vec3 ember = vec3(0.75, 0.13, 0.03) * (0.6 + cells * 0.6 + edge * 0.7);
	ALBEDO = mix(ember, c, smoothstep(0.25, 0.8, power));
}
