shader_type canvas_item;
// Behind the screens without a 3D scene: a reef tank at night, all of it out of focus. Never brighter than what is read over it.
uniform vec2 room = vec2(1920.0, 1080.0);

float blob(vec2 p, vec2 at, float reach) {
	float d = length(p - at) / reach;
	return exp(-d * d * 2.2);
}

float hash(float n) { return fract(sin(n * 91.7) * 4375.5); }

void fragment() {
	vec2 p = UV * vec2(room.x / room.y, 1.0);
	float wide = room.x / room.y;
	vec3 c = mix(vec3(0.075, 0.075, 0.24), vec3(0.028, 0.020, 0.085), smoothstep(0.0, 0.75, UV.y));
	// Colonies glowing at the edges; the middle stays calm.
	float breath = 0.85 + 0.15 * sin(TIME * 0.35);
	c += vec3(0.30, 0.03, 0.30) * blob(p, vec2(0.02, 1.06), 0.62) * breath;
	c += vec3(0.00, 0.20, 0.24) * blob(p, vec2(wide - 0.05, 1.10), 0.60) * (1.7 - breath);
	c += vec3(0.05, 0.10, 0.34) * blob(p, vec2(wide * 0.72, -0.12), 0.72);
	c += vec3(0.20, 0.04, 0.26) * blob(p, vec2(wide + 0.05, 0.18), 0.42) * breath;
	// Lamps and polyps far behind.
	for (int k = 0; k < 26; k++) {
		float n = float(k);
		vec2 at = vec2(hash(n) * wide, 1.02 - 0.26 * hash(n + 40.0) * hash(n + 7.0));
		at += 0.010 * vec2(sin(TIME * 0.3 + n), cos(TIME * 0.23 + n * 2.0));
		float r = 0.012 + 0.030 * hash(n + 80.0);
		float disc = 1.0 - smoothstep(r * 0.86, r, length(p - at));
		vec3 tone = 0.55 + 0.45 * cos(6.283 * (hash(n + 120.0) * 0.62 + vec3(0.95, 0.42, 0.62)));
		c += tone * disc * 0.055 * (0.7 + 0.3 * sin(TIME * 0.6 + n * 1.9));
	}
	// Shafts from the surface.
	float slant = p.x + p.y * 0.22;
	float comb = sin(slant * 9.0 + TIME * 0.10) * sin(slant * 23.0 - TIME * 0.07);
	c += vec3(0.05, 0.10, 0.20) * max(comb, 0.0) * (1.0 - smoothstep(0.0, 0.8, UV.y)) * 0.6;
	// Fine lines of a screen, and grain against banding.
	c *= 0.965 + 0.035 * step(0.5, fract(FRAGCOORD.y * 0.25));
	c += (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5) - 0.5) / 160.0;
	COLOR = vec4(c, 1.0);
}
