class_name Stage
extends Node3D
## Light, water and the camera rig shared by the battle and menu scenes.

const DEEP := Color("06284a")

var camera := Camera3D.new()
var ears := AudioListener3D.new()      # at the near edge of the board, not up at the camera: so left, right and behind mean something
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
var wide := 27.5             # from here the whole board is seen
var kick := Vector3.ZERO
var time := 0.0
var drift := 0.0
var motes := GPUParticles3D.new()
var fill := DirectionalLight3D.new()
## Water and light of every floor: sun, fill, the colour everything drowns in.
const MOODS := {
	"reef": [Color("eaf2ff"), 2.35, Color("38b0e0"), 0.85, DEEP],
	"vents": [Color("ffe6dc"), 2.75, Color("ff5a50"), 0.8, Color("220a2c")],
	"garden": [Color("fff0fa"), 2.45, Color("a068f0"), 0.85, Color("1c0f4a")],
	"wreck": [Color("ecffe8"), 2.45, Color("30c8a8"), 0.85, Color("06282f")],
	"mud": [Color("f2f4ff"), 2.15, Color("2a9cc0"), 0.8, Color("05222c")],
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
	paint.sky_top_color = Color("8ea0ff")
	paint.sky_horizon_color = Color("3a2f88")
	paint.ground_bottom_color = Color("150c30")
	paint.ground_horizon_color = Color("33287c")
	sky.sky_material = paint
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = DEEP
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.62
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 1.0
	environment.ssao_radius = 0.7
	environment.ssao_intensity = 2.4
	environment.ssao_power = 1.6
	environment.glow_intensity = 0.70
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
	environment.adjustment_saturation = 1.10
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	sun.rotation_degrees = Vector3(-56, -128, 0)
	sun.light_color = Color("e6f0e4")
	sun.light_energy = 2.35
	Picture.shadow(sun)
	sun.shadow_blur = 1.8
	sun.light_angular_distance = 1.2
	sun.directional_shadow_max_distance = 46.0
	# One pass: nothing is ever right in front of the camera, a second one for near things would stay empty.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_bias = 0.03
	add_child(sun)
	fill.rotation_degrees = Vector3(-24, 40, 0)
	fill.light_color = Color("3fb4d0")
	fill.light_energy = 0.8
	add_child(fill)
	camera.fov = 27.0
	camera.near = 0.5
	camera.far = 120.0
	attributes.dof_blur_amount = 0.05
	camera.attributes = attributes
	add_to_group("stages")
	Picture.dress(self)
	add_child(camera)
	add_child(ears)
	ears.make_current()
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
float comb = 0.6 + 0.4 * sin(UV.x * 17.0 + seed * 5.0 + TIME * 0.25); ALBEDO = vec3(0.40, 0.62, 1.0); ALPHA = side * side * comb * breath * smoothstep(1.0, 0.25, UV.y) * smoothstep(0.0, 0.12, UV.y) * 0.13; }"""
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

static var calm := false      # the player wants no shaking, swaying or slow motion

func shake(amount: float, direction := Vector3.ZERO) -> void:
	if calm: return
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

# --- what the player does with the camera ----------------------------------------------

const CLOSE := 8.0           # no nearer than this

## The sea floor under the mouse as it will be once the camera has settled.
func under(mouse: Vector2) -> Vector3:
	var yaw := deg_to_rad(orbit_target)
	var tilt := deg_to_rad(pitch_target)
	var back := Vector3(sin(yaw) * cos(tilt), sin(tilt), cos(yaw) * cos(tilt))
	var way := Basis.looking_at(-back) * (camera.global_basis.inverse() * camera.project_ray_normal(mouse))
	if way.y > -0.05: return focus_target
	return focus_target + back * distance_target - way * (back.y * distance_target / way.y)

## Closer or farther, while the spot under the mouse stays where it is.
func zoom(mouse: Vector2, times: float) -> void:
	var spot := under(mouse)
	var now := clampf(distance_target * times, CLOSE, wide * 1.15)
	focus_target = spot + (focus_target - spot) * (now / distance_target)
	distance_target = now
	stay()

## Drags the board by the spot that was under the mouse.
func drag(from: Vector2, to: Vector2) -> void:
	var before := focus_target
	focus_target += under(from) - under(to)
	stay()
	focus += focus_target - before

## Along the screen, in parts of what is visible.
func glide(way: Vector2, delta: float) -> void:
	focus_target += Vector3(way.x, 0, way.y).rotated(Vector3.UP, deg_to_rad(orbit_target)) * distance_target * 0.55 * delta
	stay()

## The board never leaves the picture; far away it comes back to the middle by itself.
func stay() -> void:
	focus_target = home_focus + (focus_target - home_focus).limit_length(2.0 + 8.0 * maxf(0.0, 1.0 - distance_target / wide))

func view() -> Array: return [focus_target, distance_target, pitch_target, orbit_target]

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
	var yaw := deg_to_rad(orbit + sin(time * 0.17) * (0.0 if calm else drift))
	var tilt := deg_to_rad(pitch)
	var back := Vector3(sin(yaw) * cos(tilt), sin(tilt), cos(yaw) * cos(tilt))
	camera.position = focus + back * distance + kick
	camera.look_at(focus + kick * 0.5)
	ears.position = focus + Vector3(sin(yaw), 0.0, cos(yaw)) * distance * 0.33 + Vector3(0, 2.0, 0)
	ears.rotation.y = yaw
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
