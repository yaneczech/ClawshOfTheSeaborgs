extends SceneTree
## Every crustacean with every module for the workshop on the web page, on nothing at all.
## OUT=/dir Godot --path . -s res://game/source/web_art.gd
const SIZE := Vector2i(1440, 1080)

func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	seed(7)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	run.call_deferred()

func run() -> void:
	var booth := SubViewport.new()
	booth.size = SIZE
	booth.own_world_3d = true
	booth.transparent_bg = true
	booth.msaa_3d = Viewport.MSAA_4X
	booth.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(booth)
	Portraits.light_up(booth)
	var camera := Camera3D.new()
	camera.fov = 26
	booth.add_child(camera)
	camera.look_at_from_position(Vector3(0.25, 2.1, 6.4), Vector3(0.25, 0.62, 0))
	for kind in Defs.BORGS:
		for module in Defs.MODULES:
			var node := BorgActor.new()
			booth.add_child(node)
			node.setup(kind, 0)
			node.yaw = deg_to_rad(-24.0)
			node.yaw_target = node.yaw
			node.swing = 0.35
			node.jaw = 0.6
			var gadget := Gadget.new()
			booth.add_child(gadget)
			gadget.setup(module)
			node.wear(Defs.slot(module), gadget)
			node.plant_all()
			for i in 4: await process_frame
			RenderingServer.force_draw(false)
			booth.get_texture().get_image().save_png("%s/%s-%s.png" % [OS.get_environment("OUT"), kind, module])
			node.queue_free()
			if is_instance_valid(gadget): gadget.queue_free()
			await process_frame
	quit()
