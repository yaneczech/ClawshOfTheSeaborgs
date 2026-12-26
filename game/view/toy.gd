class_name Toy
extends Node3D
## Something small in the reef that answers when it is poked. It never touches the rules.

const KINDS := ["shell", "can", "star", "anchor", "tire", "urchin", "duck"]
var kind := ""
var reach := 0.5                    # how large it is for the mouse
var middle := Vector3(0, 0.2, 0)
var high := 0.9                     # where its words come from
var pokes := 0
var acting := false
var hovered := false
var home := Vector3.ZERO
var time := randf() * 10.0
var wobble := 0.0
var body := Node3D.new()            # everything hangs here, so that the whole can sway
var parts := {}
var ground: Callable = func(_x, _z): return 0.0
var roof: Callable = func(_at, _room): return 0.0      # how high the reef reaches
var quills: Array[MultiMesh] = []   # of the urchin: spikes and their tips
var say: Callable = func(_line): pass
var fx: Fx
# The duck does not stand anywhere.
var course: Curve3D                 # its way through this reef
var route: Curve3D
var gone := 0.0
var hurry := 1.0
var halt := false
var whirl := 0.0

static var paints := {}
static var round_one: SphereMesh
static var moulds := {}

static func paint(color: Color, rough := 0.35) -> StandardMaterial3D:
	var key := [color, rough]
	if not paints.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.rim_enabled = true
		m.rim = 0.25
		paints[key] = m
	return paints[key]

func shape(under: Node3D, mesh: Mesh, at: Vector3, stretch: Vector3, color: Color, rough := 0.35) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.scale = stretch
	node.material_override = paint(color, rough)
	under.add_child(node)
	return node

## A ball pressed into a shape: `form` gets a direction and says where the skin is there.
func mould(under: Node3D, label: String, at: Vector3, look: Material, form: Callable) -> MeshInstance3D:
	var key := kind + label
	if not moulds.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(0)
		var across := 40
		var down := 24
		var skin := func(i: int, k: int) -> Vector3:
			var a := PI * k / down
			var b := TAU * (i % across) / across
			return form.call(Vector3(cos(b) * sin(a), cos(a), sin(b) * sin(a)))
		for k in down: for i in across:
			for corner in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				tool.add_vertex(skin.call(i + corner[0], k + corner[1]))
		tool.index()
		tool.generate_normals()
		moulds[key] = tool.commit()
	var node := MeshInstance3D.new()
	node.mesh = moulds[key]
	node.position = at
	node.material_override = look
	under.add_child(node)
	return node

func ball(under: Node3D, at: Vector3, stretch: Vector3, color: Color, rough := 0.35) -> MeshInstance3D:
	if round_one == null:
		round_one = SphereMesh.new()
		round_one.radial_segments = 28
		round_one.rings = 14
	return shape(under, round_one, at, stretch, color, rough)

