// The same bands are used to draw a ring and to draw its shadow on the planet.
float ring_hash(float x) { return fract(sin(x * 127.1) * 43758.5453); }
float ring_noise(float x) {
	float i = floor(x);
	float f = x - i;
	return mix(ring_hash(i), ring_hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}
// t runs 0 to 1 from the inner edge to the outer, blur is how much of t one pixel covers.
float ring_density(float t, float seed, float blur) {
	float d = 0.0;
	d += 0.55 * ring_noise(t * 7.0 + seed);
	d += 0.35 * mix(ring_noise(t * 31.0 + seed * 3.0), 0.5, smoothstep(0.01, 0.04, blur));
	d += 0.25 * mix(ring_noise(t * 130.0 + seed * 7.0), 0.5, smoothstep(0.003, 0.01, blur));
	float gap = 0.62 + 0.12 * ring_hash(seed);
	d *= smoothstep(0.012, 0.022 + blur, abs(t - gap));
	return clamp(d * 1.25 - 0.2, 0.0, 1.0) * smoothstep(0.0, 0.10, t) * smoothstep(1.0, 0.96, t);
}
