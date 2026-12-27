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
uniform float etched = 0.0;                          // seams, hatches and screws pressed into composite
uniform float etched_scale = 1.5;                    // how many times the picture fits into one metre
uniform float shagreen = 0.0;                        // pores and warts of a real shell under the lacquer
uniform bool works = false;                          // cables, brackets and connectors: the inside of the animal
uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;                // seams, scratches, warts
uniform sampler2D guts : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform vec3 cream : source_color = vec3(0.60, 0.585, 0.51);
uniform vec2 waterline = vec2(0.50, 0.035);
// The sign of the faction, sprayed over the coat and worn off together with it.
uniform sampler2D mark : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform int mark_way = 0;                            // 1 flat from above, 2 both flanks of a long body, 3 round a post, 4 from above on both halves of a back, each a mirror of the other, 5 on a claw, its top to the tail
uniform vec4 mark_at = vec4(0.0);                    // where along and across (radians on a flank), width, radius of the body
uniform float mark_axis = 0.5;
uniform float mark_up = 1.0;
uniform float mark_disc = 0.0;                       // a pale disc below it
uniform vec3 mark_color : source_color = vec3(0.0);
// A hard life: plates welded over holes, runs of grime, oil, primer showing round every chip.
uniform float used = 0.0;
uniform float used_seed = 0.0;                       // no two owners have the same scars
uniform vec3 primer : source_color = vec3(0.45, 0.16, 0.07);
// Waves drawn over the lacquer, upright for the camera while their owner looks to the left.
uniform sampler2D waves : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform float waves_scale = 0.0;                     // how many times the picture fits into one metre, 0 has none
uniform vec3 waves_color : source_color = vec3(1.0);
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

#ifdef SCENERY
uniform float vary = 0.0;       // how far around the colour wheel one colony may be from another
varying flat vec2 turned;
#endif

void vertex() {
#ifdef SCENERY
	float lot = (fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 4375.5) - 0.5) * 6.2832 * vary;
	turned = vec2(sin(lot), cos(lot));
#endif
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

// The picture is laid on from the side the surface looks to; seams between the three sides pass for panel gaps.
struct Side { vec3 u; vec3 v; vec2 at; vec2 dx; vec2 dy; };
Side side_of(vec3 p, vec3 n, float scale) {
	vec3 w = abs(n);
	Side s;
	if (w.y > w.x * 0.9 && w.y > w.z * 0.9) { s.u = vec3(1.0, 0.0, 0.0); s.v = vec3(0.0, 0.0, 1.0); }
	else if (w.z > w.x) { s.u = vec3(1.0, 0.0, 0.0); s.v = vec3(0.0, -1.0, 0.0); }
	else { s.u = vec3(0.0, 0.0, 1.0); s.v = vec3(0.0, -1.0, 0.0); }
	p *= scale;
	vec3 px = dFdx(p);
	vec3 py = dFdy(p);
	s.at = vec2(dot(p, s.u), dot(p, s.v));
	s.dx = vec2(dot(px, s.u), dot(px, s.v));
	s.dy = vec2(dot(py, s.u), dot(py, s.v));
	return s;
}