func joint(under: Node3D, label: String, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = at
	under.add_child(node)
	parts[label] = node
	return node

func model(under: Node3D, label: String) -> Node3D:
	var node := Coat.model(label)
	under.add_child(node)
	Coat.dress(node)
	return node

## White with a black middle that looks up to the camera.
func eye(under: Node3D, label: String, at: Vector3, size: float, look := Vector3(0.3, 0.8, 0.0)) -> void:
	var node := joint(under, label, at)
	ball(node, Vector3.ZERO, Vector3.ONE * size, Color("f6f4ea"), 0.15)
	ball(node, look.normalized() * size * 0.30, Vector3.ONE * size * 0.56, Color("0b0a10"), 0.05)
	ball(node, look.normalized() * size * 0.52 + Vector3(0, size * 0.08, size * 0.10), Vector3.ONE * size * 0.15, Color.WHITE, 0.1)

func setup(new_kind: String) -> Toy:
	kind = new_kind
	add_child(body)
	match kind:
		"shell":
			reach = 0.62
			body.scale = Vector3.ONE * 1.35
			body.rotation.y = -PI * 0.5
			model(body, "scallop").scale.y = 0.55
			ball(body, Vector3(0.02, 0.05, 0), Vector3(0.40, 0.09, 0.62), Color("e8668c"), 0.25)
			var head := joint(body, "head", Vector3(0.10, 0.09, 0))
			for s in [-1, 1]: eye(head, "eye%d" % s, Vector3(0, 0.03, s * 0.10), 0.17, Vector3(0.55, 0.8, 0))
			head.scale = Vector3.ONE * 0.01
			# What it puts on for company.
			var makeup := joint(head, "makeup")
			for s in [-1, 1]:
				ball(makeup, Vector3(-0.025, 0.055, s * 0.10), Vector3(0.185, 0.175, 0.19), Color("8a3cff"), 0.3)
				ball(makeup, Vector3(0.16, 0.0, s * 0.035), Vector3(0.07, 0.07, 0.10), Color("ff1040"), 0.1)
			ball(makeup, Vector3(0.17, -0.045, 0), Vector3(0.07, 0.06, 0.15), Color("ff1040"), 0.1)
			makeup.visible = false
			parts.pearl = ball(body, Vector3(0.02, 0.10, 0), Vector3.ONE * 0.13, Color("fff2e4"), 0.08)
			parts.pearl.visible = false
			var lid := joint(body, "lid", Vector3(-0.20, 0.05, 0))
			model(lid, "scallop").position = Vector3(0.20, 0.0, 0)
		"can":
			reach = 0.62
			body.rotation.y = -1.15
			var tin := joint(body, "tin")
			tin.scale = Vector3.ONE * 1.8
			model(tin, "can").rotation.y = deg_to_rad(-20)
			var crab := joint(body, "crab", Vector3(0.05, 0.27, 0))
			ball(crab, Vector3.ZERO, Vector3(0.34, 0.26, 0.30), Color("f0642a"))
			for s in [-1, 1]:
				ball(crab, Vector3(0.10, 0.16, s * 0.08), Vector3(0.05, 0.20, 0.05), Color("d84a20"))
				eye(crab, "eye%d" % s, Vector3(0.12, 0.27, s * 0.085), 0.13)
				var claw := joint(crab, "claw%d" % s, Vector3(0.12, -0.02, s * 0.17))
				ball(claw, Vector3(0.07, 0, s * 0.05), Vector3(0.20, 0.12, 0.13), Color("ff7a34"))
				ball(claw, Vector3(0.18, 0.045, s * 0.05), Vector3(0.15, 0.06, 0.07), Color("ff7a34"))
				ball(claw, Vector3(0.18, -0.035, s * 0.05), Vector3(0.13, 0.05, 0.06), Color("ffa060"))
				for i in 2:
					var leg := joint(crab, "leg%d%d" % [s, i], Vector3(-0.02 - i * 0.10, -0.08, s * 0.12))
					ball(leg, Vector3(0, -0.09, s * 0.05), Vector3(0.05, 0.24, 0.05), Color("d84a20"))
			var cap := joint(crab, "cap")
			ball(cap, Vector3(-0.04, 0.12, 0), Vector3(0.32, 0.24, 0.34), Color("ff6fc0"), 0.3)
			for i in 9: ball(cap, Vector3(-0.04 + cos(i * 0.7) * 0.15, 0.10 + (i % 3) * 0.04, sin(i * 0.7) * 0.17), Vector3.ONE * (0.08 + 0.03 * (i % 3)), Color("f4fbff"), 0.1)
			cap.visible = false
			var bare := joint(crab, "bare")
			ball(bare, Vector3(-0.22, -0.02, 0), Vector3(0.30, 0.22, 0.22), Color("ffb0a0"), 0.3)
			ball(bare, Vector3(-0.36, 0.05, 0.04), Vector3(0.18, 0.15, 0.15), Color("ffb0a0"), 0.3)
			bare.add_child(censor())
			bare.visible = false
		"star":
			reach = 0.60
			body.scale = Vector3.ONE * 1.35
			var flip := joint(body, "flip", Vector3(0, 0.05, 0))
			model(flip, "starfish").position.y = -0.05
			# The face is on the belly: nobody sees it before it turns over.
			for s in [-1, 1]: eye(flip, "eye%d" % s, Vector3(s * 0.075, -0.045, 0.035), 0.11, Vector3(0, -1, 0.15))
			ball(flip, Vector3(0, -0.045, -0.05), Vector3(0.12, 0.03, 0.045), Color("5a1020"))
			var shades := joint(flip, "shades")
			for s in [-1, 1]: ball(shades, Vector3(s * 0.078, -0.115, 0.035), Vector3(0.145, 0.03, 0.11), Color("08070c"), 0.05)
			ball(shades, Vector3(0, -0.115, 0.055), Vector3(0.12, 0.025, 0.025), Color("08070c"), 0.05)
			shades.visible = false
		"anchor":
			reach = 0.85
			middle = Vector3(0, 0.95, 0)
			high = 2.6
			body.rotation.y = PI * 0.5
			var iron := joint(body, "iron")
			model(iron, "anchor").scale = Vector3.ONE * 0.85
			var link := TorusMesh.new()
			link.inner_radius = 0.055
			link.outer_radius = 0.10
			link.rings = 16
			link.ring_segments = 8
			var chain := joint(iron, "chain", Vector3(0, 1.98, 0))
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = link
			many.instance_count = 34
			for i in 34: many.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(PI * 0.5, 0, PI * 0.5 if i % 2 == 0 else 0.0)).scaled_local(Vector3(1.0, 1.0, 1.25)), Vector3(0, i * 0.15, 0)))
			var links := MultiMeshInstance3D.new()
			links.multimesh = many
			links.material_override = paint(Color("7a6250"), 0.7)
			# Its shadow would lie across the board.
			links.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chain.add_child(links)
			parts.links = many
			var boot := joint(body, "boot")
			var rubber := Color("1f7d38")
			var shaft := CylinderMesh.new()
			shaft.top_radius = 0.26
			shaft.bottom_radius = 0.21
			shaft.height = 0.85
			shape(boot, shaft, Vector3(0, 0.62, 0), Vector3.ONE, rubber)
			ball(boot, Vector3(0, 1.04, 0), Vector3(0.44, 0.03, 0.44), Color("0c1410"), 0.8)
			ball(boot, Vector3(0, 0.24, -0.20), Vector3(0.46, 0.42, 0.86), rubber)
			ball(boot, Vector3(0, 0.07, -0.20), Vector3(0.50, 0.14, 0.92), Color("f2e6c0"), 0.6)
			boot.scale = Vector3.ONE * 1.25
			boot.visible = false
		"tire":
			reach = 0.75
			model(joint(body, "wheel"), "tire")
			var fish := joint(body, "fish")
			var tone := Color("ffc21a")
			ball(fish, Vector3.ZERO, Vector3(0.46, 0.32, 0.19), tone, 0.2)
			for x in [-0.03, 0.09]: ball(fish, Vector3(x, 0, 0), Vector3(0.05, 0.31, 0.196), Color("1746c8"), 0.2)
			var tail := joint(fish, "tail", Vector3(-0.20, 0, 0))
			for s in [-1, 1]: ball(tail, Vector3(-0.09, s * 0.07, 0), Vector3(0.22, 0.10, 0.03), Color("ff8a1a")).rotation.z = -s * 0.6
			ball(fish, Vector3(-0.02, 0.17, 0), Vector3(0.20, 0.12, 0.03), Color("ff8a1a"))
			for s in [-1, 1]: eye(fish, "eye%d" % s, Vector3(0.15, 0.05, s * 0.075), 0.09, Vector3(0.3, 0.3, s))
			at_rest()
		"urchin":
			reach = 0.60
			middle = Vector3(0, 0.3, 0)
			var round_body := joint(body, "round", Vector3(0, 0.27, 0))
			ball(round_body, Vector3.ZERO, Vector3(0.56, 0.48, 0.56), Color("8a2f9e"), 0.4)
			for s in [-1, 1]: eye(round_body, "eye%d" % s, Vector3(s * 0.11, 0.13, 0.20), 0.17, Vector3(s * -0.12, 0.45, 0.9))
			var spike := CylinderMesh.new()
			spike.top_radius = 0.009
			spike.bottom_radius = 0.027
			spike.height = 0.34
			spike.radial_segments = 8
			spike.rings = 0
			var tip := SphereMesh.new()
			tip.radius = 0.026
			tip.height = 0.052
			tip.radial_segments = 10
			tip.rings = 5
			for one in [[spike, Color("4b1a78")], [tip, Color("ff9be6")]]:
				var many := MultiMesh.new()
				many.transform_format = MultiMesh.TRANSFORM_3D
				many.mesh = one[0]
				many.instance_count = QUILLS
				var node := MultiMeshInstance3D.new()
				node.multimesh = many
				node.material_override = paint(one[1], 0.35)
				node.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
				round_body.add_child(node)
				quills.append(many)
			var bubble := MeshInstance3D.new()
			bubble.mesh = round_one
			var film := StandardMaterial3D.new()
			film.albedo_color = Color(0.75, 0.95, 1.0, 0.28)
			film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			film.roughness = 0.05
			film.rim_enabled = true
			film.rim = 1.0
			bubble.material_override = film
			bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bubble.visible = false
			body.add_child(bubble)
			parts.bubble = bubble
			bristle(1.0)
		"duck":
			reach = 0.62
			middle = Vector3(0, 0.25, 0)
			var tone := Color("ffb000")          # the cold light turns a purer yellow green
			var skin := paint(tone, 0.2)
			var bill := paint(Color("ff4a14"), 0.25)
			for one in [[skin, Color("ff5a00"), 0.35], [bill, Color("ff2000"), 0.25]]:
				one[0].emission_enabled = true
				one[0].emission = one[1]
				one[0].emission_energy_multiplier = one[2]
			# Blown into a mould: a full breast, a flat bottom and a tail that turns up.
			mould(body, "body", Vector3(0, 0.20, 0), skin, func(d: Vector3):
				var back := smoothstep(0.30, 1.0, -d.x)
				var p := Vector3(d.x * 0.43, d.y * 0.24, d.z * 0.29 * (1.0 - 0.62 * back))
				p.y = lerpf(p.y, p.y * 0.35 + 0.17, back)
				p.x -= 0.07 * back
				if d.y > 0.0: p.y += 0.13 * exp(-((d.x - 0.52) ** 2 + d.z ** 2) * 7.0)
				if p.y < -0.17: p.y = -0.17 + (p.y + 0.17) * 0.25
				return p)
			for s in [-1.0, 1.0]:
				# Three feathers at the tip of the wing.
				mould(body, "wing%d" % s, Vector3(-0.06, 0.24, s * 0.255), skin, func(d: Vector3):
					var back := smoothstep(0.0, 1.0, -d.x)
					var notch := 1.0 - 0.16 * back * absf(sin(d.y * 4.2))
					return Vector3(d.x * 0.25 * notch, d.y * 0.135 * (1.0 - 0.35 * back) + 0.11 * back, d.z * 0.055 + s * (0.035 * back - 0.02 * absf(d.y))))
			var head := joint(body, "head", Vector3(0.24, 0.53, 0))
			mould(head, "head", Vector3.ZERO, skin, func(d: Vector3):
				# Cheeks.
				return Vector3(d.x * 0.205, d.y * 0.205, d.z * (0.20 + 0.025 * exp(-(d.y + 0.35) ** 2 * 6.0))))
			mould(head, "bill", Vector3(0.215, -0.035, 0), bill, func(d: Vector3):
				var ahead := maxf(0.0, d.x)
				return Vector3(d.x * 0.125, d.y * 0.034 + 0.045 * ahead * ahead + 0.02 * d.z * d.z, d.z * (0.095 + 0.035 * ahead)))
			mould(head, "lip", Vector3(0.195, -0.075, 0), bill, func(d: Vector3): return Vector3(d.x * 0.095, d.y * 0.022, d.z * 0.085))
			var lid := paint(Color("e08a00"), 0.3)
			for s in [-1.0, 1.0]:
				var eye := joint(head, "eye%d" % s, Vector3(0.135, 0.065, s * 0.115))
				eye.rotation.y = -s * 0.62
				ball(eye, Vector3.ZERO, Vector3.ONE * 0.115, Color("fbfaf0"), 0.08)
				ball(eye, Vector3(0.030, -0.006, 0), Vector3.ONE * 0.074, Color("0b0a10"), 0.05)
				ball(eye, Vector3(0.062, 0.014, 0.012), Vector3.ONE * 0.018, Color.WHITE, 0.05)
				# It has seen everything.
				mould(eye, "lid", Vector3.ZERO, lid, func(d: Vector3): return Vector3(d.x, maxf(d.y, 0.16), d.z) * 0.066)
			visible = false
	return self

