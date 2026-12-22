// Shared by borg.gdshader and the cheaper reef.gdshader (SCENERY).
#include "res://game/shaders/sea.gdshaderinc"
// One worn, wet surface for shell, limb, steel and plastic. build_models.py stores in every
// vertex how convex the surface is (edges lose paint) and how much light reaches it (corners keep dirt).
uniform vec3 base : source_color = vec3(0.5);
uniform vec3 second : source_color = vec3(0.3);      // mottling
uniform vec3 under : source_color = vec3(0.3);       // what shows where the coat is gone
uniform vec3 tip : source_color = vec3(0.02);        // dark ends of claws and feet
uniform float mottle = 0.5;
uniform float mottle_scale = 5.0;
uniform float bands = 0.0;                           // rings along a limb
uniform float wear = 0.0;                            // 0 has no coat, 1 is almost bare
uniform float under_metal = 0.0;
uniform float rust = 0.0;
uniform float metal = 0.0;
uniform float rough = 0.5;
uniform float wet = 0.6;
uniform float bump = 0.5;
uniform float bump_scale = 22.0;
uniform float granular = 0.0;
uniform float speckle = 0.0;                         // pigment spots
uniform float dirt = 0.7;
uniform float skin = 0.0;                            // light seeping through soft parts
uniform vec3 glow_color : source_color = vec3(0.0);
uniform float glow_power = 0.0;
uniform bool hull = false;                           // painted like a boat: coat, white line, red below
uniform int plating = 0;                             // panels: 1 crab, 2 long body
uniform float axis = 0.45;                           // height of the middle of a long body
uniform vec3 cream : source_color = vec3(0.60, 0.585, 0.51);
uniform vec2 waterline = vec2(0.50, 0.035);
instance uniform vec3 pivot = vec3(0.0);
instance uniform float flash = 0.0;
instance uniform vec3 flash_color : source_color = vec3(1.0, 0.9, 0.7);
instance uniform float dissolve = 0.0;
instance uniform float glow = 1.0;
instance uniform float fade_out = 0.0;               // tired: already did something this turn
varying vec3 body;
varying vec3 body_n;
varying vec3 world;
varying vec3 world_n;

void vertex() {
	body = VERTEX + pivot;
	body_n = NORMAL;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

#ifndef SCENERY
// Round grains of different sizes, as on the back of a crab.
float grains(vec3 p) {
	vec3 home = floor(p - 0.5);
	float best = 1.0;
	for (int k = 0; k < 8; k++) {
		vec3 cell = home + vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 jitter = vec3(hash13(cell), hash13(cell + 17.0), hash13(cell + 41.0)) * 0.6 + 0.2;
		best = min(best, length(p - cell - jitter) / (0.45 + 0.55 * hash13(cell + 5.0)));
	}
	return 1.0 - smoothstep(0.0, 0.75, best);
}

float relief(vec3 p) {
	return (granular > 0.0 ? grains(p * bump_scale) * granular : 0.0) + noise13(p * bump_scale * 2.7) * 0.25 + noise13(p * bump_scale * 0.31) * 0.7;
}

float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }

// Where the panels of the armour meet, and the ribs pressed into them: metres up or down.
// Second number: how much this spot belongs to a gap.
vec2 plates(vec3 p) {
	float gap = 1.0;
	float rib = 1.0;
	if (plating == 1) {
		vec2 q = vec2(p.x, abs(p.z));
		gap = min(gap, abs(box(q - vec2(-0.03, 0.0), vec2(0.40, 0.265), 0.07)));
		if (q.y < 0.265) gap = min(gap, abs(p.x - 0.165));
		if (q.y > 0.265) gap = min(gap, abs(p.x - 0.25 + 0.42 * (q.y - 0.265)));
		float lane = floor((q.y - 0.315) / 0.066);
		if (lane >= 0.0 && lane < 6.0) {
			float half_long = 0.225 - 0.014 * lane - 0.004 * lane * lane;
			rib = length(vec2(max(abs(p.x + 0.075 + lane * 0.012) - half_long, 0.0), q.y - 0.315 - (lane + 0.5) * 0.066)) - 0.019;
		}
	} else {
		float a = atan(abs(p.z), p.y - axis);
		float wide = 0.32;
		if (p.x > -0.44) {
			gap = min(abs(p.x - 0.005), abs(p.x - 0.135));
			if (p.x < 0.005) gap = min(gap, abs(a - 0.66) * wide);
			if (p.x > 0.135) gap = min(gap, abs(a - 0.95 + (p.x - 0.135) * 1.2) * wide);
			float lane = floor((a - 0.74) / 0.19);
			if (lane >= 0.0 && lane < 4.0) rib = length(vec2(max(abs(p.x + 0.205) - 0.135, 0.0), (a - 0.74 - (lane + 0.5) * 0.19) * wide)) - 0.017;
		}
	}
	float open = 1.0 - smoothstep(0.003, 0.010, gap);
	return vec2((1.0 - smoothstep(-0.006, 0.006, rib)) * 0.010 - open * 0.012, max(open, (1.0 - smoothstep(0.0, 0.012, abs(rib - 0.006))) * 0.55));
}

