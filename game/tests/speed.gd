extends SceneTree
## What a frame costs and on what: the graphics card and the processor in ms, without waiting for the monitor.
## BIOME=reef SIZE=1920x1080 [PRESET=2] [PARTS=1] [CREW=scampi] Godot --path . -s res://game/tests/speed.gd
var view: BattleView
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")

func measure(label: String, frames := 60) -> float:
	for i in 12: await process_frame
	var rid := root.get_viewport_rid()
	var gpu := []
	var cpu := []
	var logic := []
	for i in frames:
		await process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
		logic.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	for list in [gpu, cpu, logic]: list.sort()
	var half := frames / 2
	print("%-22s gpu %6.2f  cpu %5.2f  logic %5.2f  draws %5d  triangles %8d" % [label, gpu[half], cpu[half], logic[half],
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	return gpu[half]

func run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	var size := (OS.get_environment("SIZE") if OS.has_environment("SIZE") else "1920x1080").split("x")
	var biome := OS.get_environment("BIOME") if OS.has_environment("BIOME") else "reef"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	root.add_child(Sfx.new())
	var portraits := Portraits.new()
	root.add_child(portraits)
	var from := Time.get_ticks_msec()
	await portraits.build()
	print("portraits %d ms" % (Time.get_ticks_msec() - from))
	if OS.has_environment("PRESET"): Picture.now.merge(Picture.PRESETS[int(OS.get_environment("PRESET"))], true)
	if OS.has_environment("FANS"): Picture.now.fans = int(OS.get_environment("FANS"))
	Picture.now.vsync = 0
	Picture.apply(root)
	root.size = Vector2i(int(size[0]), int(size[1]))
	from = Time.get_ticks_msec()
	view = BattleView.new()
	root.add_child(view)
	view.auto = true
	var crews := [
		[{"kind": "crab", "module": "saw"}, {"kind": "shrimp", "module": "battery"}, {"kind": "lobster", "module": "hammer"}],
		[{"kind": "hermit", "module": "weight"}, {"kind": "boxer", "module": "torch"}, {"kind": "crab", "module": "eel"}]]
	# CREW=scampi: everybody is this one, to see what a single model costs.
	if OS.has_environment("CREW"): for crew in crews: for one in crew: one.kind = OS.get_environment("CREW")
	view.setup(LevelGen.make({"seed": 4242, "game": 2, "mode": "match", "biome": biome, "first": 0, "crews": crews}), 77)
	print("board %d ms" % (Time.get_ticks_msec() - from))
	await create_timer(4.0).timeout
	print("%s %s at %s" % [biome, RenderingServer.get_video_adapter_name(), root.size])
	await measure("everything")
	if OS.get_environment("PARTS") == "1": await parts()
	quit()

## Every effect is switched on and off in turns, so that other programs do not blur the difference.
func parts() -> void:
	var env := view.stage.environment
	var lens := view.stage.attributes
	var reef := view.terrain.get_children().filter(func(n): return n is MultiMeshInstance3D)
	var ground := view.terrain.get_children().filter(func(n): return n is MeshInstance3D and n.material_override == view.terrain.material)
	var tests := {
		"ssao": func(on): env.ssao_enabled = on,
		"glow": func(on): env.glow_enabled = on,
		"blur": func(on): lens.dof_blur_far_enabled = on; lens.dof_blur_near_enabled = on,
		"sun shadow": func(on): view.stage.sun.shadow_enabled = on,
		"msaa": func(on): root.msaa_3d = Viewport.MSAA_2X if on else Viewport.MSAA_DISABLED,
		"reef": func(on): for n in reef: n.visible = on,
		"reef shadow": func(on): for n in reef: n.cast_shadow = 1 if on else 0,
		"floor": func(on): for n in ground: n.visible = on,
		"animals": func(on): for id in view.views: view.node_of(id).visible = on,
		"snow": func(on): view.stage.motes.visible = on,
		"hud": func(on): view.hud.visible = on,
	}
	var rid := root.get_viewport_rid()
	for label in tests:
		var gpu := [[], []]
		var cpu := [[], []]
		for turn in 4:
			for on in 2:
				tests[label].call(on == 1)
				for i in 5: await process_frame
				for i in 16:
					await process_frame
					gpu[on].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
					cpu[on].append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu() + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		tests[label].call(true)
		for list in gpu + cpu: list.sort()
		print("%-14s costs gpu %6.2f  cpu %5.2f" % [label, gpu[1][20] - gpu[0][20], cpu[1][20] - cpu[0][20]])