// Place on the sign, 0..1 inside it.
vec2 mark_uv(vec3 p) {
	vec2 q = vec2(9.0);
	if (mark_way == 1) q = vec2((p.x - mark_at.x) * mark_up, (p.z - mark_at.y) * mark_up);
	else if (mark_way == 4) q = vec2((p.x - mark_at.x) * mark_up, abs(p.z) - mark_at.y);
	else if (mark_way == 5) q = vec2(mark_at.y - p.z, p.x - mark_at.x);
	else if (mark_way == 2) {
		float a = atan(abs(p.z), p.y - mark_axis);
		q = vec2((p.x - mark_at.x) * sign(p.z), (a - mark_at.y) * mark_at.w);
	} else if (mark_way == 3) {
		float third = 2.0944;
		float a = mod(atan(p.x, p.z) - mark_axis + third * 0.5, third) - third * 0.5;
		q = vec2(a * mark_at.w, mark_at.x - p.y);
	}
	return q / mark_at.z + 0.5;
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
	float seam = 0.0;
	float scuff = 0.0;
#ifndef SCENERY
	Side side;
	vec3 pressed = vec3(1.0, 1.0, 0.5);
	if (etched > 0.0 || shagreen > 0.0) {
		side = side_of(body + vec3(0.13, 0.07, 0.31), n, etched_scale);
		pressed = textureGrad(sheet, side.at, side.dx, side.dy).rgb;
		seam = (1.0 - pressed.r) * etched;
		scuff = 1.0 - textureGrad(sheet, side.at * 1.7 + 0.3, side.dx * 1.7, side.dy * 1.7).g;
	}
	if (works) {
		side = side_of(body, n, 2.1);
		vec3 inside = textureGrad(guts, side.at, side.dx, side.dy).rgb;
		color = inside * base * 2.6;
		metallic = 0.35;
		roughness = mix(0.62, 0.34, smoothstep(0.04, 0.30, inside.g));
	}
#endif
	float fresh = 0.0;                           // the sign was sprayed on not long ago
	if (wear > 0.0) {
		coat = 1.0;
		vec3 paint = color;
		if (hull) {
			float line = body.y + (grain - 0.5) * 0.006;
			paint = mix(paint, vec3(0.42, 0.41, 0.37), smoothstep(waterline.x + waterline.y, waterline.x + waterline.y - 0.008, line));
			paint = mix(paint, vec3(0.045, 0.045, 0.05), smoothstep(waterline.x, waterline.x - 0.008, line));
		}
#ifndef SCENERY
		paint = mix(paint, tip, smoothstep(0.0, 1.0, UV2.x));
		if (waves_scale > 0.0) {
			vec2 sea = -body.xz * waves_scale + vec2(0.5, 0.48);
			paint = mix(paint, waves_color, texture(waves, sea).r * smoothstep(0.15, 0.45, n.y) * 0.85);
		}
		if (mark_way > 0 && (mark_way == 2 || mark_way == 3 || n.y > 0.25)) {
			vec2 at_mark = mark_uv(body);
			fresh = 1.0 - smoothstep(0.52, 0.66, length(at_mark - 0.5) + (grain - 0.5) * 0.12);
			// Only inside: elsewhere the coordinates jump and the smaller pictures of the texture would show.
			vec2 inside = step(vec2(0.0), at_mark) * step(at_mark, vec2(1.0));
			paint = mix(paint, cream * 0.95, mark_disc * (1.0 - smoothstep(0.54, 0.555, length(at_mark - 0.5))));
			paint = mix(paint, mark_color * (0.92 + 0.16 * grain), texture(mark, at_mark).a * inside.x * inside.y * 0.96);
		}
		paint *= 1.0 - seam * 0.85;
#endif
		paint *= 0.94 + 0.10 * noise13(body * vec3(3.0, 9.0, 3.0));
		// Paint goes first on edges, then in flakes and long scratches.
		float flake = noise13(body * 7.0 + 5.0) * 0.44 + noise13(body * 24.0) * 0.34 + fine * 0.22;
		float edge = smoothstep(0.60, 0.92, convex + (grain - 0.5) * 0.35);
		vec3 s = body * mat3(vec3(0.8, 0.6, 0.0), vec3(-0.6, 0.8, 0.0), vec3(0.0, 0.0, 1.0));
		float scratch = smoothstep(0.86, 0.93, noise13(vec3(s.x * 5.0, s.y * 5.0, s.z * 70.0))) * step(0.5, noise13(body * 3.0 + 9.0));
		flake -= fresh * 0.17;
		float bare = smoothstep(0.60, 0.65, flake * 0.66 + wear * 0.34 + edge * 0.62 * wear);
		bare = max(bare, smoothstep(0.25, 0.75, scuff) * smoothstep(0.0, 0.3, wear) * 0.8 * (1.0 - fresh * 0.5));
		bare = max(bare, scratch * smoothstep(0.2, 0.5, wear) * (1.0 - fresh * 0.7));
		float halo = smoothstep(0.545, 0.62, flake * 0.66 + wear * 0.34 + edge * wear * 0.62) - bare;
		vec3 naked = mix(under, under * 0.45, smoothstep(0.35, 0.7, broad));
		color = mix(paint, naked, bare);
		color = mix(color, paint * 0.55, clamp(halo, 0.0, 1.0) * 0.6);
		metallic = mix(metallic, under_metal, bare);
		roughness = mix(roughness, 0.62, bare);
		coat = 1.0 - bare;
#ifndef SCENERY
		if (used > 0.0) {
			vec3 q = body + used_seed * vec3(1.0, 0.37, 0.71);
			color = mix(color, primer * (0.8 + 0.4 * grain), clamp(halo, 0.0, 1.0) * 0.55 * used);
			// Runs of grime down the flanks.
			float run = smoothstep(0.46, 0.72, noise13(vec3(q.x * 24.0, q.y * 2.6, q.z * 24.0)) * 0.75 + broad * 0.35) * (1.0 - smoothstep(0.35, 0.85, n.y)) * used;
			color *= 1.0 - run * 0.62;
			roughness = mix(roughness, 0.70, run * 0.7);
			// A plate from some other machine, welded over a hole.
			const float CELL = 0.36;
			vec2 at = side_of(q, n, 1.0).at / CELL;
			vec2 cell = floor(at);
			vec3 lot = vec3(cell, used_seed);
			float a = (hash13(lot + 3.0) - 0.5) * 0.9;
			vec2 p = (fract(at) - 0.5 - (vec2(hash13(lot + 7.0), hash13(lot + 11.0)) - 0.5) * 0.3) * CELL;
			p = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
			vec2 box = abs(p) - vec2(0.040 + 0.040 * hash13(lot + 13.0), 0.030 + 0.025 * hash13(lot + 17.0));
			float d = length(max(box, 0.0)) + min(max(box.x, box.y), 0.0);
			float has = step(1.0 - 0.42 * used, hash13(lot)) * step(fresh, 0.02);      // nobody welds over the sign
			float plate = (1.0 - smoothstep(-0.002, 0.002, d)) * has;
			color = mix(color, mix(primer, vec3(0.13, 0.135, 0.15), step(0.45, hash13(lot + 23.0))) * (0.75 + 0.5 * broad), plate * 0.90);
			roughness = mix(roughness, 0.52, plate);
			// Burnt lacquer round it, then the bead itself.
			color *= 1.0 - 0.45 * has * smoothstep(0.034, 0.004, abs(d));
			float bead = (1.0 - smoothstep(0.0035, 0.0065, abs(d))) * has;
			color = mix(color, vec3(0.40, 0.39, 0.42) * (0.62 + 0.38 * sin((p.x + p.y) * 620.0)), bead);
			metallic = mix(metallic, 0.75, max(bead, plate * 0.35));
			roughness = mix(roughness, 0.34, bead);
			coat *= 1.0 - max(plate * 0.7, bead);
			// Oil that leaked on top; it breaks light into colours.
			float film_of_oil = noise13(q * 5.2 + 31.0) * 0.72 + noise13(q * 15.0) * 0.28;
			float oil = smoothstep(0.60, 0.66, film_of_oil) * (1.0 - fresh * 0.8) * smoothstep(0.2, 0.6, n.y) * used;
			vec3 rainbow = 0.5 + 0.5 * cos(6.2832 * (film_of_oil * 9.0 + vec3(0.0, 0.33, 0.67)));
			color = mix(color, color * 0.30 + rainbow * 0.055, oil * 0.8);
			roughness = mix(roughness, 0.10, oil * 0.8);
		}
#endif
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
	if (wear <= 0.0) color = mix(color, tip * (0.7 + 0.6 * grain), smoothstep(0.0, 1.0, UV2.x + (broad - 0.5) * 0.35 * step(0.01, UV2.x)));
#ifdef SCENERY
	const vec3 GREY = vec3(0.57735);
	color = max(vec3(0.0), color * turned.y + cross(GREY, color) * turned.x + GREY * dot(GREY, color) * (1.0 - turned.y));
#endif
	// Silt in every corner and a green film on what looks up.
	float silt = clamp((0.78 - open) * 1.7 + (broad - 0.5) * 0.5, 0.0, 1.0) * dirt;
	color = mix(color, vec3(0.075, 0.070, 0.045), silt * 0.72);
	float film = smoothstep(0.35, 0.9, n.y) * dirt;
	if (film > 0.0) film *= smoothstep(0.55, 0.85, noise13(body * 4.0 + 11.0));
	color = mix(color, vec3(0.055, 0.095, 0.035), film * 0.30);
	roughness = clamp(roughness + silt * 0.35 + film * 0.2, 0.06, 1.0);
	// Pimples, pores and dents, faded out before they would flicker.
	float near = bump * (1.0 - smoothstep(0.10, 0.55, fwidth(body.x) * bump_scale + fwidth(body.y) * bump_scale + fwidth(body.z) * bump_scale));
	if (near > 0.01) {
		float e = 0.35 / bump_scale;
		vec3 g;
#ifdef SCENERY
		// Noise alone, in one read.
		g = (noise33(body * bump_scale * 1.2) - 0.5) * 0.7;
#else
		float h = relief(body);
		g = vec3(relief(body + vec3(e, 0, 0)) - h, relief(body + vec3(0, e, 0)) - h, relief(body + vec3(0, 0, e)) - h);
#endif
		NORMAL = normalize(NORMAL - normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(g, 0.0)).xyz + 1e-5) * min(length(g), 1.0) * near * 1.5);
	}
