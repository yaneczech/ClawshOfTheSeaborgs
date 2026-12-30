extends SceneTree
## Portraits of the crew and of the modules, large and as small as they are on the board.
## NAKED=1 shows the crew after the shell came off.
## DIR=/out [ONLY=crab,saw] Godot --path . -s res://game/tests/lookbook.gd
var out := OS.get_environment("DIR")
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	var only := OS.get_environment("ONLY").split(",", false)
	var view := SubViewport.new()
	view.size = Vector2i(1100, 850)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	Portraits.light_up(view)
	var env: Environment = (view.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("15191c")
	var camera := Camera3D.new()
	camera.fov = 27
	view.add_child(camera)
	for kind in Defs.BORGS.keys() + ["scampi"] + Defs.MODULES.keys() + Defs.SUPPLIES:
		if not only.is_empty() and kind not in only: continue
		var unit: bool = not Defs.borg(kind).is_empty()
		var node: Node3D
		if unit:
			node = BorgActor.new()
			view.add_child(node)
			node.setup(kind, int(OS.get_environment("TEAM")) if OS.has_environment("TEAM") else 0 if kind in ["crab", "lobster", "boxer"] else 1)
			node.plant_all()
			if OS.get_environment("NAKED") == "1": node.strip().queue_free()
		else:
			node = Gadget.new()
			view.add_child(node)
			node.setup(kind)
			node.rest()
		var angles := [["front", Vector3(2.7, 1.7, 2.6)], ["side", Vector3(0.2, 1.2, 3.9)], ["above", Vector3(0.0, 3.4, 2.5)], ["back", Vector3(-2.4, 2.5, 2.0)], ["head", Vector3(1.7, 1.0, 1.5)]] if unit else [["front", Vector3(1.2, 1.4, 1.8)]]
		for angle in angles:
			camera.look_at_from_position(angle[1], Vector3(0.55, 0.45, 0.1) if angle[0] == "head" else Vector3(-0.05, 0.42 if unit else 0.25, 0))
			for i in 4: await process_frame
			RenderingServer.force_draw(false)
			view.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, kind, angle[0]], 0.92)
		node.queue_free()
		await process_frame
	quit()
