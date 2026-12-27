extends SceneTree
## The small things around the board: every one answers a real click, goes to the collection and leaves the match alone.
## DIR=/out also saves pictures. PART=floors, acts or rest runs one part, ONLY=can,duck the acts of some; several at once need their own HOME each.
const App := preload("res://game/app.gd")
var out := OS.get_environment("DIR")
var bad := 0
var app: Node
var view: BattleView
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1
func wait(seconds: float) -> void: await create_timer(seconds, true, false, true).timeout
func shot(label: String) -> void:
	if out == "": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/t_%s.jpg" % [out, label], 0.92)
func mouse(at: Vector2, press := false) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at; move.global_position = at
	root.push_input(move, true)
	if not press: return
	await process_frame
	root.push_input(move, true)
	for down in [true, false]:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT; tap.pressed = down; tap.position = at; tap.global_position = at
		root.push_input(tap, true)
	await process_frame
func on(toy: Toy) -> Vector2: return view.stage.camera.unproject_position(toy.global_position + toy.middle)
## The duck comes again and is where it can be clicked.
func meet(toy: Toy) -> void:
	view.toys.send_duck()
	for i in 3: await process_frame
	var late := Time.get_ticks_msec() + 15000
	while not (view.playful(on(toy)) and Rect2(Vector2.ZERO, view.hud.size).grow(-60).has_point(on(toy))) and Time.get_ticks_msec() < late: await process_frame
## Its surroundings only: one act is a strip of these.
func snap(toy: Toy, turn: int, step: int) -> void:
	if out == "": return
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	var part := Vector2(image.get_size()) / view.hud.size
	var middle := on(toy) * part - Vector2(0, 40)
	image.get_region(Rect2i(Vector2i((middle - Vector2(180, 150)).clamp(Vector2.ZERO, Vector2(image.get_size()) - Vector2(360, 300))), Vector2i(360, 300))).save_png("%s/s_%s%d_%02d.png" % [out, toy.kind, turn, step])
## Its words are close, in the picture and not under a panel. The duck comes from outside, so it is let off.
func tidy(toy: Toy) -> void:
	for one in view.hud.speeches:
		if one.who != toy or not one.has("place") or toy.kind == "duck": continue
		var oval := Rect2(one.place - one.half, one.half * 2.0)
		if not Rect2(Vector2.ZERO, view.hud.size).encloses(oval.grow(-1.0)): expect(false, "%s: \"%s\" is out of the picture" % [toy.kind, one.line])
		if view.hud.panels().any(func(panel): return panel.intersects(oval)): expect(false, "%s: \"%s\" is under a panel" % [toy.kind, one.line])
		if ((one.face - one.place) / (one.half + Vector2.ONE * 170.0)).length() > 1.0: expect(false, "%s: \"%s\" is far from it" % [toy.kind, one.line])

func rest(toy: Toy) -> void:
	var late := Time.get_ticks_msec() + 20000
	while toy.acting and Time.get_ticks_msec() < late: await process_frame
func board(biome: String, scenery: int) -> void:
	app.swap_scene(func():
		var setup := {"seed": scenery, "game": 2, "mode": "match", "biome": biome, "first": 0, "crews": [[{"kind": "crab", "module": "saw"}], [{"kind": "lobster", "module": "eel"}]]}
		view = app.open_board(LevelGen.make(setup), [-1, -1], scenery)
		return view)
	await app.swapped
	await wait(2.5)

