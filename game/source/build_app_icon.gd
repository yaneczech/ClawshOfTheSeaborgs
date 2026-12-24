extends SceneTree
## The picture of the application: assets/app_icon.png. Needs a window.
## Godot --path . -s res://game/source/build_app_icon.gd
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	draw.call_deferred()

func draw() -> void:
	root.add_child(Sfx.new())
	var portraits := Portraits.new()
	root.add_child(portraits)
	await portraits.build()
	var stage := SubViewport.new()
	stage.size = Vector2i(1024, 1024)
	stage.transparent_bg = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var page := Control.new()
	stage.add_child(page)
	page.draw.connect(func():
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color("2a1f6e")
		plate.border_color = Ui.AQUA
		plate.set_border_width_all(16)
		plate.set_corner_radius_all(190)
		plate.corner_detail = 24
		page.draw_style_box(plate, Rect2(100, 100, 824, 824))
		Ui.shade(page, Vector2(512, 540), Vector2(380, 380), 0.75)
		page.draw_texture_rect(Portraits.of("crab"), Rect2(92, 92, 840, 840), false))
	for i in 4: await process_frame
	RenderingServer.force_draw(false)
	stage.get_texture().get_image().save_png("res://game/assets/app_icon.png")
	quit()
