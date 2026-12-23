// What every solid world shares: the marks its story has left, and rock hot enough to glow.
// The marks are newest first. xyz points at the middle, w is the size.
uniform vec4 scars[6];
uniform float scar_glow[6];
uniform float scar_lava[6]; // 1 for a plain of old lava, 0 for a crater

struct Marks {
	vec2 slope;
	float ash;
	float ember;
	float basalt;
	float flow; // lava that is still hot
};

Marks marks_at(vec3 n, vec3 east, vec3 north, float fine, float h, float soften) {
	Marks m = Marks(vec2(0.0), 0.0, 0.0, 0.0, 0.0);
	for (int i = 0; i < 6; i++) {
		if (scars[i].w <= 0.0) continue;
		vec3 off = n - scars[i].xyz;
		float far = length(off) / scars[i].w;
		if (far > 3.2) continue;
		if (scar_lava[i] > 0.5) {
			// Lava runs downhill, so the edge of the plain follows the land.
			float edge = smoothstep(1.15, 0.85, far * (1.0 + fine * 0.9) + h * 1.3);
			m.basalt = max(m.basalt, edge);
			m.flow = max(m.flow, scar_glow[i] * edge);
			continue;
		}
		float d = far * (1.0 + fine * 0.35);
		vec3 way = normalize(off + vec3(1e-5));
		float wall = exp(-pow((d - 0.88) / 0.16, 2.0)) - 0.8 * exp(-pow((d - 1.14) / 0.16, 2.0));
		m.slope += vec2(dot(way, east), dot(way, north)) * wall * 0.9 * soften;
		m.ash = max(m.ash, smoothstep(1.0, 0.75, d) * 0.45 + smoothstep(2.6, 1.0, d) * 0.2 * smoothstep(-0.1, 0.3, fine));
		m.ember = max(m.ember, scar_glow[i] * smoothstep(1.25, 0.2, d));
	}
	return m;
}

// Dark crust floats on glow, and the cracks widen with heat.
float melt_at(float heat, float crack, float h, float fine, float ember) {
	float open = mix(0.02, 0.95, heat * heat);
	float melt = smoothstep(open, open * 0.15, crack + max(h, 0.0) * 0.5) * smoothstep(0.02, 0.2, heat);
	melt = max(melt, smoothstep(0.55, 1.0, heat) * smoothstep(0.25, -0.35, h + fine * 0.3));
	return max(melt, ember * smoothstep(0.75, 0.15, crack - ember * 0.5));
}

vec3 molten_glow(float melt, float fine, float crack) {
	float swell = clamp(0.62 + fine * 0.9 + (0.5 - crack) * 0.5, 0.0, 1.0);
	return mix(vec3(0.42, 0.022, 0.003), vec3(1.0, 0.40, 0.08), melt * melt * swell) * melt * (0.55 + swell * 0.8);
}