#endif

void fragment() {
	float convex = UV.x;
	float open = 1.0 - UV.y;
	float along = 1.0 - UV2.y;
	vec3 n = normalize(body_n);
	float grain = noise13(body * 17.0);
	float broad = noise13(body * mottle_scale) * 0.62 + noise13(body * mottle_scale * 2.6 + 3.0) * 0.38;
	float fine = noise13(body * 60.0);
	vec3 color = mix(base, second, smoothstep(0.38, 0.72, broad) * mottle);
	color *= 1.0 + (fine - 0.5) * 0.22 * mottle;
	if (speckle > 0.0) {
		color = mix(color, second * 0.35, smoothstep(0.66, 0.78, noise13(body * 34.0 + 3.0)) * speckle);
		color = mix(color, base * 1.5 + 0.10, smoothstep(0.72, 0.82, noise13(body * 27.0 + 19.0)) * speckle * 0.6);
	}
	if (bands > 0.0) color = mix(color, second * 0.55, smoothstep(0.35, 0.75, sin(along * bands * 6.2832) * 0.5 + 0.5 + (grain - 0.5) * 0.5) * 0.75);
	float metallic = metal;
	float roughness = rough + (grain - 0.5) * 0.16;
	float coat = 0.0;
	vec2 seam = vec2(0.0);
	if (wear > 0.0) {
		coat = 1.0;
		vec3 paint = color;
		if (hull) {
			float line = body.y + (grain - 0.5) * 0.006;
			paint = mix(paint, vec3(0.42, 0.41, 0.37), smoothstep(waterline.x + waterline.y, waterline.x + waterline.y - 0.008, line));
			paint = mix(paint, vec3(0.045, 0.045, 0.05), smoothstep(waterline.x, waterline.x - 0.008, line));
		}
#ifndef SCENERY
		if (plating > 0) {
			// One pale spare part, with its label still on.
			vec2 at = plating == 1 ? vec2(body.x - 0.265, body.z) : vec2(body.x - 0.07, atan(body.z, body.y - axis) * 0.32);
			bool spare = plating == 1 ? (body.x > 0.165 && body.x < 0.37 && abs(body.z) < 0.265) : (body.x > 0.005 && body.x < 0.135);
			if (spare) {
				paint = cream * (0.94 + 0.12 * grain);
				vec2 code = at - vec2(0.0, 0.135);
				if (abs(code.x) < 0.038 && abs(code.y) < 0.058) paint = mix(paint, vec3(0.16, 0.10, 0.05), step(0.52, hash13(vec3(floor(code.y * 190.0), 3.0, 1.0))) * 0.85);
			}
			seam = plates(body);
			paint *= 1.0 - seam.y * 0.80;
		}
#endif
		paint *= 0.90 + 0.16 * noise13(body * vec3(3.0, 9.0, 3.0));
		// Paint goes first on edges, then in flakes and long scratches.
		float flake = noise13(body * 7.0 + 5.0) * 0.44 + noise13(body * 24.0) * 0.34 + fine * 0.22;
		float edge = smoothstep(0.60, 0.92, convex + (grain - 0.5) * 0.35);
		vec3 s = body * mat3(vec3(0.8, 0.6, 0.0), vec3(-0.6, 0.8, 0.0), vec3(0.0, 0.0, 1.0));
		float scratch = smoothstep(0.86, 0.93, noise13(vec3(s.x * 5.0, s.y * 5.0, s.z * 70.0))) * step(0.5, noise13(body * 3.0 + 9.0));
		float bare = smoothstep(0.60, 0.65, flake * 0.66 + wear * 0.34 + (edge * 0.62 + seam.y * 0.16) * wear);
		bare = max(bare, scratch * smoothstep(0.2, 0.5, wear));
		float halo = smoothstep(0.545, 0.62, flake * 0.66 + wear * 0.34 + edge * wear * 0.62) - bare;
		vec3 naked = mix(under, under * 0.45, smoothstep(0.35, 0.7, broad));
		color = mix(paint, naked, bare);
		color = mix(color, paint * 0.55, clamp(halo, 0.0, 1.0) * 0.6);
		metallic = mix(metallic, under_metal, bare);
		roughness = mix(roughness, 0.62, bare);
		coat = 1.0 - bare;
	}
	if (rust > 0.0) {
		float r = noise13(body * 7.0 + 2.0) * 0.6 + noise13(body * 23.0) * 0.4 + (0.55 - open) * 0.7;
		float spot = smoothstep(0.62, 0.40, r + rust * -0.42 + 0.42 - (1.0 - rust) * 0.0);
		spot = smoothstep(1.0 - rust, 1.25 - rust, r + 0.12);
		vec3 oxide = mix(vec3(0.33, 0.105, 0.028), vec3(0.095, 0.030, 0.014), noise13(body * 31.0));
		color = mix(color, oxide, spot);
		metallic *= 1.0 - spot * 0.9;
		roughness = mix(roughness, 0.92, spot);
		coat *= 1.0 - spot;
		// Bright metal where things rub.
		float rub = smoothstep(0.66, 0.92, convex + (grain - 0.5) * 0.3) * metal * (1.0 - spot * 0.7);
		color = mix(color, vec3(0.62, 0.62, 0.60), rub * 0.75);
		roughness = mix(roughness, 0.28, rub);
	}
	color = mix(color, tip * (0.7 + 0.6 * grain), smoothstep(0.0, 1.0, UV2.x + (broad - 0.5) * 0.35 * step(0.01, UV2.x)));
	// Silt in every corner and a green film on what looks up.
	float silt = clamp((0.78 - open) * 1.7 + (broad - 0.5) * 0.5, 0.0, 1.0) * dirt;
	color = mix(color, vec3(0.075, 0.070, 0.045), silt * 0.72);
	float film = smoothstep(0.55, 0.85, noise13(body * 4.0 + 11.0)) * smoothstep(0.35, 0.9, n.y) * dirt;
	color = mix(color, vec3(0.055, 0.095, 0.035), film * 0.30);
	roughness = clamp(roughness + silt * 0.35 + film * 0.2, 0.06, 1.0);
	// Pimples, pores and dents, faded out before they would flicker.
	float near = bump * (1.0 - smoothstep(0.10, 0.55, fwidth(body.x) * bump_scale + fwidth(body.y) * bump_scale + fwidth(body.z) * bump_scale));
	if (near > 0.01) {
		float e = 0.35 / bump_scale;
		vec3 g;
#ifdef SCENERY
		// Noise alone, three reads.
		float s = bump_scale * 1.2;
		g = (vec3(noise13(body * s), noise13(body * s + 21.0), noise13(body * s + 43.0)) - 0.5) * 0.7;
#else
		float h = relief(body);
		g = vec3(relief(body + vec3(e, 0, 0)) - h, relief(body + vec3(0, e, 0)) - h, relief(body + vec3(0, 0, e)) - h);
#endif
		NORMAL = normalize(NORMAL - normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(g, 0.0)).xyz + 1e-5) * min(length(g), 1.0) * near * 1.5);
	}