#ifndef SCENERY
	if (works || etched > 0.0 || shagreen > 0.0) {
		// Heights of the picture tilt the surface; far away it is flat again.
		const float e = 0.0022;
		float far = 1.0 - smoothstep(0.6, 3.5, (length(side.dx) + length(side.dy)) * 0.5 / e);
		if (far > 0.01) {
			vec3 key = works ? vec3(0.3, 0.6, 0.1) * 1.7 : vec3(etched * 0.55, 0.0, shagreen);
			vec3 here = works ? textureGrad(guts, side.at, side.dx, side.dy).rgb : pressed;
			vec3 there_u = works ? textureGrad(guts, side.at + vec2(e, 0.0), side.dx, side.dy).rgb : textureGrad(sheet, side.at + vec2(e, 0.0), side.dx, side.dy).rgb;
			vec3 there_v = works ? textureGrad(guts, side.at + vec2(0.0, e), side.dx, side.dy).rgb : textureGrad(sheet, side.at + vec2(0.0, e), side.dx, side.dy).rgb;
			vec3 g = side.u * dot(there_u - here, key) + side.v * dot(there_v - here, key);
			g -= n * dot(g, n);
			NORMAL = normalize(NORMAL - (VIEW_MATRIX * MODEL_MATRIX * vec4(g, 0.0)).xyz / max(length(MODEL_MATRIX[0].xyz), 0.01) * 2.4 * far);
		}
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
	EMISSION = flash_color * flash * 1.5 + color * fres * 0.12 + (glow_power > 0.0 ? glow_color * glow_power * glow * (0.75 + 0.25 * noise13(body * 9.0)) : vec3(0.0));
#ifndef SCENERY
	// A shader that discards cannot skip hidden pixels early.
	if (dissolve > 0.0 && noise13(body * 9.0) * 0.7 + fine * 0.3 < dissolve) discard;
#endif
}
