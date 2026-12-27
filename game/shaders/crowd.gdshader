shader_type spatial;
// Everybody on the reef at once. INSTANCE_CUSTOM: seat of the team, beat of its own, how high it jumps, how it leans.
render_mode diffuse_burley;
uniform vec3 base : source_color = vec3(0.03);
uniform float team = 0.0;          // how much of the colour of the team
uniform float lit = 0.0;           // a lamp
uniform vec4 cheer = vec4(0.0);    // of each team: 1 jumps, -1 sinks its head
varying float mood;
varying vec3 tone;
void vertex() {
	int seat = int(INSTANCE_CUSTOM.x + 0.5);
	mood = cheer[seat];
	tone = COLOR.rgb;
	float own = INSTANCE_CUSTOM.y;
	float joy = max(mood, 0.0);
	float woe = max(-mood, 0.0);
	// Late starters make a wave out of it.
	float beat = abs(sin(TIME * (5.5 + own * 1.5) + own * 6.28));
	float high = VERTEX.y;
	VERTEX.y *= 1.0 + joy * (beat - 0.5) * 0.16 - woe * 0.34;
	VERTEX.z += sin(TIME * (1.1 + own * 0.5 + joy * 4.0) + own * 40.0) * high * high * (0.10 + joy * 0.40);
	VERTEX.x += woe * high * high * 0.35;
	VERTEX.y += joy * beat * INSTANCE_CUSTOM.z;
}
void fragment() {
	vec3 paint = mix(base, tone * 0.10, team);
	ALBEDO = mix(paint, tone * 0.3, lit);
	ROUGHNESS = 0.42;
	SPECULAR = 0.5;
	EMISSION = tone * lit * (1.8 + 3.2 * max(mood, 0.0) - 1.4 * max(-mood, 0.0));
}
