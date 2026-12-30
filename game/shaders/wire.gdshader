shader_type spatial;
// Cables of the town: rubber, and in one of them a line of light with a pulse that runs from end to end.
uniform float bar = -1.0;       // of the song; below zero it only glows
uniform vec3 tint : source_color = vec3(0.10, 0.72, 1.0);
void fragment() {
	ALBEDO = vec3(0.016, 0.018, 0.024);
	ROUGHNESS = 0.55;
	float line = smoothstep(0.20, 0.13, abs(UV.y - 0.25)) * COLOR.r;
	float run = bar < 0.0 ? 0.55 : 0.30 + 1.8 * exp(-7.0 * fract(bar - UV.x));
	EMISSION = tint * line * run;
}
