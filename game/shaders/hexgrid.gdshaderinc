// Tactical overlay projected straight onto the ground.
uniform sampler2D board_map : filter_nearest;   // r move, g attack, b danger, a area
uniform sampler2D board_mark : filter_nearest;  // r on board, g hover, b direction of the current, a path
uniform float overlay_strength = 1.0;
uniform vec3 side_light = vec3(1.0, 0.55, 0.03);   // whoever is playing
uniform vec4 active_spot = vec4(0.0);               // x, z, strength of the light under whoever acts
uniform vec3 active_light = vec3(1.0, 0.55, 0.03);
const vec2 BOARD = vec2(32.0, 16.0);

vec2 hex_round(vec2 h) {
	vec3 c = vec3(h.x, h.y, -h.x - h.y);
	vec3 r = round(c);
	vec3 d = abs(r - c);
	if (d.x > d.y && d.x > d.z) r.x = -r.y - r.z;
	else if (d.y > d.z) r.y = -r.x - r.z;
	return r.xy;
}
vec2 hex_center(vec2 h) { return vec2(1.7320508 * (h.x + h.y * 0.5), 1.5 * h.y); }
vec2 hex_uv(vec2 h) { return (h + BOARD * 0.5 + 0.5) / BOARD; }

// Returns rgb light to add and, in a, how much of the ground to keep.
vec4 hex_overlay(vec2 p, float time) {
	vec2 cell = hex_round(vec2(0.57735027 * p.x - p.y / 3.0, 0.6666667 * p.y));
	vec2 local = p - hex_center(cell);
	vec4 map = texture(board_map, hex_uv(cell));
	vec4 mark = texture(board_mark, hex_uv(cell));
	vec2 dirs[6] = {vec2(1, 0), vec2(0, 1), vec2(-1, 1), vec2(-1, 0), vec2(0, -1), vec2(1, -1)};
	float aa = max(fwidth(p.x), 0.004) * 1.2;
	float nearest = 1.0;
	for (int i = 0; i < 6; i++) nearest = min(nearest, 0.8660254 - dot(local, normalize(hex_center(dirs[i]))));
	float grid = (1.0 - smoothstep(0.016, 0.016 + aa * 1.8, nearest)) * mark.r;
	float pulse = 0.5 + 0.5 * sin(time * 4.0);
	vec3 light = vec3(0.0);
	float keep = 1.0;
	light += vec3(0.50, 0.85, 0.80) * grid * 0.05;
	keep -= grid * 0.38;
	// Only soft tints live in the sand; the outlines are BoardLines above it.
	light += side_light * map.r * 0.085;
	light += vec3(0.95, 0.05, 0.02) * map.b * 0.22;
	keep -= map.b * 0.25;
	light += vec3(1.0, 0.86, 0.62) * map.g * (0.10 + 0.05 * pulse);
	light += vec3(1.0, 0.86, 0.62) * map.a * 0.16;
	light += vec3(1.0, 0.90, 0.60) * mark.a * (1.0 - smoothstep(0.10, 0.13, length(local))) * 0.9;
	light += vec3(0.85, 1.0, 0.95) * mark.g * 0.10;
	if (mark.b > 0.05) {
		// The current: chevrons that travel where it will carry things.
		int k = int(round(mark.b * 10.0)) - 1;
		vec2 d = normalize(hex_center(dirs[k]));
		float u = dot(local, d);
		float v = abs(dot(local, vec2(-d.y, d.x)));
		float w = fract((u + v * 0.75) / 1.7320508 + 0.42 - time * 0.45);
		float blade = smoothstep(0.0, 0.03, w) * (1.0 - smoothstep(0.13, 0.17, w)) * (1.0 - smoothstep(0.34, 0.46, v));
		float inside = smoothstep(0.0, 0.10, nearest);
		light += vec3(0.20, 0.85, 1.0) * (blade * 0.75 + 0.05) * inside;
		keep -= inside * 0.42;
	}
	// Whoever acts stands in a pool of light; its rim is a BoardLines hoop.
	float from_active = length(p - active_spot.xy);
	vec3 spot = active_light * (1.0 - smoothstep(0.70, 0.76, from_active)) * 0.26;
	return vec4(light * overlay_strength + spot * active_spot.z, mix(1.0, clamp(keep, 0.0, 1.0), overlay_strength));
}
