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

## The bell of the plunger flies to `goal` on a rod that slides out of its sleeves, sticks, and stays there until it is told to let go.
func pole(gun: Gadget, goal: Vector3, flight: float) -> Callable:
	var root := Node3D.new()
	add_child(root)
	var sleeves: Array[MeshInstance3D] = []
	for i in 3:
		var pipe := CylinderMesh.new()
		pipe.top_radius = 0.062 - i * 0.010
		pipe.bottom_radius = pipe.top_radius
		pipe.height = 1.0
		pipe.radial_segments = 14
		sleeves.append(solid(pipe, Coat.surface("Chrome" if i % 2 == 0 else "Alloy"), root))
	var bell := Node3D.new()
	root.add_child(bell)
	var copy := gun.cup.duplicate(0) as Node3D
	bell.add_child(copy)
	copy.transform = Transform3D(gun.cup.basis, gun.cup.position - Vector3(Gadget.BELL.y, 0, 0))
	var cup := gun.cup
	cup.visible = false
	var big := gun.global_basis.get_scale().x
	var long := (Gadget.BELL.y - Gadget.BELL.x) * big
	var seen := [gun.muzzle(), gun.global_transform * Vector3(Gadget.BELL.y, 0, 0)]
	var first: Vector3 = (goal - (seen[0] as Vector3)).normalized()
	var pose := func(t: float):
		if is_instance_valid(gun) and gun.is_inside_tree(): seen[0] = gun.muzzle()
		var from: Vector3 = seen[0]
		var tip: Vector3 = (seen[1] as Vector3).lerp(goal, ease(clampf(t / flight, 0.0, 1.0), 0.8))
		var tail := tip - first * long
		# Its owner comes right behind it, so it may not look back.
		var side := first.cross(Vector3.UP).normalized()
		# Flat when it hits, then it shakes like jelly.
		var after := maxf(0.0, t - flight)
		var flat := 0.45 * exp(-after * 9.0) * cos(after * 34.0) if t >= flight else -0.10 * sin(t / flight * PI)
		bell.transform = Transform3D(Basis(first, side.cross(first), side).orthonormalized() * Basis.from_scale(Vector3(1.0 - flat * 0.6, 1.0 + flat * 0.5, 1.0 + flat * 0.5) * big), tip)
		var way := tail + first * 0.05 - from
		var out := way.dot(first) > 0.04
		for i in sleeves.size():
			sleeves[i].visible = out
			if not out: continue
			var leg := way / 3.0
			var x := leg.normalized().cross(Vector3(0.3, 0.9, 0.2)).normalized()
			sleeves[i].transform = Transform3D(Basis(x, leg * 1.04, x.cross(leg.normalized())), from + leg * (i + 0.5))
	pose.call(0.0)
	var tween := create_tween()
	tween.tween_method(pose, 0.0, flight + 4.0, flight + 4.0)
	var let_go := func():
		if is_instance_valid(cup): cup.visible = true
		if not is_instance_valid(root) or root.is_queued_for_deletion(): return
		tween.kill()
		root.queue_free()
	tween.tween_callback(let_go)
	return let_go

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

## Pale inside and magenta around, like the arc in the mouth of the eel: it has to be seen on sand and on every colour of a crew.
const VOLT := Color("ff2f86")
const BOLT := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled;
void fragment() {
	float d = abs(UV.y * 2.0 - 1.0);
	float heat = COLOR.r;      // white hot while the current runs, magenta as it cools
	float core = (1.0 - smoothstep(0.10, 0.26, d)) * smoothstep(0.15, 0.6, heat);
	ALBEDO = mix(vec3(1.0, 0.03, 0.24) * (0.7 + heat), vec3(1.9, 1.6, 1.8), core);
	ALPHA = max(core, pow(1.0 - d, 2.4) * 0.8) * COLOR.a;
}"
static var bolt_paint: ShaderMaterial

