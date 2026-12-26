class_name Portraits
extends Node
## Renders every crustacean and every module once into a small transparent texture.

static var cache := {}
const FLOORS := {"reef": "reef", "vents": "vent", "garden": "anemone", "wreck": "engine"}      # what stands for each floor

## Everybody is seen the way nobody else looks, close enough to be told apart in a small square:
## turned by, seen from how high, looking at, how far, how high the big claw is and how wide open.
const FACES := {
	"crab": [-38.0, 58.0, Vector3(0.17, 0.35, 0.03), 3.75, 0.5, 0.9],              # a broad shell from above
	"lobster": [-34.0, 64.0, Vector3(0.14, 0.35, 0.08), 3.5, 0.2, 0.9],           # a long body and long scissors
	"shrimp": [-62.0, 30.0, Vector3(0.10, 0.50, 0.0), 3.2, 0.7, 0.5],             # the hump
	"hermit": [-56.0, 14.0, Vector3(0.10, 0.55, 0.0), 3.3, 0.7, 0.8],             # a house on its back
	"boxer": [-66.0, 18.0, Vector3(0.16, 0.58, 0.0), 2.9, 0.7, 0.3],              # big eyes and a fist
	"giant": [-28.0, 50.0, Vector3(0.10, 0.80, 0.0), 2.75, 0.5, 0.8],              # horns, lanterns and the name on his back
}

static func total() -> int: return FACES.size() * Ui.SIDES.size() + Defs.MODULES.size() + Defs.SUPPLIES.size() + FLOORS.size() + Toy.KINDS.size()

static func of(kind: String, side := 0) -> Texture2D: return cache.get("%s%d" % [kind, side if FACES.has(kind) else 0])

const AT_ONCE := 3            # each picture waits for a few frames; so they wait together

func build() -> void:
	var booths: Array[SubViewport] = []
	for index in AT_ONCE: booths.append(booth())
	var list := []
	for who in Ui.SIDES.size(): list += FACES.keys().map(func(k): return [k, who])
	list += (Defs.MODULES.keys() + Defs.SUPPLIES).map(func(k): return [k, 0]) + FLOORS.keys().map(func(k): return [k, 0]) + Toy.KINDS.map(func(k): return ["toy_" + k, 0])
	list = list.filter(func(entry): return not cache.has("%s%d" % entry))
	for from in range(0, list.size(), AT_ONCE):
		var group := list.slice(from, from + AT_ONCE)
		var sitters := []
		for index in AT_ONCE:
			booths[index].render_target_update_mode = SubViewport.UPDATE_ALWAYS if index < group.size() else SubViewport.UPDATE_DISABLED
			if index < group.size(): sitters.append(seat(booths[index], group[index][0], group[index][1]))
		for i in 3: await get_tree().process_frame
		# Not frame_post_draw: a covered window draws nothing and the start would wait for ever.
		RenderingServer.force_draw(false)
		for index in group.size():
			cache["%s%d" % group[index]] = develop(booths[index].get_texture().get_image(), group[index][0], group[index][1])
			sitters[index].queue_free()
	for one in booths: one.queue_free()

func booth() -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(768, 768)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	light_up(viewport)
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.fov = 32      # wide enough for the raised claw and the feelers; the crop below tightens it
	viewport.add_child(camera)
	return viewport

## Puts somebody or something in front of the camera.
func seat(viewport: SubViewport, kind: String, side: int) -> Node3D:
	var camera: Camera3D = viewport.get_node("Camera")
	var node: Node3D
	if FACES.has(kind):
		var face: Array = FACES[kind]
		node = BorgActor.new()
		viewport.add_child(node)
		node.setup(kind, side)
		# Writing must not be seen in a mirror: he turns round himself, everybody else is flipped in develop().
		var turned: bool = kind == "giant" and side % 2 == 1
		node.yaw = deg_to_rad(-180.0 - face[0] if turned else face[0])
		node.yaw_target = node.yaw
		node.swing = face[4]
		node.jaw = face[5]
		node.plant_all()
		var tilt := deg_to_rad(face[1])
		var middle: Vector3 = face[2] * (Vector3(-1, 1, 1) if turned else Vector3.ONE)
		camera.look_at_from_position(middle + Vector3(0, sin(tilt), cos(tilt)) * face[3], middle)
	elif kind.begins_with("toy_"):
		node = Toy.new().setup(kind.trim_prefix("toy_"))
		viewport.add_child(node)
		node.pose()
		node.set_process(false)
		camera.look_at_from_position(Vector3(0, 3.4, 4.2), Vector3(0, 0.95 if kind == "toy_anchor" else 0.25, 0))
	elif FLOORS.has(kind):
		node = Coat.model(FLOORS[kind])
		viewport.add_child(node)
		for mesh in Coat.dress(node): mesh.set_instance_shader_parameter("glow", 1.3)
		node.rotation.y = 0.5
		camera.look_at_from_position(Vector3(0, 3.0, 4.6), Vector3(0, 0.3, 0))
	else:
		node = Gadget.new()
		viewport.add_child(node)
		node.setup(kind)
		node.rest()
		node.rotation.y = -0.65
		var far := 4.6 if node.is_claw() else 3.0
		node.position = Vector3(-0.04, -0.12 if node.is_claw() else 0.0, 0)
		camera.look_at_from_position(Vector3(0, far * 0.42 + 0.2, far), Vector3(0, 0.12 if node.is_claw() else 0.30, 0))
	return node

func develop(shot: Image, kind: String, side: int) -> Texture2D:
	if FACES.has(kind):
		# Whoever sits on the right looks to the left.
		if side % 2 == 1 and kind != "giant": shot.flip_x()
	else:
		# Everything else fills its frame the same, however large it is.
		var used := shot.get_used_rect()
		var edge := int(maxi(used.size.x, used.size.y) * 1.06)
		var square := Image.create(edge, edge, false, shot.get_format())
		square.blit_rect(shot, used, (Vector2i(edge, edge) - used.size) / 2)
		shot = square
	shot.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	shot.generate_mipmaps()      # badges are drawn at a tenth of this size
	return ImageTexture.create_from_image(shot)

static func light_up(parent: Node) -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9a9ae0")
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.environment = env
	parent.add_child(world)
	# A warm lamp in front, two neon tubes behind.
	for setup in [[Vector3(-46, -38, 0), Color("fff0e0"), 2.3], [Vector3(-18, 128, 0), Color("40e8ff"), 2.2], [Vector3(-12, -140, 0), Color("ff40c0"), 2.0]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = setup[0]
		sun.light_color = setup[1]
		sun.light_energy = setup[2]
		parent.add_child(sun)
