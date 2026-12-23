shader_type spatial;
render_mode depth_draw_never, cull_disabled, shadows_disabled;
// Printed labels on the armour: 16 of them in one picture, see decal() in source/kit.py.
uniform sampler2D prints : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 ink : source_color = vec3(0.02);
// One mesh shares these with borg.gdshaderinc, so all of them have to stand here in the same order.
instance uniform vec3 pivot = vec3(0.0);
instance uniform float flash = 0.0;
instance uniform vec3 flash_color : source_color = vec3(1.0, 0.9, 0.7);
instance uniform float dissolve = 0.0;
instance uniform float glow = 1.0;
instance uniform float fade_out = 0.0;

void fragment() {
	ALBEDO = ink;
	ROUGHNESS = 0.45;
	ALPHA = smoothstep(0.25, 0.75, texture(prints, UV).r) * 0.88;
	EMISSION = flash_color * flash;
}
