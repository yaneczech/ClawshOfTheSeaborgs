shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled, cull_back, specular_schlick_ggx;
// A soap film: nearly nothing in the middle, all the colours at the rim.
varying vec3 at;
void vertex() {
	at = VERTEX;
	VERTEX += NORMAL * 0.025 * sin(TIME * 3.1 + VERTEX.y * 5.0 + VERTEX.x * 3.0);
}
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float film = rim * 5.0 + at.y * 2.6 + sin(at.x * 3.0 + TIME * 0.7) * 0.6;
	vec3 hue = 0.5 + 0.5 * cos(film * 1.6 + vec3(0.0, 2.1, 4.2));
	ALBEDO = mix(vec3(0.55, 0.95, 1.0), hue, 0.45);
	EMISSION = ALBEDO * rim * 0.55;
	ALPHA = 0.07 + rim * 0.80;
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
}
