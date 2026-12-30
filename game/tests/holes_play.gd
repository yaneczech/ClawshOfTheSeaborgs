extends SceneTree
## The fifth floor in the real app: its music, the way through the holes, the preview of it, and somebody thrown in.
## DIR=/out Godot --path . -s res://game/tests/holes_play.gd
var app: Node
var bad := 0
var out := OS.get_environment("DIR")

func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1
func wait(seconds: float) -> void: await create_timer(seconds, true, false, true).timeout
func shot(name: String) -> void:
	if out == "" or DisplayServer.get_name() == "headless": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(out + "/" + name + ".png")

func run() -> void:
	app = load("res://game/main.tscn").instantiate()
	root.add_child(app)
	await app.swapped
	app.settings.taught = app.settings.taught.map(func(_t): return true)
	app.settings.drivers = [-1, -1, -2, -2]
	app.card = 2; app.game = 2; app.first = 0
	app.show_crew()
	await app.swapped
	await wait(0.6)
	app.scene.pick_floor("mud")
	await wait(0.4)
	shot("crew")
	app.biome = "mud"
	app.crews.match = [[{"kind": "crab", "module": "hammer"}, {"kind": "lobster", "module": "battery"}, {"kind": "shrimp", "module": "saw"}], LevelGen.usual(Defs.TEAM)]
	app.show_match()
	await app.swapped
	await wait(2.4)
	var view: BattleView = app.battle_view
	var b := view.battle
	expect(b.biome == "mud" and Sfx.me.song == "music_mud", "the floor has its own song")
	var hole: Vector2i = b.cells.keys().filter(func(c): return b.has(c, "hole"))[0]
	var there := b.way_out(hole)
	var beside: Array = range(6).filter(func(d): return b.walkable(Hex.neighbor(hole, d)))
	var a: Borg = b.team(0).filter(func(u): return b.kind_of(u.claw) == "hammer")[0]
	a.pos = Hex.neighbor(hole, beside[0])
	view.sync()
	view.select(a)
	await wait(0.4)
	view.look_at_cell(hole)
	view.hud.queue_redraw()
	expect(view.plan.get("t") == "move" and view.facts.slides.size() == 1 and view.facts.slides[0].to == there, "the arrow shows where it comes out")
	await wait(0.2)
	view.look_at_cell(hole)
	view.hud.queue_redraw()
	await process_frame
	shot("plan")
	view.look_at_cell(hole)
	expect(view.issue({"t": "move", "id": a.id, "to": hole}), "into the hole")
	for i in 14:
		await wait(0.09)
		if i in [3, 6, 9]: shot("dive_%d" % i)
	while view.busy: await process_frame
	await wait(0.5)
	shot("out")
	expect(a.pos == there and view.views[a.id].position.distance_to(view.ground(there)) < 0.2, "and out of the other one")
	# Thrown in with a hammer.
	var foe: Borg = b.team(1).filter(func(u): return not u.is_charger())[0]
	var way := -1
	for d in 6:
		var near := Hex.neighbor(hole, d + 3)
		if b.walkable(near) and b.walkable(Hex.neighbor(near, d + 3)): way = d
	expect(way >= 0, "there is a run-up")
	foe.pos = Hex.neighbor(hole, way + 3)
	a.pos = Hex.neighbor(foe.pos, way + 3)
	a.acted = false; a.used.clear()
	view.sync()
	expect(view.issue({"t": "attack", "id": a.id, "weapon": "claw", "at": foe.pos, "turn": 0}), "a blow towards the hole")
	while view.busy: await process_frame
	await wait(0.5)
	shot("thrown")
	expect(foe.alive and foe.pos == there and view.views[foe.id].position.distance_to(view.ground(there)) < 0.2, "comes out there as well")
	print("HOLES PLAY PASS" if bad == 0 else "HOLES PLAY FAILED %d" % bad)
	quit(1 if bad else 0)
