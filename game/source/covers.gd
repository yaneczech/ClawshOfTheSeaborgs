extends "res://game/source/teaser/shots.gd"
## The scenes behind the itch.io cover and the YouTube thumbnail; covers.py adds the words.
## OUT=/dir RATE=60 Godot --path . --resolution 1920x1080 -s res://game/source/covers.gd

func go() -> void:
	root.add_child(Sfx.new())
	board("reef", [[["crab", "saw", Vector2i(0, 0)]], [["lobster", "hammer", Vector2i(1, 0)]]])
	for one in view.rings.values(): one.layers = 0
	await rest(0.2)
	view.selected = null
	view.actor_id = -1
	view.refresh()
	view.terrain.fade_overlay(0.0)
	view.set_process(false)
	view.terrain.material.set_shader_parameter("active_light", Vector3.ZERO)
	for one in view.toys.get_children(): one.visible = false
	var crab: BorgActor = view.node_of(man(0).id)
	var foe: BorgActor = view.node_of(man(1).id)
	crab.gadgets.claw.running = 1.0
	lamp(Vector3(-1.6, 1.7, 3.0), Color("ffe2b8"), 0.55)
	lamp(Vector3(2.4, 2.2, -1.6), Color("ff4fa8"), 2.2)
	lamp(Vector3(-2.2, 1.8, -1.6), Color("40d8ff"), 2.2)
	foe.visible = false
	pose(crab, -1.15, 0.7, 0.35, 0.8)
	look(Vector3(0.10, 1.0, 0), 4.15, 7.0, 0.0)
	await take("cover", Vector3(0.15, 0.35, 1.35))
	foe.visible = true
	pose(crab, -0.62, 0.9, 0.35, 0.8)
	pose(foe, 4.15, 1.0, 0.2, 1.0)
	look(Vector3(0.78, 0.93, 0), 4.45, 7.0, 0.0)
	await take("thumb", Vector3(0.92, 0.55, 1.05))
	quit()

func lamp(at: Vector3, color: Color, power: float) -> void:
	var one := OmniLight3D.new()
	one.position = at
	one.light_color = color
	one.light_energy = power
	one.omni_range = 5.0
	view.add_child(one)

func pose(who: BorgActor, yaw: float, swing: float, thrust: float, jaw: float) -> void:
	who.yaw = yaw
	who.yaw_target = yaw
	who.swing = swing
	who.thrust = thrust
	who.jaw = jaw
	who.plant_all()

func take(label: String, spark: Vector3) -> void:
	await create_timer(1.0).timeout
	view.fx.burst(spark, {"amount": 170, "life": 0.7, "explosive": 0.3, "dir": Vector3(0.5, 1.0, -0.2).normalized(), "spread": 48.0, "speed": 5.0, "gravity": Vector3(0, -5, 0), "size": 0.045, "add": true, "color": Color(1.0, 0.72, 0.25), "end": Color(1.0, 0.25, 0.02, 0)})
	await create_timer(0.2).timeout
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), label])