## The black bar of television.
func censor() -> Node3D:
	var bar := MeshInstance3D.new()
	var plate := QuadMesh.new()
	plate.size = Vector2(0.98, 0.25)
	bar.mesh = plate
	var black := StandardMaterial3D.new()
	black.albedo_color = Color.BLACK
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	black.no_depth_test = true
	black.render_priority = 10
	black.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bar.material_override = black
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.position = Vector3(-0.42, 0.0, 0)
	var sign := Label3D.new()
	sign.text = Words.TOYS.can.bar
	sign.font = Ui.font("head")
	sign.font_size = 96
	sign.pixel_size = 0.0021
	sign.outline_size = 0
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.no_depth_test = true
	sign.render_priority = 11
	bar.add_child(sign)
	return bar

## For its picture in the collection: shows what a poke would.
func pose() -> void:
	match kind:
		"shell":
			parts.lid.rotation.z = 0.95
			parts.head.scale = Vector3.ONE
			parts.pearl.visible = true
			parts.pearl.position = Vector3(0.24, 0.10, 0)
		"can": parts.crab.position.x = 0.62
		"star": parts.flip.rotation.x = PI
		"anchor": parts.links.visible_instance_count = 5
		"tire":
			parts.fish.position = Vector3(0, 0.62, 0.1)
			parts.fish.rotation = Vector3(0, -0.5, 0.15)
		"duck": visible = true
	if kind == "duck": body.rotation.y = -0.6

