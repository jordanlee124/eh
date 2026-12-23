// Shared by the bakers and the star. Integer hashing gives the same pattern on every device.
uint hash_u(uvec3 p) {
	uint h = p.x * 374761393u + p.y * 668265263u + p.z * 2147483647u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return h ^ (h >> 16u);
}

vec3 hash_dir(ivec3 p) {
	uint h = hash_u(uvec3(p + 32768));
	float z = float(h & 1023u) / 511.5 - 1.0;
	float a = float((h >> 10u) & 4095u) / 4096.0 * 6.2831853;
	return vec3(sqrt(max(0.0, 1.0 - z * z)) * vec2(cos(a), sin(a)), z);
}

vec3 hash_unit(ivec3 p) {
	uint h = hash_u(uvec3(p + 32768));
	return vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1023.0;
}

float noise3(vec3 p) {
	vec3 cell = floor(p);
	ivec3 i = ivec3(cell);
	vec3 f = p - cell;
	vec3 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float x00 = mix(dot(hash_dir(i), f), dot(hash_dir(i + ivec3(1, 0, 0)), f - vec3(1, 0, 0)), u.x);
	float x10 = mix(dot(hash_dir(i + ivec3(0, 1, 0)), f - vec3(0, 1, 0)), dot(hash_dir(i + ivec3(1, 1, 0)), f - vec3(1, 1, 0)), u.x);
	float x01 = mix(dot(hash_dir(i + ivec3(0, 0, 1)), f - vec3(0, 0, 1)), dot(hash_dir(i + ivec3(1, 0, 1)), f - vec3(1, 0, 1)), u.x);
	float x11 = mix(dot(hash_dir(i + ivec3(0, 1, 1)), f - vec3(0, 1, 1)), dot(hash_dir(i + ivec3(1, 1, 1)), f - vec3(1, 1, 1)), u.x);
	return mix(mix(x00, x10, u.y), mix(x01, x11, u.y), u.z);
}

float fbm(vec3 p, int octaves) {
	float sum = 0.0;
	float amp = 1.0;
	for (int o = 0; o < octaves; o++) {
		sum += amp * noise3(p);
		p = p * 2.03 + 17.1;
		amp *= 0.5;
	}
	return sum;
}
