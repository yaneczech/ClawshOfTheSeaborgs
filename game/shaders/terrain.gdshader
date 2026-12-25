shader_type spatial;
#include "res://game/shaders/hexgrid.gdshaderinc"
#include "res://game/shaders/sea.gdshaderinc"
uniform sampler2D soil_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cliff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 sand_dark = vec3(0.110, 0.100, 0.088);
uniform vec3 sand_light = vec3(0.215, 0.186, 0.145);
uniform vec3 stone_tint = vec3(0.88, 0.76, 0.94);
uniform vec3 growth = vec3(0.030, 0.150, 0.130);
uniform vec3 crust = vec3(0.36, 0.07, 0.30);
uniform float ember = 0.0;      // glowing cracks in the stone around the board
varying vec3 world;
varying vec3 normal_w;
varying vec4 splat;   // r stone, g current, b near the abyss, a on the board

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_w = NORMAL;
	splat = COLOR;
}

float ripples(vec2 p) {
	vec2 w = p + 0.35 * vec2(sin(p.y * 1.7), sin(p.x * 1.3 + 2.0)) + 0.5 * (noise13(vec3(p * 0.9, 3.0)) - 0.5);
	float r = sin(w.x * 7.5 + w.y * 13.0 + 2.2 * noise13(vec3(p * 1.4, 9.0)));
	return pow(0.5 + 0.5 * r, 1.6);
}

void fragment() {
	vec3 n = normalize(normal_w);
	vec2 p = world.xz;
	float broad = noise13(vec3(p * 0.55, 1.0)) * 0.6 + noise13(vec3(p * 1.7, 5.0)) * 0.4;
	float grain = noise13(vec3(p * 38.0, 2.0));
	float crumbs = noise13(vec3(p * 13.0, 7.0));
	// Pale sand, darker where silt settles, with broken shell in it.
	float ripple = ripples(p);
	float wave = ripple * smoothstep(0.25, 0.65, broad + 0.15) * (1.0 - splat.r);
	vec3 sand = mix(sand_dark, sand_light, broad);
	sand *= 0.84 + 0.23 * wave + 0.24 * (grain - 0.5);
	sand = mix(sand, vec3(0.07, 0.085, 0.06), smoothstep(0.62, 0.9, crumbs) * 0.35);
	sand = mix(sand, sand_light * 1.6, smoothstep(0.90, 0.95, noise13(vec3(p * 21.0, 4.0))) * 0.5);
	float steep = 1.0 - smoothstep(0.55, 0.80, n.y);
	float bare = max(smoothstep(0.42, 0.66, splat.r + (broad - 0.5) * 0.5 - smoothstep(0.86, 0.99, n.y) * 0.22), steep);
	vec3 color = sand;
	vec3 stone_n = vec3(0.5, 0.5, 1.0);
	const float S = 0.21;
	vec3 at = world * S;
	vec3 dx = dFdx(at);
	vec3 dy = dFdy(at);
	// Most of the board is sand alone.
	if (bare > 0.0) {
		// Stone from three sides, so nothing is stretched down the walls. A side that hardly counts is not read.
		vec3 w = pow(abs(n), vec3(4.0));
		w /= w.x + w.y + w.z;
		w *= step(vec3(0.004), w);
		vec3 stone = vec3(0.0);
		stone_n = vec3(0.0);
		if (w.x > 0.0) { stone += textureGrad(cliff, at.zy, dx.zy, dy.zy).rgb * w.x; stone_n += textureGrad(cliff_n, at.zy, dx.zy, dy.zy).rgb * w.x; }
		if (w.y > 0.0) { stone += textureGrad(cliff, at.xz, dx.xz, dy.xz).rgb * w.y; stone_n += textureGrad(cliff_n, at.xz, dx.xz, dy.xz).rgb * w.y; }
		if (w.z > 0.0) { stone += textureGrad(cliff, at.xy, dx.xy, dy.xy).rgb * w.z; stone_n += textureGrad(cliff_n, at.xy, dx.xy, dy.xy).rgb * w.z; }
		stone = mix(vec3(dot(stone, vec3(0.4, 0.4, 0.2))), stone, 0.35) * stone_tint;
		float algae = smoothstep(0.45, 0.75, noise13(vec3(p * 2.3, world.y * 2.0))) * smoothstep(0.45, 0.9, n.y);
		stone = mix(stone, growth, algae * 0.55);
		stone = mix(stone, crust, smoothstep(0.70, 0.82, noise13(vec3(p * 3.1 + 8.0, world.y * 3.0))) * 0.5);
		color = mix(sand, stone, bare);
	}
	color = mix(color, color * vec3(0.62, 0.80, 0.86), splat.g * 0.45);
	// Light does not reach the bottom of the abyss.
	float deep = smoothstep(-0.04, -1.7, world.y);
	color *= mix(1.0, 0.012, pow(deep, 0.55));
	color *= 1.0 - splat.b * 0.45 * (1.0 - deep);
	// The board stays calm; the light dances around it.
	float light = mix(0.66, 0.84, splat.a) + caustic(p + world.y * 0.4, TIME) * mix(1.0, 0.66, splat.a) * smoothstep(0.3, 0.9, n.y) * (1.0 - deep);
	// The board lies in a pool of light; the reef around it sinks into the dark.
	color *= light * mix(1.0, 0.42, (1.0 - splat.a) * smoothstep(6.5, 11.5, length(p)));
	vec4 over = hex_overlay(p, TIME);
	float top = smoothstep(0.72, 0.95, n.y) * smoothstep(-0.30, -0.10, world.y);
	over = mix(vec4(0.0, 0.0, 0.0, 1.0), over, top);
	ALBEDO = color * over.a;
	EMISSION = over.rgb + vec3(0.030, 0.012, 0.075) * smoothstep(0.55, 1.0, deep) * (0.6 + 0.4 * sin(TIME * 0.7 + p.x));
	if (ember > 0.0) {
		float vein = abs(noise13(vec3(p * 1.1, world.y * 1.1 + 3.0)) - 0.5) + abs(noise13(vec3(p * 2.7, world.y * 2.0)) - 0.5) * 0.25;
		EMISSION += vec3(1.0, 0.22, 0.03) * (1.0 - smoothstep(0.008, 0.036, vein)) * bare * (1.0 - splat.a) * ember * (0.7 + 0.3 * sin(TIME * 0.8 + p.x));
	}
	vec3 g = texture(soil_n, p * 0.31).rgb;
	float e = 0.05;
	vec2 slope = vec2(0.0);
	float waves = (1.0 - splat.r) * smoothstep(0.25, 0.65, broad + 0.15) * (1.0 - bare);
	if (waves > 0.0) slope = vec2(ripples(p + vec2(e, 0.0)) - ripple, ripples(p + vec2(0.0, e)) - ripple) * (1.0 - splat.r) * smoothstep(0.25, 0.65, broad + 0.15);
	NORMAL_MAP = mix(vec3(g.rg * 0.7 + 0.15 - slope * 0.55, g.b), stone_n, bare);
	NORMAL_MAP_DEPTH = mix(0.75, 1.7, bare);
	ROUGHNESS = mix(0.95, 0.78, bare);
	SPECULAR = 0.25;
}
