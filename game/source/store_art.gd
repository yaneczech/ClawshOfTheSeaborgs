extends SceneTree
## Pictures for Microsoft Store: the workshop with the logo in the sizes the store asks for, and the same without any words.
## OUT=/dir Godot --path . -s res://game/source/store_art.gd
## TAKES=8 makes eight of each, a moment apart: hero_0.png and so on. The arms keep working, so pick one without a flash.
const SIZES := {"poster": Vector2i(1440, 2160), "box": Vector2i(2160, 2160), "hero": Vector2i(3840, 2160)}

func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	seed(7)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	run.call_deferred()

func run() -> void:
	root.add_child(Sfx.new())
	var room := SubViewport.new()
	room.own_world_3d = true
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	room.msaa_3d = Viewport.MSAA_4X
	root.add_child(room)
	MenuScreen.wish = {"kind": "lobster", "side": 0}
	var menu := MenuScreen.new()
	room.add_child(menu)
	for layer in menu.get_children().filter(func(n): return n is CanvasLayer): layer.visible = false
	menu.stage.drift = 0.0
	# No words but the logo: the screen over the docks speaks one language and the hero picture must have none.
	for one in menu.board.find_children("*", "Label3D", true, false): one.modulate.a = 0.0; one.outline_modulate.a = 0.0
	var layer := CanvasLayer.new()
	room.add_child(layer)
	var picture := Image.new()
	picture.load_svg_from_string(FileAccess.get_file_as_string("res://game/assets/logo.svg"), 2.0)
	var logo := TextureRect.new()
	logo.texture = ImageTexture.create_from_image(picture)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	layer.add_child(logo)
	for key in SIZES:
		var whole: Vector2i = SIZES[key]
		room.size = whole
		logo.visible = key != "hero"
		var wide := whole.x * 0.90
		logo.size = Vector2(wide, wide * picture.get_height() / picture.get_width())
		logo.position = Vector2((whole.x - wide) / 2, whole.y * (0.06 if key == "poster" else 0.03))
		match key:
			"poster": menu.stage.look_from(MenuScreen.LIFT + Vector3(0, 1.75, 0), 10.5, 11.0, 14.0, true)
			"box": menu.stage.look_from(MenuScreen.LIFT + Vector3(0, 1.75, 0), 8.0, 11.0, 14.0, true)
			"hero": menu.stage.look_from(MenuScreen.LIFT + Vector3(-0.6, 1.05, 0), 7.4, 9.0, 10.0, true)
		await create_timer(2.2).timeout
		var takes := maxi(1, OS.get_environment("TAKES").to_int())
		for take in takes:
			if take: await create_timer(0.7).timeout
			room.get_texture().get_image().save_png("%s/%s%s.png" % [OS.get_environment("OUT"), key, "_%d" % take if takes > 1 else ""])
	quit()
