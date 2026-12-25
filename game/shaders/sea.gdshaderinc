// Shared by everything under water: cheap noise and the dancing light from the surface.
float hash13(vec3 i) {
	i = fract(i * vec3(0.1031, 0.1030, 0.0973));
	i += dot(i, i.yzx + 33.33);
	return fract((i.x + i.y) * i.z);
}
// 64 x 64 x 64 random values, made in Coat.noise(); one texture read instead of eight hashes.
uniform sampler3D random_block : filter_linear, repeat_enable;
float noise13(vec3 x) {
	vec3 f = fract(x);
	return textureLod(random_block, (floor(x) + 0.5 + f * f * (3.0 - 2.0 * f)) / 64.0, 0.0).r;
}
// The same with three independent numbers for the price of one.
uniform sampler3D random_trio : filter_linear, repeat_enable;
vec3 noise33(vec3 x) {
	vec3 f = fract(x);
	return textureLod(random_trio, (floor(x) + 0.5 + f * f * (3.0 - 2.0 * f)) / 64.0, 0.0).rgb;
}
// Bright threads of light where waves far above focus the sun.
float caustic(vec2 p, float time) {
	p *= 0.62;
	float light = 0.0;
	for (int k = 0; k < 2; k++) {
		float t = time * (0.55 + 0.17 * float(k)) + float(k) * 7.0;
		vec2 q = p * (1.0 + 0.55 * float(k)) + vec2(float(k) * 3.7, 1.3);
		q += 0.55 * sin(q.yx * 1.7 + vec2(t, -t * 0.8)) + 0.30 * sin(q.yx * 3.1 + vec2(-t * 1.2, t * 0.9));
		float w = sin(q.x * 2.1 + t * 0.5) * sin(q.y * 2.3 - t * 0.4);
		light += pow(1.0 - abs(w), 9.0);
	}
	return light * 0.5;
}