## A discharge the way it really goes: a thin channel feels its way over, and only when it touches does the current
## rush through, two more times along the same way, and the channel glows out. No more than three flashes, and never quite dark between them.
## Either end may be a Callable that tells where it is now: the lightning keeps hold of what moves.
func bolt(from: Variant, to: Variant, time: float, crawl := false) -> void:
	if bolt_paint == null:
		bolt_paint = ShaderMaterial.new()
		bolt_paint.shader = Shader.new()
		bolt_paint.shader.code = BOLT
	var ends := [from, to].map(func(one): return one.call() if one is Callable else one)
	var mesh := ImmediateMesh.new()
	var node := solid(mesh, bolt_paint)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 3.0
	# The whole tree is grown once, for a way one long along X; every picture only stretches it between the ends.
	var trunk := jagged(Vector3.ZERO, Vector3.RIGHT, 0.17, 5)
	var twigs := []            # [where on the trunk, its line, how wide]
	for i in 5:
		var at := randi_range(4, trunk.size() - 6)
		var tip := trunk[at] + Vector3(randf_range(0.12, 0.30), randf_range(-0.24, 0.24), randf_range(-0.36, 0.36))
		var twig := jagged(trunk[at], tip, 0.20, 3)
		twigs.append([at, twig, 0.085])
		var knot := randi_range(3, 5)
		twigs.append([at, jagged(twig[knot], twig[knot] + (tip - trunk[at]).rotated(Vector3.UP, randf_range(-1.1, 1.1)) * 0.5, 0.22, 2), 0.05])
	var webs := []             # what runs over the shell
	if crawl:
		for i in 4:
			var spot := scatter()
			var flat_shell := Vector3(0.50, 0.20, 0.42)
			webs.append(jagged(spot * flat_shell, (spot + scatter() * 0.8).normalized() * flat_shell, 0.16, 3))
	var hit_yet := [false]
	var pose := func(t: float):
		for i in 2:
			var one = [from, to][i]
			if one is Callable and one.is_valid(): ends[i] = one.call()
		var start: Vector3 = ends[0]
		var way: Vector3 = ends[1] - start
		var grown := clampf(t / 0.14, 0.0, 1.0)
		if grown >= 1.0 and not hit_yet[0]:
			hit_yet[0] = true
			light(ends[1], VOLT.lerp(Color.WHITE, 0.35), 3.5, 3.0, time * 0.8)
			burst(ends[1], {"amount": 16, "life": 0.55, "speed": 4.5, "spread": 180.0, "gravity": Vector3(0, -5, 0), "size": 0.055, "add": true, "color": Color(1.0, 0.6, 0.8), "damp": 2.0})
			if crawl: bubbles(ends[1], 8)
		var heat := 0.35
		if grown >= 1.0:
			heat = 0.0
			for stroke: Array in [[0.14, 1.0], [0.38, 0.75], [0.58, 0.55]]:
				if t >= stroke[0]: heat = maxf(heat, stroke[1] * exp(-(t - stroke[0]) * 9.0))
			heat = maxf(heat, 0.30 * (1.0 - smoothstep(0.70, 1.0, t)))
		var fade := 1.0 - smoothstep(0.72, 1.0, t)
		var side := way.cross(Vector3.UP)
		side = (side.normalized() if side.length() > 0.001 else Vector3.BACK) * clampf(way.length(), 0.45, 1.4)
		var frame := Transform3D(Basis(way, side.cross(way.normalized()), side), start)
		var camera := get_viewport().get_camera_3d()
		if camera == null: return
		var eye := to_local(camera.global_position)
		mesh.clear_surfaces()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		ribbon(mesh, frame, trunk.slice(0, maxi(2, ceili(trunk.size() * grown))), eye, lerpf(0.13, 0.42, heat), 0.7, heat, fade)
		for twig: Array in twigs:
			if twig[0] < trunk.size() * grown: ribbon(mesh, frame, twig[1], eye, twig[2] * (0.8 + heat), 0.1, heat * 0.8, fade * minf(1.0, 0.25 + heat * 1.4))
		if grown >= 1.0:
			var shell := Transform3D(Basis.IDENTITY, ends[1])
			for web: PackedVector3Array in webs: ribbon(mesh, shell, web, eye, 0.10, 0.2, heat, fade * minf(1.0, 0.2 + heat * 1.5))
		mesh.surface_end()
	pose.call(0.0)
	var tween := create_tween()
	tween.tween_method(pose, 0.0, 1.0, time)
	tween.tween_callback(node.queue_free)

static func scatter() -> Vector3: return Vector3(randf_range(-1, 1), randf_range(-0.1, 0.8), randf_range(-1, 1)).normalized()

## A line broken in the middle again and again, each time by half as much: big bends with small ones on them.
static func jagged(from: Vector3, to: Vector3, wild: float, times: int) -> PackedVector3Array:
	var line := PackedVector3Array([from, to])
	var stray := from.distance_to(to) * wild
	for round_ in times:
		var finer := PackedVector3Array()
		for i in line.size() - 1:
			finer.append(line[i])
			finer.append((line[i] + line[i + 1]) * 0.5 + Vector3(randf_range(-0.4, 0.4), randf_range(-1, 1), randf_range(-1, 1)) * stray)
		finer.append(line[-1])
		line = finer
		stray *= 0.52
	return line

## A strip that always faces the camera, without gaps in the bends. `thin`: what is left of the width at its end.
static func ribbon(mesh: ImmediateMesh, frame: Transform3D, line: PackedVector3Array, eye: Vector3, wide: float, thin: float, heat: float, fade: float) -> void:
	line = frame * line
	var last := line.size() - 1
	var left := Vector3.ZERO
	var right := Vector3.ZERO
	mesh.surface_set_color(Color(clampf(heat, 0.0, 1.0), 0, 0, fade))
	for i in line.size():
		var side := (line[mini(i + 1, last)] - line[maxi(i - 1, 0)]).cross(eye - line[i]).normalized() * wide * 0.5 * lerpf(1.0, thin, float(i) / last)
		var a := line[i] + side
		var b := line[i] - side
		if i > 0:
			for one: Array in [[left, 0], [right, 1], [a, 0], [a, 0], [right, 1], [b, 1]]:
				mesh.surface_set_uv(Vector2(0, one[1]))
				mesh.surface_add_vertex(one[0])
		left = a
		right = b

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
