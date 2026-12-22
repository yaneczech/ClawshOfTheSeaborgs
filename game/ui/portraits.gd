class_name Portraits
extends Node
## Renders every crustacean and every module once into a small transparent texture.

static var cache := {}
const FLOORS := {"reef": "reef", "vents": "vent", "garden": "anemone", "wreck": "engine"}      # what stands for each floor

static func total() -> int: return Defs.BORGS.size() * 2 + Defs.MODULES.size() + FLOORS.size()

static func of(kind: String, side := 0) -> Texture2D: return cache.get("%s%d" % [kind, side if Defs.BORGS.has(kind) else 0])

func build() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 640)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	light_up(viewport)
	var camera := Camera3D.new()
	camera.fov = 27
	viewport.add_child(camera)
	var list := Defs.BORGS.keys().map(func(k): return [k, 0]) + Defs.BORGS.keys().map(func(k): return [k, 1]) + Defs.MODULES.keys().map(func(k): return [k, 0]) + FLOORS.keys().map(func(k): return [k, 0])
	for entry in list:
		var kind: String = entry[0]
		var label := "%s%d" % entry
		if cache.has(label): continue
		var node: Node3D
		if Defs.BORGS.has(kind):
			var way := 1.0 if entry[1] == 0 else -1.0
			node = BorgActor.new()
			viewport.add_child(node)
			node.setup(kind, entry[1])
			node.yaw = -0.85 if way > 0 else PI + 0.85    # the second player faces left
			node.yaw_target = node.yaw
			node.plant_all()
			camera.look_at_from_position(Vector3(0.20 * way, 2.9, 6.0 if kind == "crab" else 6.6), Vector3(0.10 * way, 0.32, 0.12))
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
		for i in 3: await get_tree().process_frame
		# Not frame_post_draw: a covered window draws nothing and the start would wait for ever.
		RenderingServer.force_draw(false)
		var shot := viewport.get_texture().get_image()
		# Everything fills its frame the same, however large it is.
		var used := shot.get_used_rect()
		var side := int(maxi(used.size.x, used.size.y) * 1.06)
		var square := Image.create(side, side, false, shot.get_format())
		square.blit_rect(shot, used, (Vector2i(side, side) - used.size) / 2)
		shot = square
		shot.resize(512, 512, Image.INTERPOLATE_LANCZOS)
		shot.generate_mipmaps()      # badges are drawn at a tenth of this size
		cache[label] = ImageTexture.create_from_image(shot)
		node.queue_free()
	viewport.queue_free()

static func light_up(parent: Node) -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7fa4ac")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.environment = env
	parent.add_child(world)
	for setup in [[Vector3(-46, -38, 0), Color("fff0d8"), 2.3], [Vector3(-20, 130, 0), Color("6fd0e4"), 2.4]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = setup[0]
		sun.light_color = setup[1]
		sun.light_energy = setup[2]
		parent.add_child(sun)