func run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	for file in [App.SETTINGS, App.SETTINGS + ".new"]: if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	app = load("res://game/main.tscn").instantiate()
	root.add_child(app)
	await app.swapped
	await wait(0.6)
	shot("menu")
	expect(app.settings.found.is_empty(), "the collection starts empty")
	# On every floor all of them stand where they can be seen and reached.
	var floors := ["vents", "garden", "wreck", "reef"]
	var part := OS.get_environment("PART")
	for index in floors.size() if part in ["", "floors"] else 0:
		for scenery in ([11, 12, 13] if index == 3 else [21 + index]):
			await board(floors[index], scenery)
			var hidden := []
			for toy in view.toys.list:
				if toy.kind == "duck": continue
				var at := on(toy)
				if not Rect2(Vector2.ZERO, view.hud.size).grow(-20).has_point(at) or not view.playful(at) or view.toys.at(at) != toy: hidden.append(toy.kind)
			expect(view.toys.list.size() == Toy.KINDS.size() and hidden.is_empty(), "%s %d: all in reach %s" % [floors[index], scenery, hidden])
			shot("%s_%d" % [floors[index], scenery])
	if part == "floors":
		end()
		return
	if part != "": await board("reef", 13)
	var before := view.battle.checksum()
	var selected = view.selected
	var only := OS.get_environment("ONLY")
	for toy in view.toys.list:
		if only != "" and not toy.kind in only.split(","): continue
		if toy.kind == "duck":
			await meet(toy)
			shot("duck")
		await mouse(on(toy))
		await process_frame
		expect(view.toys.under == toy and toy.hovered, toy.kind + " notices the mouse")
		# All its acts one after another; for the rest one is enough.
		var times: int = Words.TOYS[toy.kind].acts.size() if part != "rest" else 1
		for turn in times:
			# The duck may be on its way out.
			if toy.kind == "duck" and turn > 0: await meet(toy)
			await mouse(on(toy), true)
			expect(toy.acting, "%s answers, %d" % [toy.kind, turn + 1])
			var step := 0
			while toy.acting and step < 14:
				await wait(0.65)
				if toy.acting: snap(toy, turn, step)
				tidy(toy)
				step += 1
			await rest(toy)
			expect(not toy.acting, toy.kind + " calms down")
		expect(toy.kind in app.settings.found, toy.kind + " is in the collection")
	if part == "acts":
		expect(view.battle.checksum() == before and view.selected == selected, "the match knows nothing of it")
		end()
		return
	expect(app.settings.found.size() == Toy.KINDS.size() and Store.read(app.SETTINGS).found.size() == Toy.KINDS.size(), "all of them are saved")
	expect(view.battle.checksum() == before and view.selected == selected, "the match knows nothing of it")
	var can: Toy = view.toys.list.filter(func(t): return t.kind == "can")[0]
	# The last of its acts is moving house; after all the acts above it may be out already.
	var out_now := can.position.distance_to(can.home) > 0.5
	for away in ([false, true, false] if out_now else [true, false]):
		can.pokes = 3
		await mouse(on(can), true)
		await rest(can)
		if away: expect(can.position.distance_to(can.home) > 0.5, "the can moved elsewhere")
		else: expect(can.position.distance_to(can.home) < 0.05, "and home again")
	# Impatient clicking breaks nothing.
	for toy in view.toys.list:
		if toy.visible: for i in 4: await mouse(on(toy), true)
	# The board comes first, and nothing answers under a pause.
	var unit: Borg = view.battle.units.filter(func(u): return u.team == 0)[0]
	var cell := view.stage.camera.unproject_position(view.ground(unit.pos))
	expect(not view.playful(cell), "the board is not a toy")
	await mouse(cell, true)
	expect(view.selected == unit, "a click on a unit still selects it")
	for toy in view.toys.list: await rest(toy)
	view.paused = true
	await mouse(on(can), true)
	expect(not can.acting, "nothing plays under a pause")
	view.paused = false
	# Leaving while something is moving.
	await mouse(on(can), true)
	app.show_finds()
	await app.swapped
	await wait(0.8)
	shot("finds")
	expect(app.scene is FindsScreen, "the collection opens")
	app.settings.found = ["can", "duck"]
	app.show_menu()
	await app.swapped
	await wait(0.8)
	var chip: Chip = app.find_children("*", "Button", true, false).filter(func(c): return c is Chip and c.caption.begins_with("Nálezy"))[0]
	expect(chip.caption == Words.FINDS.link % [2, Toy.KINDS.size()], "the menu counts")
	await mouse(chip.get_global_rect().get_center(), true)
	await app.swapped
	await wait(0.8)
	shot("finds2")
	expect(app.scene is FindsScreen, "and leads there")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_ESCAPE; key.keycode = KEY_ESCAPE; key.pressed = true
	root.push_input(key)
	await app.swapped
	expect(app.scene is MenuScreen, "Escape goes back")
	end()

func end() -> void:
	print("TOYS ", "PASS" if bad == 0 else "FAIL %d" % bad)
	quit(bad)