#ifndef SCENERY
	if (plating > 0) {
		const float e = 0.003;
		vec3 g = vec3(plates(body + vec3(e, 0, 0)).x, plates(body + vec3(0, e, 0)).x, plates(body + vec3(0, 0, e)).x) - seam.x;
		g = g / e;
		g -= n * dot(g, n);
		NORMAL = normalize(NORMAL - (VIEW_MATRIX * MODEL_MATRIX * vec4(g, 0.0)).xyz / max(length(MODEL_MATRIX[0].xyz), 0.01) * 0.8);
	}
#endif
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	float up = smoothstep(0.0, 0.8, world_n.y);
	color *= mix(0.86, 1.0, open) * (0.86 + caustic(world.xz + world.y * 0.4, TIME) * 1.1 * up);
	color = mix(color, vec3(dot(color, vec3(0.3, 0.5, 0.2))) * vec3(0.72, 0.86, 0.90), fade_out * 0.55);
#ifdef SCENERY
	// Darker away from the board, so that the board is what one sees.
	color *= mix(0.86, 0.36, smoothstep(6.5, 11.5, length(world.xz)));
#endif
	ALBEDO = color;
	METALLIC = metallic;
	ROUGHNESS = roughness;
	SPECULAR = 0.5;
	AO = mix(0.25, 1.0, open);
	AO_LIGHT_AFFECT = 0.45;
#ifndef SCENERY
	// Each of these costs another look at every light; the reef does without.
	CLEARCOAT = wet * (1.0 - silt * 0.8);
	CLEARCOAT_ROUGHNESS = 0.16 + grain * 0.18;
	RIM = 0.18;
	RIM_TINT = 0.5;
	if (skin > 0.0) SSS_STRENGTH = skin;
	BACKLIGHT = color * skin * 0.5;
#endif
	EMISSION = flash_color * flash * 1.5 + color * fres * 0.12 + glow_color * glow_power * glow * (0.75 + 0.25 * noise13(body * 9.0));
#ifndef SCENERY
	// A shader that discards cannot skip hidden pixels early.
	if (dissolve > 0.0 && noise13(body * 9.0) * 0.7 + fine * 0.3 < dissolve) discard;
#endif
}
