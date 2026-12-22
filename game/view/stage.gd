class_name Stage
extends Node3D
## Light, water and the camera rig shared by the battle and menu scenes.

const DEEP := Color("05202a")

var camera := Camera3D.new()
var attributes := CameraAttributesPractical.new()
var environment := Environment.new()
var sun := DirectionalLight3D.new()
var focus := Vector3(0, 0.0, 0.35)
var focus_target := Vector3(0, 0.0, 0.35)
var home_focus := Vector3(0, 0.0, -0.25)
var orbit := 0.0
var orbit_target := 0.0
var pitch := 52.0
var pitch_target := 52.0
var distance := 25.0
var distance_target := 25.0
var trauma := 0.0
var kick := Vector3.ZERO
var time := 0.0
var drift := 0.0
var motes := GPUParticles3D.new()
var fill := DirectionalLight3D.new()
## Water and light of every floor: sun, fill, the colour everything drowns in.
const MOODS := {
	"reef": [Color("e6f0e4"), 2.35, Color("3fb4d0"), 0.8, DEEP],
	"vents": [Color("ffe3cc"), 2.75, Color("ff6a30"), 0.75, Color("150c10")],
	"garden": [Color("fff0e6"), 2.45, Color("a878e0"), 0.85, Color("15163a")],
	"wreck": [Color("e4eccc"), 2.45, Color("58b088"), 0.75, Color("0c211c")],
}

func mood(biome: String) -> void:
	var tone: Array = MOODS[biome]
	sun.light_color = tone[0]
	sun.light_energy = tone[1]
	fill.light_color = tone[2]
	fill.light_energy = tone[3]
	environment.background_color = tone[4]
	environment.fog_light_color = tone[4]

func _ready() -> void:
	var sky := Sky.new()
	var paint := ProceduralSkyMaterial.new()
	paint.sky_top_color = Color("86b4bc")
	paint.sky_horizon_color = Color("1f4a54")
	paint.ground_bottom_color = Color("0a1a1c")
	paint.ground_horizon_color = Color("1d4a50")
	sky.sky_material = paint
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = DEEP
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.62
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 1.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.7
	environment.ssao_intensity = 2.4
	environment.ssao_power = 1.6
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.05
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	# Water swallows the distance: first the colours, then everything.
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = DEEP
	environment.fog_density = 1.0
	environment.fog_depth_curve = 0.9
	environment.fog_sky_affect = 0.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.12
	environment.adjustment_saturation = 0.90
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	sun.rotation_degrees = Vector3(-56, -128, 0)
	sun.light_color = Color("e6f0e4")
	sun.light_energy = 2.35
	sun.shadow_enabled = true
	sun.shadow_blur = 1.8
	sun.light_angular_distance = 1.2
	sun.directional_shadow_max_distance = 46.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias = 0.03
	add_child(sun)
	fill.rotation_degrees = Vector3(-24, 40, 0)
	fill.light_color = Color("3fb4d0")
	fill.light_energy = 0.8
	add_child(fill)
	camera.fov = 27.0
	camera.near = 0.5
	camera.far = 120.0
	attributes.dof_blur_far_enabled = true
	attributes.dof_blur_near_enabled = true
	attributes.dof_blur_amount = 0.05
	camera.attributes = attributes
	add_child(camera)
	camera.make_current()
	add_snow()
	add_rays()
	place()

## Marine snow: crumbs that sink through the light for ever.
func add_snow() -> void:
	motes.amount = 260
	motes.lifetime = 14.0
	motes.preprocess = 14.0
	motes.visibility_aabb = AABB(Vector3(-16, -2, -14), Vector3(32, 16, 28))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(14, 4.0, 10)
	process.gravity = Vector3(0.012, -0.012, 0)
	process.initial_velocity_min = 0.02
	process.initial_velocity_max = 0.14
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.25
	process.scale_min = 0.3
	process.scale_max = 1.2
	var fade := CurveTexture.new()
	fade.curve = Curve.new()
	for point in [Vector2(0, 0), Vector2(0.2, 1), Vector2(0.8, 1), Vector2(1, 0)]: fade.curve.add_point(point)
	process.alpha_curve = fade
	motes.process_material = process
	motes.draw_pass_1 = Fx.dot_mesh(0.045, Color(0.72, 0.95, 0.92, 0.42), true)
	motes.position.y = 3.6
	add_child(motes)

## Shafts of light from the surface, standing behind the board.
func add_rays() -> void:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying float seed; void vertex() { seed = MODEL_MATRIX[3].x; }
void fragment() { float side = sin(UV.x * 3.14159); float breath = 0.55 + 0.45 * sin(TIME * 0.35 + seed * 2.3) * sin(TIME * 0.21 + seed);
float comb = 0.6 + 0.4 * sin(UV.x * 17.0 + seed * 5.0 + TIME * 0.25); ALBEDO = vec3(0.42, 0.85, 0.80); ALPHA = side * side * comb * breath * smoothstep(1.0, 0.25, UV.y) * smoothstep(0.0, 0.12, UV.y) * 0.13; }"""
	for i in 9:
		var ray := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(1.6 + fmod(i * 1.37, 1.9), 17.0)
		ray.mesh = quad
		ray.material_override = m
		ray.position = Vector3(-14.0 + i * 3.4 + fmod(i * 2.1, 1.5), 5.6, -8.5 - fmod(i * 1.7, 3.0))
		ray.rotation_degrees = Vector3(0, 0, -17.0)
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ray)

func shake(amount: float, direction := Vector3.ZERO) -> void:
	trauma = minf(1.0, trauma + amount)
	kick += direction * amount * 0.5

func look_from(at: Vector3, new_distance: float, new_pitch: float, new_orbit: float, instant := false) -> void:
	focus_target = at
	distance_target = new_distance
	pitch_target = new_pitch
	orbit_target = new_orbit
	if instant:
		focus = at; distance = new_distance; pitch = new_pitch; orbit = new_orbit
		place()

func _process(delta: float) -> void:
	time += delta
	var ease_in := 1.0 - exp(-delta * 5.0)
	focus = focus.lerp(focus_target, ease_in)
	orbit = lerpf(orbit, orbit_target, ease_in)
	pitch = lerpf(pitch, pitch_target, ease_in)
	distance = lerpf(distance, distance_target, ease_in)
	trauma = move_toward(trauma, 0.0, delta * 1.9)
	kick = kick.lerp(Vector3.ZERO, 1.0 - exp(-delta * 10.0))
	place()

func place() -> void:
	var yaw := deg_to_rad(orbit + sin(time * 0.17) * drift)
	var tilt := deg_to_rad(pitch)
	var back := Vector3(sin(yaw) * cos(tilt), sin(tilt), cos(yaw) * cos(tilt))
	camera.position = focus + back * distance + kick
	camera.look_at(focus + kick * 0.5)
	var s := trauma * trauma
	camera.rotate_object_local(Vector3.RIGHT, sin(time * 47.0) * s * 0.018)
	camera.rotate_object_local(Vector3.UP, cos(time * 41.0) * s * 0.018)
	camera.rotate_object_local(Vector3.BACK, sin(time * 37.0) * s * 0.022)
	var spread := clampf(distance / 25.0, 0.15, 1.2)
	attributes.dof_blur_far_distance = distance + 8.0 * spread
	attributes.dof_blur_far_transition = 7.0 * spread
	attributes.dof_blur_near_distance = distance - 7.0 * spread
	attributes.dof_blur_near_transition = 4.0 * spread
	environment.fog_depth_begin = distance + 5.0
	environment.fog_depth_end = distance + 24.0
