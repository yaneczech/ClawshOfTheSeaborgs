class_name Fx
extends Node3D
## One-shot particles, decals and lights. Everything frees itself.

static var glow_texture: Texture2D
static var puff_texture: Texture2D

static func soft(hard := false) -> Texture2D:
	if glow_texture == null:
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		g.width = 64
		g.height = 64
		g.gradient = Gradient.new()
		g.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		g.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		glow_texture = g
		var noise := FastNoiseLite.new()
		noise.frequency = 0.035
		var image := Image.create(96, 96, true, Image.FORMAT_RGBA8)
		for y in 96:
			for x in 96:
				var d := Vector2(x - 48, y - 48).length() / 48.0
				var a := clampf((1.0 - d) * 1.8 + noise.get_noise_2d(x * 1.5, y * 1.5) * 1.2 - 0.15, 0.0, 1.0)
				image.set_pixel(x, y, Color(1, 1, 1, a * clampf((1.0 - d) * 3.0, 0, 1)))
		image.generate_mipmaps()
		puff_texture = ImageTexture.create_from_image(image)
	return puff_texture if hard else glow_texture

static func dot_mesh(size: float, color: Color, additive := false, puff := false) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if additive else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	m.albedo_texture = soft(puff)
	quad.material = m
	return quad

static var kept := {}              # one material of every sort; when the last one goes, the card forgets how to draw it

## Everything once, under the floor and behind the curtain. What the graphics card meets for the first time
## in the middle of a blow would stop the picture for up to a fifth of a second.
func rehearse() -> void:
	var at := Vector3(0, -10, 0)
	var to := at + Vector3(1, 0, 0)
	hit(at)
	dust(at)
	shards(at, Color.WHITE)
	screws(at)
	sparks(at, Vector3.UP)
	planks(at)
	wave(at, Color.WHITE, 1.0)
	bubble(at, Color.WHITE)
	jet(at, to, 0.3)
	flame(at, to, 0.3)
	bolt(at, to, 0.3)
	shell(at, to, 0.3)
	var things := get_children()
	var soap := ShaderMaterial.new()
	soap.shader = BorgActor.SOAP
	for m in [soap, Coat.surface("Rope")]: things.append(solid(bead(0.1), m))
	var crate := Coat.model("crate")
	Coat.dress(crate)
	add_child(crate)
	things.append(crate)
	for thing in things.slice(-3):
		thing.position = at
		get_tree().create_timer(1.0).timeout.connect(thing.queue_free)
	for thing in things:
		var worn := []
		if thing is GPUParticles3D: worn = [thing.process_material, thing.draw_pass_1.surface_get_material(0)]
		elif thing is MeshInstance3D: worn = [thing.material_override if thing.material_override != null else thing.mesh.surface_get_material(0)]
		for m in worn: kept[sort(m)] = m

## Materials with the same switches share a shader; colours and numbers do not matter.
static func sort(m: Material) -> String:
	if m is ShaderMaterial: return str(m.shader.get_instance_id())
	if m is ParticleProcessMaterial: return "p%s%s%s" % [m.particle_flag_rotate_y, m.damping_max > 0.0, m.emission_shape]
	return "%d %d %d %d %s %s" % [m.shading_mode, m.transparency, m.blend_mode, m.billboard_mode, m.emission_enabled, m.albedo_texture != null]

func burst(at: Vector3, options: Dictionary) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.one_shot = options.get("once", true)
	p.explosiveness = options.get("explosive", 0.95)
	p.amount = options.get("amount", 24)
	p.lifetime = options.get("life", 0.8)
	var m := ParticleProcessMaterial.new()
	m.direction = options.get("dir", Vector3.UP)
	m.spread = options.get("spread", 60.0)
	m.initial_velocity_min = options.get("speed", 3.0) * 0.35
	m.initial_velocity_max = options.get("speed", 3.0)
	m.gravity = options.get("gravity", Vector3(0, -9, 0))
	m.damping_min = options.get("damp", 0.0)
	m.damping_max = options.get("damp", 0.0) * 1.5
	m.scale_min = 0.45
	m.scale_max = 1.25
	m.angle_min = 0.0
	m.angle_max = 360.0
	if options.has("turn"): m.particle_flag_rotate_y = true      # solid bits lie every which way
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = options.get("radius", 0.15)
	var curve := CurveTexture.new()
	curve.curve = Curve.new()
	var grow: float = options.get("grow", 0.0)
	curve.curve.max_value = 4.0
	curve.curve.add_point(Vector2(0, 1.0 if grow == 0.0 else 0.35))
	curve.curve.add_point(Vector2(1, 0.0 if grow == 0.0 else grow))
	m.scale_curve = curve
	var ramp := GradientTexture1D.new()
	ramp.gradient = Gradient.new()
	var color: Color = options.get("color", Color.WHITE)
	var color_end: Color = options.get("end", Color(color, 0.0))
	ramp.gradient.colors = PackedColorArray([color, color, color_end])
	ramp.gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	m.color_ramp = ramp
	p.process_material = m
	if options.has("mesh"):
		p.draw_pass_1 = options.mesh
	else:
		p.draw_pass_1 = dot_mesh(options.get("size", 0.2), Color.WHITE, options.get("add", false), options.get("puff", false))
	p.position = at
	add_child(p)
	p.emitting = true
	if p.one_shot:
		get_tree().create_timer(p.lifetime * 2.0 + 0.3).timeout.connect(p.queue_free)
	return p

