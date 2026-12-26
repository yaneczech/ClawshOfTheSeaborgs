extends SceneTree
## The training ground as a picture for the store. The window decides the size.
## OUT=/file.png SEABORGS_LANG=en Godot --path . -s res://game/source/store_drill.gd

func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	seed(7)
	run.call_deferred()

func run() -> void:
	var app: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(app)
	await app.swapped
	app.show_drill(5)
	await app.swapped
	await create_timer(3.0).timeout
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(OS.get_environment("OUT"))
	quit()
