// The star sits at the centre of the scene and is the only lamp, so light and shadow are worked out by hand.
uniform vec3 star_color : source_color = vec3(1.0, 0.95, 0.88);
uniform float star_light = 1.0;
// Moons and planets that can throw a shadow here: xyz place, w radius.
uniform vec4 blockers[4];

float eclipse(vec3 place) {
	float light = 1.0;
	vec3 to_star = -place;
	float far = length(to_star);
	vec3 dir = to_star / far;
	for (int i = 0; i < 4; i++) {
		if (blockers[i].w <= 0.0) continue;
		vec3 rel = blockers[i].xyz - place;
		float along = dot(rel, dir);
		if (along <= 0.0 || along >= far) continue;
		float miss = length(rel - dir * along);
		float soft = blockers[i].w * 0.35 + along * 0.03;
		light *= mix(0.04, 1.0, smoothstep(blockers[i].w - soft, blockers[i].w + soft, miss));
	}
	return light;
}
