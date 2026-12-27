extends SceneTree
## The very first picture, shown by the engine before any script runs: the logo where Splash draws it a moment later.
## godot --path . -s res://game/source/boot.gd

class Page extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Ui.INK)
		Splash.emblem(self)

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var room := SubViewport.new()
	room.size = Vector2i(1920, 1080)
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	room.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	root.add_child(room)
	var page := Page.new()
	page.size = room.size
	room.add_child(page)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	room.get_texture().get_image().save_png("res://game/assets/boot.png")
	quit()