func at_rest() -> void:
	parts.fish.position = Vector3(0, 0.13, 0.02)
	parts.fish.rotation = Vector3(0, -0.9, 0.75)

func _process(delta: float) -> void:
	time += delta
	wobble = move_toward(wobble, 1.0 if hovered and not acting else 0.0, delta * 6.0)
	body.rotation.x = sin(time * 11.0) * 0.07 * wobble
	match kind:
		# Now and then it opens a little by itself.
		"shell": if not acting: parts.lid.rotation.z = 0.06 + 0.16 * maxf(0.0, sin(time * 0.9) - 0.8) * 5.0 + 0.12 * wobble
		"can": if not acting: parts.crab.position.x = 0.05 + 0.16 * wobble
		"anchor":
			if not acting: parts.iron.rotation.x = sin(time * 0.8) * 0.02
		"tire": parts.tail.rotation.y = sin(time * (22.0 if acting else 5.0)) * 0.5
		"urchin": if not acting: bristle(1.0 + 0.12 * wobble + 0.03 * sin(time * 1.6))
		"duck": swim(delta)

func poke() -> void:
	if acting: return
	pokes += 1
	acting = true
	match kind:
		"shell": await shell()
		"can": await can()
		"star": await star()
		"anchor": await anchor()
		"tire": await tire()
		"urchin": await urchin()
		"duck": await duck()
	acting = false

## Every poke is another act; after the last one it starts again.
func act() -> int: return (pokes - 1) % Words.TOYS[kind].acts.size()

func line(number := 0) -> void: say.call(Words.TOYS[kind].acts[act()][number])

func pause(seconds: float) -> void: await create_tween().tween_interval(seconds).finished