func light(at: Vector3, color: Color, energy: float, reach: float, time: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	add_child(l)
	var tween := create_tween()
	tween.tween_property(l, "light_energy", 0.0, time).set_ease(Tween.EASE_OUT)
	tween.tween_callback(l.queue_free)

func wave(at: Vector3, color: Color, reach: float, time := 0.4) -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.90
	mesh.outer_radius = 1.0
	mesh.rings = 48
	mesh.ring_segments = 6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	mesh.material = m
	ring.mesh = mesh
	ring.position = at + Vector3(0, 0.15, 0)
	ring.scale = Vector3.ONE * 0.2
	add_child(ring)
	var tween := create_tween()
	tween.tween_property(ring, "scale", Vector3(reach, 0.3, reach), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(m, "albedo_color", Color(color, 0.0), time)
	tween.tween_callback(ring.queue_free)

func dust(at: Vector3, amount := 10, power := 1.0) -> void:
	burst(at + Vector3(0, 0.08, 0), {"amount": amount, "life": 0.9, "speed": 1.6 * power, "gravity": Vector3(0, 0.15, 0), "damp": 2.6,
		"spread": 85.0, "size": 0.42, "grow": 1.5, "puff": true, "color": Color(0.50, 0.50, 0.40, 0.42), "end": Color(0.4, 0.45, 0.4, 0.0), "radius": 0.25})
	burst(at + Vector3(0, 0.1, 0), {"amount": amount, "life": 0.7, "speed": 3.4 * power, "size": 0.075, "puff": true, "color": Color(0.30, 0.29, 0.21)})

func hit(at: Vector3, power := 1) -> void:
	burst(at, {"amount": 14 + power * 8, "life": 0.32, "speed": 6.0 + power, "gravity": Vector3.ZERO, "spread": 180.0, "size": 0.13, "add": true, "color": Color(1.0, 0.82, 0.42), "end": Color(1, 0.3, 0.05, 0), "damp": 6.0})
	light(at, Color(1, 0.8, 0.5), 3.5, 3.0, 0.18)

## Flakes of boat paint.
func shards(at: Vector3, color: Color) -> void:
	for tone in [color, Color("15120f")]:
		var chip := BoxMesh.new()
		chip.size = Vector3(0.07, 0.015, 0.05)
		var m := StandardMaterial3D.new()
		m.albedo_color = tone
		m.roughness = 0.3
		chip.material = m
		burst(at, {"amount": 20, "life": 1.1, "speed": 6.0, "spread": 75.0, "mesh": chip, "radius": 0.25, "gravity": Vector3(0, -4, 0), "damp": 2.0, "turn": true})

static func flat(color: Color, glow := 0.0, rough := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

func solid(mesh: Mesh, m: Material, under: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	(under if under != null else self).add_child(node)
	return node

static func bead(radius: float, squash := 1.0) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0 * squash
	mesh.radial_segments = 20
	mesh.rings = 10
	return mesh

## The spear of a harpoon on its rope. Flies out, bites, and stays in the prey while it is dragged in.
func tether(gun: Gadget, prey: Node3D, flight: float, hold: float) -> void:
	var root := Node3D.new()
	add_child(root)
	var rope: Array[MeshInstance3D] = []
	var piece := CylinderMesh.new()
	piece.top_radius = 0.022
	piece.bottom_radius = 0.022
	piece.height = 1.0
	piece.radial_segments = 8
	for i in 16: rope.append(solid(piece, Coat.surface("Rope"), root))
	var spear := gun.spear
	# Its middle is the tip, the rope is tied to its tail.
	var hook := Node3D.new()
	root.add_child(hook)
	var copy := spear.duplicate(0) as Node3D
	hook.add_child(copy)
	copy.transform = Transform3D(spear.basis, spear.position - Vector3(Gadget.SPEAR.y, 0, 0))
	spear.visible = false
	var big := gun.global_basis.get_scale().x
	var long := (Gadget.SPEAR.y - Gadget.SPEAR.x) * big
	var seen := [gun.muzzle(), gun.global_transform * Vector3(Gadget.SPEAR.y, 0, 0)]
	var pose := func(t: float):
		if not is_instance_valid(prey): return
		if is_instance_valid(gun) and gun.is_inside_tree(): seen[0] = gun.muzzle()
		var from: Vector3 = seen[0]
		var goal: Vector3 = prey.position + Vector3(0, 0.38, 0)
		var ahead := goal - from
		ahead = ahead.normalized() if ahead.length() > 0.05 else Vector3.RIGHT
		var tip: Vector3 = (seen[1] as Vector3).lerp(goal, clampf(t / flight, 0.0, 1.0))
		var side := ahead.cross(Vector3.UP).normalized()
		hook.transform = Transform3D(Basis(ahead, side.cross(ahead), side).orthonormalized() * Basis.from_scale(Vector3.ONE * big), tip)
		var way := tip - ahead * long * 0.96 - from
		# As long as the tail is still inside the barrel there is nothing to see of the rope.
		var out := way.dot(ahead) > 0.02
		# Loose while it flies, taut and humming once it has bitten.
		var slack := 0.20 * (1.0 - clampf(t / flight, 0.0, 1.0)) + 0.05 * exp(-maxf(0.0, t - flight) * 9.0)
		var last := from
		for i in rope.size():
			rope[i].visible = out
			if not out: continue
			var k := float(i + 1) / rope.size()
			var at := from + way * k + (side * sin(k * 15.0 - t * 46.0) + Vector3.UP * cos(k * 11.0 - t * 38.0) * 0.6) * slack * sin(k * PI)
			var leg := at - last
			var y := leg if leg.length() > 0.001 else Vector3.UP * 0.001
			var x := y.normalized().cross(Vector3(0.3, 0.9, 0.2)).normalized()
			rope[i].transform = Transform3D(Basis(x, y, x.cross(y.normalized())), last + leg * 0.5)
			last = at
	pose.call(0.0)
	var tween := create_tween()
	tween.tween_method(pose, 0.0, flight + hold, flight + hold)
	tween.tween_callback(func():
		if is_instance_valid(spear): spear.visible = true
		root.queue_free())

## A trail that follows something flying.
func trail(node: Node3D, color: Color, time: float, size := 0.34, add := false, at := Vector3(0, 0.35, 0)) -> void:
	var smoke := burst(Vector3.ZERO, {"once": false, "explosive": 0.0, "amount": 90, "life": 0.45, "speed": 0.3, "gravity": Vector3.ZERO, "size": size, "puff": true, "add": add, "color": color, "end": Color(color, 0.0), "radius": 0.12})
	smoke.fixed_fps = 120    # at thirty steps a second a fast flight leaves separate puffs
	smoke.reparent(node, false)
	smoke.position = at
	var tween := smoke.create_tween()      # ends with the puffs when their carrier goes first
	tween.tween_interval(time)
	tween.tween_property(smoke, "emitting", false, 0.0)
	tween.tween_interval(0.6)
	tween.tween_callback(smoke.queue_free)

static var film: Shader

## A bubble closes around somebody.
func bubble(at: Vector3, color: Color) -> void:
	if film == null:
		film = Shader.new()
		film.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, shadows_disabled; uniform vec4 tint : source_color; uniform float fade = 1.0; void fragment() { float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.4); ALBEDO = tint.rgb; ALPHA = (0.05 + rim) * fade; }"
	var m := ShaderMaterial.new()
	m.shader = film
	m.set_shader_parameter("tint", color)
	var ball := solid(bead(0.95, 0.85), m)
	ball.position = at + Vector3(0, 0.35, 0)
	ball.scale = Vector3.ONE * 0.3
	var tween := create_tween()
	tween.tween_property(ball, "scale", Vector3.ONE, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(0.25)
	tween.tween_method(func(v: float): m.set_shader_parameter("fade", v), 1.0, 0.0, 0.4)
	tween.tween_callback(ball.queue_free)


# --- under water ------------------------------------------------------------------

static var ball: Texture2D

## One bubble: a bright rim, a spark of light and nothing inside.
static func bubble_picture() -> Texture2D:
	if ball == null:
		var image := Image.create(64, 64, true, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var p := Vector2(x - 31.5, y - 31.5) / 30.0
				var d := p.length()
				var rim := smoothstep(0.62, 0.92, d) * (1.0 - smoothstep(0.92, 1.0, d))
				var spark := 1.0 - smoothstep(0.08, 0.22, p.distance_to(Vector2(-0.38, -0.42)))
				image.set_pixel(x, y, Color(1, 1, 1, clampf(rim * 0.85 + spark + (0.10 if d < 0.95 else 0.0), 0, 1)))
		image.generate_mipmaps()
		ball = ImageTexture.create_from_image(image)
	return ball

static func bubble_mesh(size: float) -> QuadMesh:
	var quad := dot_mesh(size, Color.WHITE, true)
	(quad.material as StandardMaterial3D).albedo_texture = bubble_picture()
	return quad

## Bubbles do here what smoke does elsewhere.
func bubbles(at: Vector3, amount := 14, power := 1.0, size := 0.16) -> void:
	burst(at, {"amount": amount, "life": 1.5, "explosive": 0.75, "speed": 1.8 * power, "spread": 70.0, "gravity": Vector3(0, 2.2, 0), "damp": 1.6, "mesh": bubble_mesh(size),
		"color": Color(0.80, 1.0, 1.0, 0.9), "end": Color(0.8, 1.0, 1.0, 0.5), "radius": 0.22 * power})

## Bubbles that follow whoever is moving fast.
func wake(node: Node3D, time: float) -> void:
	var stream := burst(Vector3.ZERO, {"once": false, "explosive": 0.0, "amount": 40, "life": 0.8, "speed": 0.5, "spread": 180.0, "gravity": Vector3(0, 1.6, 0), "mesh": bubble_mesh(0.13), "color": Color(0.8, 1, 1, 0.9), "radius": 0.28})
	stream.fixed_fps = 120
	stream.reparent(node, false)
	stream.position = Vector3(0, 0.3, 0)
	var tween := stream.create_tween()
	tween.tween_interval(time)
	tween.tween_property(stream, "emitting", false, 0.0)
	tween.tween_interval(1.0)
	tween.tween_callback(stream.queue_free)

## Screws and springs instead of blood.
func screws(at: Vector3, amount := 10) -> void:
	var bolt := CylinderMesh.new()
	bolt.top_radius = 0.028
	bolt.bottom_radius = 0.018
	bolt.height = 0.13
	bolt.radial_segments = 6
	bolt.material = Coat.surface("Edge")
	var spring := TorusMesh.new()
	spring.inner_radius = 0.030
	spring.outer_radius = 0.050
	spring.rings = 10
	spring.ring_segments = 5
	spring.material = Coat.surface("Brass")
	for mesh in [bolt, spring]:
		burst(at, {"amount": amount, "life": 1.3, "speed": 5.2, "spread": 70.0, "gravity": Vector3(0, -7, 0), "damp": 1.0, "mesh": mesh, "radius": 0.12, "turn": true})

func sparks(at: Vector3, way: Vector3, amount := 40, time := 0.35) -> void:
	burst(at, {"amount": amount, "life": 0.4, "explosive": 0.2, "dir": way, "spread": 34.0, "speed": 7.5, "gravity": Vector3(0, -5, 0), "size": 0.075, "add": true, "color": Color(1.0, 0.80, 0.36), "end": Color(1.0, 0.25, 0.02, 0)})
	light(at, Color(1, 0.7, 0.35), 4.0, 3.5, time)

## A snapping claw makes a bubble that collapses with a flash; the wave does the rest.
func jet(from: Vector3, to: Vector3, time: float) -> void:
	var way := to - from
	light(from, Color(0.75, 0.95, 1.0), 9, 5, 0.22)
	burst(from, {"amount": 18, "life": 0.2, "speed": 6.0, "spread": 180.0, "gravity": Vector3.ZERO, "size": 0.18, "add": true, "color": Color(0.9, 1.0, 1.0), "damp": 14.0})
	burst(from, {"amount": 90, "life": 0.7, "explosive": 0.6, "dir": way.normalized(), "spread": 7.0, "speed": way.length() * 3.2, "gravity": Vector3(0, 0.8, 0), "damp": 5.0, "mesh": bubble_mesh(0.20), "color": Color(0.85, 1, 1, 0.95), "end": Color(0.8, 1, 1, 0.3), "radius": 0.10})
	# Rings of pressure run along the line, bigger and bigger.
	for i in 4:
		var hoop := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.86
		mesh.outer_radius = 1.0
		mesh.rings = 40
		mesh.ring_segments = 6
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(0.7, 0.95, 1.0, 0.0)
		mesh.material = m
		hoop.mesh = mesh
		hoop.basis = Basis(Quaternion(Vector3.UP, way.normalized()))
		hoop.position = from
		add_child(hoop)
		var tween := create_tween()
		tween.tween_interval(i * 0.045)
		tween.tween_method(func(t: float):
			hoop.position = from + way * t
			hoop.scale = Vector3.ONE * lerpf(0.10, 0.52, t)
			m.albedo_color.a = 0.75 * sin(t * PI), 0.01, 1.0, time)
		tween.tween_callback(hoop.queue_free)

## A tongue of fire along a line, with steam above it because this is still the sea.
func flame(from: Vector3, to: Vector3, time: float) -> void:
	var way := to - from
	for tone in [[Color(0.95, 0.22, 0.04, 0.95), 0.95, 1.5, 9.0, false], [Color(1.0, 0.62, 0.12, 1.0), 0.66, 1.2, 5.0, false], [Color(1.0, 0.85, 0.45, 0.95), 0.36, 1.0, 3.0, true]]:
		burst(from, {"amount": 70, "life": 0.45, "explosive": 0.15, "dir": way.normalized(), "spread": tone[3], "speed": way.length() * 3.0, "gravity": Vector3(0, 1.2, 0), "damp": 1.5,
			"size": tone[1], "grow": tone[2], "add": tone[4], "puff": true, "color": tone[0], "end": Color(0.75, 0.08, 0.10, 0.25), "radius": 0.06})
	bubbles(from.lerp(to, 0.6), 24, 1.3)
	light(from.lerp(to, 0.5), Color(1.0, 0.5, 0.2), 8, 5, time)

## Lightning from one place to another; it changes its mind a few times before it goes out.
func bolt(from: Vector3, to: Vector3, time: float) -> void:
	var piece := BoxMesh.new()
	piece.size = Vector3(0.085, 1.0, 0.085)
	var m := flat(Color(0.30, 0.80, 1.0), 6.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var parts: Array[MeshInstance3D] = []
	for i in 7: parts.append(solid(piece, m))
	var pose := func(_t: float):
		var last := from
		for i in parts.size():
			var next := from.lerp(to, float(i + 1) / parts.size())
			if i < parts.size() - 1: next += Vector3(randf_range(-0.16, 0.16), randf_range(-0.16, 0.16), randf_range(-0.16, 0.16))
			var leg := next - last
			var y := leg if leg.length() > 0.001 else Vector3.UP * 0.001
			var x := y.normalized().cross(Vector3(0.3, 0.9, 0.2)).normalized()
			parts[i].transform = Transform3D(Basis(x, y, x.cross(y.normalized())), last + leg * 0.5)
			last = next
	pose.call(0.0)
	var tween := create_tween()
	for i in 5:
		tween.tween_interval(time / 5.0)
		tween.tween_callback(pose.bind(0.0))
	tween.tween_callback(func(): for part in parts: part.queue_free())
	light(to, Color(0.5, 0.85, 1.0), 7, 4, time)
	burst(to, {"amount": 22, "life": 0.35, "speed": 4.5, "spread": 180.0, "gravity": Vector3.ZERO, "size": 0.10, "add": true, "color": Color(0.7, 0.95, 1.0), "damp": 5.0})

## A shell in a high arc; whoever called this waits until it lands.
func shell(from: Vector3, to: Vector3, time: float) -> void:
	var one := solid(bead(0.13), flat(Color("c8f02a"), 0.6))
	one.position = from
	wake(one, time)
	var tween := create_tween()
	tween.tween_method(func(t: float): one.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 2.6, 0), 0.0, 1.0, time)
	tween.tween_callback(func(): one.visible = false)
	tween.tween_interval(1.4)      # its bubbles are still rising
	tween.tween_callback(one.queue_free)

## A crate that gives up.
func planks(at: Vector3) -> void:
	var board := BoxMesh.new()
	board.size = Vector3(0.34, 0.03, 0.09)
	board.material = Coat.surface("Wood")
	burst(at, {"amount": 26, "life": 1.3, "speed": 6.0, "spread": 75.0, "gravity": Vector3(0, -8, 0), "damp": 1.0, "mesh": board, "radius": 0.3, "turn": true})