func gape(angle: float, seconds: float) -> void:
	var move := create_tween().set_parallel()
	move.tween_property(parts.lid, "rotation:z", angle, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	move.tween_property(parts.head, "scale", Vector3.ONE * (1.0 if angle > 0.2 else 0.01), seconds * 0.7)
	await move.finished
	if angle < 0.2: Sfx.play("click", 0.0, -2.0, 0.7)

func wink() -> void:
	var move := create_tween()
	move.tween_property(parts["eye1"], "scale:y", 0.12, 0.08)
	move.tween_interval(0.22)
	move.tween_property(parts["eye1"], "scale:y", 1.0, 0.10)
	await move.finished

func shell() -> void:
	var pearl: Node3D = parts.pearl
	Sfx.play("bubble", 0.05, -7.0, 0.8)
	fx.bubbles(global_position + Vector3(0, 0.3, 0.2), 14, 1.2, 0.10)
	await gape(1.05, 0.40)
	line()
	match act():
		0:
			await pause(0.9)
			await wink()
			await pause(0.3)
			line(1)
			await pause(0.5)
			await wink()
			await pause(1.0)
		1:
			# Caught without make-up. Something rattles inside, and then: ta-da.
			await pause(0.7)
			await gape(0.0, 0.10)
			for i in 5:
				Sfx.play("scrape" if i % 2 == 0 else "click", 0.2, -13.0, 1.8)
				fx.dust(global_position + Vector3(0, 0.25, 0), 3, 0.4)
				body.position.x = 0.06 if i % 2 == 0 else -0.06
				await pause(0.16)
			body.position.x = 0.0
			parts.makeup.visible = true
			Sfx.play("reward", 0.0, -10.0, 1.2)
			await gape(1.15, 0.45)
			line(1)
			await pause(0.8)
			await wink()
			await pause(1.4)
		2:
			await pause(0.9)
			var puff := create_tween()
			puff.tween_property(parts.head, "scale", Vector3(1.1, 1.25, 1.35), 0.35)
			puff.tween_property(parts.head, "scale", Vector3.ONE, 0.06)
			await puff.finished
			pearl.visible = true
			Sfx.play("spit", 0.0, -4.0, 1.3)
			line(1)
			var spit := create_tween()
			spit.tween_method(func(t: float): pearl.position = Vector3(0.05 + t * 0.75, 0.12 + sin(t * PI) * 0.55 - t * 0.05, 0.12 * t), 0.0, 1.0, 0.5)
			spit.tween_method(func(t: float): pearl.position = Vector3(0.80 + t * 0.12, 0.07 + absf(sin(t * PI * 2.0)) * 0.10 * (1.0 - t), 0.12), 0.0, 1.0, 0.45)
			await spit.finished
			await gape(0.0, 0.12)
			await pause(1.3)
			# Second thoughts.
			await gape(1.05, 0.25)
			line(2)
			await pause(0.9)
			var from := pearl.position
			Sfx.play("whoosh", 0.0, -9.0, 1.5)
			var back := create_tween()
			back.tween_method(func(t: float): pearl.position = from.lerp(Vector3(0.05, 0.12, 0), t), 0.0, 1.0, 0.18)
			await back.finished
			Sfx.play("pop", 0.0, -4.0, 0.8)
			pearl.visible = false
	await gape(0.0, 0.14)
	parts.makeup.visible = false

func can() -> void:
	var crab: Node3D = parts.crab
	Sfx.play("clang", 0.05, -12.0, 1.7)
	if act() == 2: await lift_off()
	else:
		parts.cap.visible = act() == 1
		await peep(0.62, 0.28)
		line()
		var wave := create_tween()
		wave.tween_method(func(t: float):
			for s in [-1, 1]: parts["claw%d" % s].rotation.y = -s * absf(sin(t * 9.0 + s)) * 0.6, 0.0, 1.0, 1.1)
		if act() == 1: fx.bubbles(crab.global_position, 30, 1.0, 0.12)
		await wave.finished
		if act() == 1:
			line(1)
			await pause(1.3)
		if act() == 3:
			await run_away()
			line(1)
			await pause(1.0)
	await peep(0.05, 0.16)
	parts.cap.visible = false

func peep(far: float, seconds: float) -> void: await create_tween().tween_property(parts.crab, "position:x", far, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).finished

## The house goes up and somebody stands there as nature made them.
func lift_off() -> void:
	var tin: Node3D = parts.tin
	var crab: Node3D = parts.crab
	parts.bare.visible = true
	var up := create_tween().set_parallel()
	up.tween_property(tin, "position:y", 1.9, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	up.tween_property(tin, "rotation:x", 0.35, 0.35)
	await up.finished
	line()
	# Nobody moves.
	await pause(1.5)
	line(1)
	Sfx.play("squeak", 0.0, -5.0, 1.5)
	for s in [-1, 1]: parts["eye%d" % s].scale = Vector3.ONE * 1.6
	var panic := create_tween()
	panic.tween_method(func(t: float):
		crab.position.z = sin(t * 60.0) * 0.07
		crab.position.y = 0.27 + absf(sin(t * 34.0)) * 0.08
		for s in [-1, 1]: parts["claw%d" % s].rotation.y = s * (0.9 + sin(t * 50.0) * 0.3), 0.0, 1.0, 1.0)
	await panic.finished
	crab.position = Vector3(0.05, 0.27, 0)
	var down := create_tween().set_parallel()
	down.tween_property(tin, "position:y", 0.0, 0.14).set_ease(Tween.EASE_IN)
	down.tween_property(tin, "rotation:x", 0.0, 0.14)
	await down.finished
	Sfx.play("clang", 0.0, -5.0, 1.2)
	fx.dust(global_position, 10, 0.7)
	parts.bare.visible = false
	for s in [-1, 1]:
		parts["eye%d" % s].scale = Vector3.ONE
		parts["claw%d" % s].rotation.y = 0.0
	await pause(0.5)
	line(2)
	await pause(1.2)

## Takes the house along: somewhere else nearby, the next time home again.
func run_away() -> void:
	var from := position
	var to := home
	if from.distance_to(home) < 0.2:
		# The flattest way out of eight.
		var best := 9.0
		for i in 8:
			var at := home + Vector3(1.0, 0, 0).rotated(Vector3.UP, i * TAU / 8.0)
			at.y = ground.call(at.x, at.z)
			if absf(at.y - home.y) < best and at.y > 0.2:
				best = absf(at.y - home.y)
				to = at
	var way := to - from
	var before := rotation.y
	var turned := before + wrapf(atan2(-way.z, way.x) - body.rotation.y - before, -PI, PI)
	var run := create_tween()
	run.tween_property(self, "rotation:y", turned, 0.2)
	run.tween_method(func(t: float):
		position = from.lerp(to, t)
		position.y = lerpf(from.y, to.y, t) + absf(sin(t * 28.0)) * 0.05 + sin(t * PI) * 0.12
		for s in [-1, 1]: for i in 2: parts["leg%d%d" % [s, i]].rotation.z = sin(t * 56.0 + i * PI + s) * 0.7, 0.0, 1.0, 1.3)
	run.tween_property(self, "rotation:y", before, 0.25)
	Sfx.play("scrape", 0.05, -14.0, 1.6)
	await run.finished

func star() -> void:
	var flip: Node3D = parts.flip
	Sfx.play("stuck", 0.05, -10.0, 1.3)
	var over := create_tween()
	over.tween_property(flip, "scale", Vector3(0.92, 1.5, 0.92), 0.35)
	over.tween_property(flip, "scale", Vector3.ONE, 0.10)
	over.parallel().tween_property(flip, "position:y", 0.62, 0.28).set_ease(Tween.EASE_OUT)
	over.parallel().tween_property(flip, "rotation:x", PI, 0.50)
	over.tween_property(flip, "position:y", 0.10, 0.16).set_ease(Tween.EASE_IN)
	await over.finished
	Sfx.play("thud", 0.05, -12.0, 1.5)
	fx.dust(global_position, 6, 0.5)
	line()
	await pause(1.5)
	match act():
		1:
			var shades: Node3D = parts.shades
			shades.visible = true
			shades.position = Vector3(0, -0.9, 0.2)
			var wear := create_tween()
			wear.tween_property(shades, "position", Vector3.ZERO, 0.9)
			await wear.finished
			Sfx.play("click", 0.0, -6.0, 1.3)
			line(1)
			await pause(1.8)
		2:
			# All that effort.
			var rise := create_tween()
			rise.tween_property(flip, "rotation:x", PI * 1.33, 0.9).set_trans(Tween.TRANS_BACK)
			rise.parallel().tween_property(flip, "position:y", 0.42, 0.9)
			await rise.finished
			line(1)
			await pause(0.9)
			var step := create_tween()
			for i in 3: step.tween_property(flip, "rotation:y", 0.35 if i % 2 == 0 else -0.35, 0.28)
			step.tween_property(flip, "rotation:y", 0.0, 0.15)
			await step.finished
			await pause(0.5)
			var fall := create_tween().set_parallel()
			fall.tween_property(flip, "rotation:x", PI, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			fall.tween_property(flip, "position:y", 0.10, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			await fall.finished
			Sfx.play("thud", 0.0, -7.0, 1.1)
			fx.dust(global_position, 14, 0.8)
			await pause(0.5)
			line(2)
			await pause(1.6)
	await pause(0.7)
	var back := create_tween()
	back.tween_property(flip, "position:y", 0.55, 0.22).set_ease(Tween.EASE_OUT)
	back.parallel().tween_property(flip, "rotation:x", TAU, 0.42)
	back.tween_property(flip, "position:y", 0.05, 0.14).set_ease(Tween.EASE_IN)
	await back.finished
	flip.rotation.x = 0.0
	parts.shades.visible = false

func haul(what: Node3D, high_up: float, seconds: float) -> void:
	var move := create_tween()
	move.tween_property(what, "position:y", high_up, seconds).set_trans(Tween.TRANS_SINE)
	move.parallel().tween_method(func(t: float): what.rotation.x = sin(t * 9.0) * 0.16 * sin(t * PI), 0.0, 1.0, seconds)
	await move.finished

func plunge(what: Node3D, seconds := 0.26) -> void:
	var move := create_tween()
	move.tween_property(what, "position:y", 0.0, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await move.finished
	Sfx.play("thud", 0.03, -5.0, 0.8)
	fx.dust(global_position, 14, 1.0)

func anchor() -> void:
	var iron: Node3D = parts.iron
	Sfx.play("chain", 0.03, -7.0)
	var pull := create_tween()
	for i in 2:
		pull.tween_property(iron, "position:y", -0.28, 0.12)
		pull.tween_property(iron, "position:y", 0.0, 0.16)
	await pull.finished
	await pause(0.35)
	line()
	fx.bubbles(global_position + Vector3(0, 2.8, 0), 26, 1.6, 0.14)
	match act():
		0:
			# Whoever is up there pulls it to have a look.
			await haul(iron, 1.1, 0.9)
			await pause(0.7)
			line(1)
			await pause(0.9)
			await plunge(iron)
		1:
			await pause(0.8)
			Sfx.play("chain", 0.03, -6.0, 1.2)
			await haul(iron, 8.0, 1.0)
			await pause(0.9)
			var boot: Node3D = parts.boot
			boot.position.y = 8.0
			boot.visible = true
			await plunge(boot, 0.55)
			var hop := create_tween()
			hop.tween_property(boot, "position:y", 0.45, 0.14).set_ease(Tween.EASE_OUT)
			hop.tween_property(boot, "position:y", 0.0, 0.14).set_ease(Tween.EASE_IN)
			await hop.finished
			await pause(0.5)
			line(1)
			await pause(1.9)
			line(2)
			Sfx.play("whoosh", 0.0, -8.0)
			await haul(boot, 8.0, 0.7)
			boot.visible = false
			await plunge(iron, 0.5)
		2:
			for i in 3:
				Sfx.play("chain", 0.05, -10.0, 0.9)
				await haul(iron, 0.35 + i * 0.35, 0.45)
				await pause(0.15)
			line(1)
			await pause(1.6)
			await haul(iron, 1.8, 0.6)
			line(2)
			await pause(1.5)
			await plunge(iron, 0.34)
	iron.rotation.x = 0.0

func fish_out() -> void:
	Sfx.play("bubble", 0.05, -6.0, 1.3)
	fx.bubbles(global_position + Vector3(0, 0.4, 0), 16, 1.3, 0.09)

func tire() -> void:
	match act():
		0: await laps()
		1: await bump()
		2: await tow()
	at_rest()

## Two laps, and then it backs into the garage, beeping like a lorry.
func laps() -> void:
	var fish: Node3D = parts.fish
	fish_out()
	var out := create_tween()
	var last := [fish.position]
	out.tween_method(func(t: float):
		var a := t * TAU * 2.0
		var wide := 0.95 * sin(clampf(t * 6.0, 0.0, 1.0) * PI * 0.5)
		var at := Vector3(sin(a) * wide, 0.13 + 0.62 * sin(clampf(t * 5.0, 0.0, 1.0) * PI * 0.5) + sin(a * 2.0) * 0.06, cos(a) * wide)
		var way: Vector3 = at - last[0]
		if way.length() > 0.004:
			fish.rotation = Vector3(0, atan2(-way.z, way.x), clampf(way.y / way.length(), -0.6, 0.8))
			last[0] = at
		fish.position = at, 0.0, 1.0, 2.4)
	create_tween().tween_callback(line).set_delay(0.7)
	await out.finished
	line(1)
	var turn := create_tween()
	turn.tween_property(fish, "rotation", Vector3(0, -PI * 0.5, 0.7), 0.3)
	await turn.finished
	for i in 3:
		Sfx.play("select", 0.0, -9.0, 1.5)
		var back := create_tween()
		back.tween_property(fish, "position", Vector3(0, 0.75, 0.95).lerp(Vector3(0, 0.13, 0.02), (i + 1) / 3.0), 0.22)
		await back.finished
		await pause(0.26)
	Sfx.play("pop", 0.05, -10.0, 1.2)

## Straight into the wall of its own garage.
func bump() -> void:
	var fish: Node3D = parts.fish
	var wheel: Node3D = parts.wheel
	line()
	fish.rotation = Vector3(0, -0.2, 0)
	await pause(0.7)
	for i in 2:
		var go := create_tween()
		go.tween_property(fish, "position:x", -0.16, 0.22)
		go.tween_property(fish, "position:x", 0.26, 0.09).set_ease(Tween.EASE_IN)
		await go.finished
		Sfx.play("bump", 0.05, -4.0, 1.3)
		fx.dust(global_position, 8, 0.7)
		var shake := create_tween()
		shake.tween_property(wheel, "rotation:z", -0.22, 0.06)
		shake.tween_property(wheel, "rotation:z", 0.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
		await pause(0.45)
	line(1)
	var dizzy := create_tween()
	dizzy.tween_property(fish, "position", Vector3(0, 0.5, 0.1), 0.4)
	dizzy.tween_property(fish, "rotation", Vector3(PI, -0.4, 0), 0.6)
	await dizzy.finished
	await pause(1.4)
	line(2)
	await pause(1.4)
	await create_tween().tween_property(fish, "position", Vector3(0, 0.13, 0.02), 0.3).finished

## The garage comes along.
func tow() -> void:
	var fish: Node3D = parts.fish
	var wheel: Node3D = parts.wheel
	fish_out()
	fish.rotation = Vector3(0, -0.4, 0.2)
	line()
	var ride := create_tween()
	ride.tween_method(func(t: float):
		var rise := sin(t * PI * 0.5) * 1.15 + sin(t * 17.0) * 0.08
		wheel.position = Vector3(sin(t * 7.0) * 0.35, rise, 0)
		wheel.rotation = Vector3(sin(t * 13.0) * 0.18, 0, sin(t * 11.0) * 0.22)
		fish.position = wheel.position + Vector3(0, 0.2, 0.02), 0.0, 1.0, 2.2)
	await ride.finished
	line(1)
	await pause(1.0)
	var fall := create_tween().set_parallel()
	fall.tween_property(wheel, "position", Vector3.ZERO, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_property(wheel, "rotation", Vector3.ZERO, 0.28)
	await fall.finished
	Sfx.play("boom", 0.0, -14.0, 1.4)
	fx.dust(global_position, 18, 1.1)
	# It stays up there for a moment, as they do in cartoons.
	await pause(0.7)
	line(2)
	await pause(1.0)
	await create_tween().tween_property(fish, "position", Vector3(0, 0.13, 0.02), 0.22).set_ease(Tween.EASE_IN).finished
	Sfx.play("pop", 0.0, -8.0)

const QUILLS := 120
## How long the spikes are, and how far they have flown. Two of them always hold on.
func bristle(long: float, away := 0.0) -> void:
	for i in QUILLS:
		var high_up := 1.0 - 1.35 * (i + 0.5) / QUILLS
		var turn := i * 2.39996
		var way := Vector3(cos(turn) * sqrt(1.0 - high_up * high_up), high_up, sin(turn) * sqrt(1.0 - high_up * high_up))
		var size := long
		var far := away
		if i in [1, 3]:
			size = maxf(long, 0.8)
			far = 0.0
		# Its face stays free.
		elif way.z > 0.55 and absf(way.x) < 0.62 and way.y > 0.1: size *= 0.25
		var root := way * Vector3(0.24, 0.20, 0.24) + way * far
		root.y -= far * far * 0.12
		var axes := Basis(Quaternion(Vector3.UP, way)).scaled_local(Vector3(1.0 if size > 0.02 else 0.001, maxf(size, 0.001), 1.0 if size > 0.02 else 0.001))
		quills[0].set_instance_transform(i, Transform3D(axes, root + way * 0.17 * size))
		quills[1].set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * clampf(size * 1.4, 0.001, 1.0)), root + way * 0.34 * size))

func grow(from: float, to: float, seconds: float, how := Tween.TRANS_BACK) -> void:
	await create_tween().tween_method(bristle, from, to, seconds).set_trans(how).set_ease(Tween.EASE_OUT).finished

func urchin() -> void:
	var it: Node3D = parts.round
	match act():
		0:
			# It pulls its spikes in, comes closer, means well.
			await grow(1.0, 0.30, 0.5, Tween.TRANS_SINE)
			line()
			var lean := create_tween()
			for i in 4: lean.tween_property(it, "rotation:z", 0.16 if i % 2 == 0 else -0.16, 0.3).set_trans(Tween.TRANS_SINE)
			lean.tween_property(it, "rotation:z", 0.0, 0.2)
			await lean.finished
			await pause(0.5)
			Sfx.play("stuck", 0.0, -5.0, 1.4)
			create_tween().tween_property(it, "position:y", 0.27, 0.4).from(0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			await grow(0.30, 1.45, 0.45, Tween.TRANS_ELASTIC)
			line(1)
			await pause(1.5)
			await grow(1.45, 1.0, 0.5, Tween.TRANS_SINE)
		1:
			var bubble: Node3D = parts.bubble
			bubble.visible = true
			Sfx.play("bubble", 0.0, -6.0, 0.7)
			line()
			var blow := create_tween().set_parallel()
			blow.tween_property(bubble, "scale", Vector3.ONE * 0.62, 1.1).from(Vector3.ONE * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			blow.tween_property(bubble, "position", Vector3(0, 1.25, 0.1), 1.3).from(Vector3(0, 0.40, 0.42)).set_trans(Tween.TRANS_SINE)
			await blow.finished
			var sink := create_tween()
			sink.tween_method(func(t: float): bubble.position = Vector3(sin(t * TAU) * 0.12, lerpf(1.25, 0.92, t), 0.1), 0.0, 1.0, 1.0)
			await sink.finished
			bubble.visible = false
			Sfx.play("pop", 0.0, -1.0, 1.2)
			fx.bubbles(global_position + Vector3(0, 0.95, 0.1), 16, 1.0, 0.07)
			for s in [-1, 1]: parts["eye%d" % s].scale = Vector3(1.0, 0.12, 1.0)
			await pause(0.7)
			for s in [-1, 1]: parts["eye%d" % s].scale = Vector3.ONE
			line(1)
			await pause(1.6)
		2:
			line()
			await pause(1.3)
			var hold := create_tween()
			hold.tween_method(func(t: float): it.position.x = sin(t * 60.0) * 0.03, 0.0, 1.0, 0.6)
			await hold.finished
			it.position.x = 0.0
			Sfx.play("whoosh", 0.0, -4.0, 1.4)
			await create_tween().tween_method(func(t: float): bristle(1.0 - t, t * 3.0), 0.0, 1.0, 0.45).finished
			await pause(0.9)
			for s in [-1, 1]: parts["eye%d" % s].scale = Vector3.ONE * 1.35
			line(1)
			await pause(1.3)
			line(2)
			await pause(1.7)
			for s in [-1, 1]: parts["eye%d" % s].scale = Vector3.ONE
			Sfx.play("squeak", 0.0, -9.0, 1.5)
			await grow(0.0, 1.0, 0.5)

func squeeze() -> void:
	Sfx.play("squeak", 0.06, -3.0)
	fx.bubbles(global_position + Vector3(0, 0.4, 0), 18, 1.5, 0.10)
	var squash := create_tween()
	squash.tween_property(body, "scale", Vector3(1.25, 0.55, 1.25), 0.07)
	squash.tween_property(body, "scale", Vector3.ONE, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	await squash.finished

func duck() -> void:
	halt = act() > 0
	match act():
		0:
			hurry = 2.2
			line()
			await squeeze()
		1:
			# It stops. It turns. It looks.
			await squeeze()
			await pause(0.9)
			line()
			await pause(1.8)
			await create_tween().tween_property(parts.head, "scale", Vector3.ONE * 1.35, 0.5).finished
			line(1)
			await pause(2.0)
			await create_tween().tween_property(parts.head, "scale", Vector3.ONE, 0.3).finished
		2:
			await squeeze()
			line()
			Sfx.play("steam", 0.0, -8.0, 1.6)
			var leak := create_tween()
			leak.tween_method(func(t: float):
				var flat := 1.0 - t * 0.78
				body.scale = Vector3(1.0 + t * 0.15, flat, 1.0 + t * 0.15)
				body.position = Vector3(sin(t * 23.0) * 0.7, absf(sin(t * 17.0)) * 0.6, cos(t * 19.0) * 0.4) * sin(t * PI)
				whirl = t * TAU * 5.0, 0.0, 1.0, 1.8)
			await leak.finished
			whirl = 0.0
			await pause(0.5)
			line(1)
			await pause(1.2)
			for i in 3:
				Sfx.play("squeak", 0.0, -9.0, 0.8 + i * 0.2)
				await create_tween().tween_property(body, "scale", Vector3.ONE.lerp(Vector3(1.15, 0.22, 1.15), 1.0 - (i + 1) / 3.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).finished
				await pause(0.12)
			body.position = Vector3.ZERO
	halt = false

## Over whatever stands in the way, also when it spins, and without jerks: the climb begins well before the obstacle.
func over(way: Curve3D) -> Curve3D:
	const STEP := 0.4
	var need: Array[float] = []
	var length := way.get_baked_length()
	var count := int(length / STEP) + 1
	for i in count:
		var at := way.sample_baked(i * STEP, true)
		need.append(maxf(at.y, roof.call(Vector2(at.x, at.z), 0.95) + 0.35))
	var reached: Array[float] = []
	for i in count: reached.append(need.slice(maxi(i - 4, 0), i + 5).max())
	var out := Curve3D.new()
	for i in count:
		var near := reached.slice(maxi(i - 4, 0), i + 5)
		var at := way.sample_baked(i * STEP, true)
		out.add_point(Vector3(at.x, near.reduce(func(sum, y): return sum + y, 0.0) / near.size(), at.z))
	return out

## Around one of the upper corners of the board, where neither cells nor panels are, and between the corals rather than over them.
const CHART := Rect2i(3, -14, 17, 18)
const LEAGUE := 0.75
func find_way(side: float, dry: Callable) -> void:
	var chart := AStarGrid2D.new()
	chart.region = CHART
	chart.update()
	for x in range(CHART.position.x, CHART.end.x): for y in range(CHART.position.y, CHART.end.y):
		var at := Vector2(x * side, y) * LEAGUE
		var climb := maxf(0.0, roof.call(at, 0.7) - 1.5)
		chart.set_point_weight_scale(Vector2i(x, y), 1.0 + climb * climb * 6.0 + (40.0 if dry.call(at) else 0.0))
	# Both ends are out of the picture.
	# In between it shows itself: through the lowest place in the corner that the camera sees.
	var gate := Vector2i(10, -5)
	for x in range(8, 13): for y in range(-7, -3):
		if chart.get_point_weight_scale(Vector2i(x, y)) + Vector2(x - 10, y + 5).length() * 6.0 < chart.get_point_weight_scale(gate): gate = Vector2i(x, y)
	var path := chart.get_point_path(Vector2i(6, -14), gate)
	path.append_array(chart.get_point_path(gate, Vector2i(19, -2)).slice(1))
	for smooth in 3:
		var before := path.duplicate()
		for i in range(1, path.size() - 1): path[i] = (before[i - 1] + before[i] * 2.0 + before[i + 1]) * 0.25
	var way := Curve3D.new()
	for spot in path: way.add_point(Vector3(spot.x * side * LEAGUE, 1.8, spot.y * LEAGUE))
	course = over(way)

func set_off() -> void:
	route = course
	if randf() < 0.5:
		route = Curve3D.new()
		for i in range(course.point_count - 1, -1, -1): route.add_point(course.get_point_position(i))
	gone = 0.0
	hurry = 1.0
	halt = false
	visible = true

func swim(delta: float) -> void:
	if route == null: return
	hurry = move_toward(hurry, 1.0, delta * 1.1)
	if not halt: gone += delta * 1.15 * hurry
	if gone >= route.get_baked_length():
		route = null
		visible = false
		return
	var at := route.sample_baked(gone, true)
	var way := route.sample_baked(gone + 0.3, true) - at
	position = at + Vector3(0, sin(time * 1.7) * 0.10, 0)
	var facing := -PI * 0.5 if halt else atan2(-way.z, way.x)
	rotation.y = lerp_angle(rotation.y, facing, minf(1.0, delta * 4.0))
	body.rotation = Vector3(sin(time * 1.9) * 0.14, whirl, sin(time * 1.3) * 0.10)
