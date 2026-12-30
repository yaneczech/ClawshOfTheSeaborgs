extends SceneTree
## The page of the achievements, the way they are announced and kept, and the crustacean they earn, in the real app.
## DIR=/out Godot --path . -s res://game/tests/feats_play.gd
const App := preload("res://game/app.gd")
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
	await wait(0.7)
	shot("menu")
	expect(not app.scampi_available(), "nobody has her from the start")
	app.settings.feats = ["swim", "soup", "last"]
	app.settings.crewed = ["crab", "lobster", "boxer", "fiddler"]
	app.scene.feats.emit()
	await app.swapped
	await wait(0.7)
	expect(app.scene is FeatsScreen, "the menu leads to the page")
	shot("page")
	# A match in which the last one is earned.
	app.settings.feats = Feats.LIST.filter(func(k): return k != "swim")
	app.crews.match = [[{"kind": "scampi", "module": "saw"}, {"kind": "crab", "module": "battery"}, {"kind": "shrimp", "module": "hammer"}], LevelGen.usual(Defs.TEAM)]
	app.card = 2; app.game = 2
	app.settings.taught = app.settings.taught.map(func(_t): return true)
	app.settings.drivers = [-1, 1, -2, -2]
	app.first = 0
	expect(app.plan_match()[0].crews[0].all(func(one): return one.kind != "scampi"), "she cannot be smuggled in")
	app.show_match()
	await app.swapped
	await wait(2.2)
	var view: BattleView = app.battle_view
	var b := view.battle
	var a: Borg = b.team(0).filter(func(u): return b.kind_of(u.claw) == "hammer")[0]
	var foe: Borg = b.team(1).filter(func(u): return not u.is_charger())[0]
	var spot := lay_out(b, a, foe)
	expect(spot, "there is a place for a push over the edge")
	view.sync()
	while view.busy: await process_frame
	expect(view.issue({"t": "attack", "id": a.id, "weapon": "claw", "at": foe.pos, "turn": 0}), "the blow")
	expect(not foe.alive and "swim" in app.settings.feats and app.note.queue.size() == 2 and app.note.age == 0.0, "it is earned at once but not shown yet: %s" % [app.note.queue])
	expect("swim" in Store.read(App.SETTINGS).feats, "and on the disk")
	while view.rolling: await process_frame
	await wait(0.8)
	shot("note")
	expect(app.note.age > 0.0, "it is announced once the board is quiet")
	expect(Saved.read(Saved.MATCH).get("feats") is Dictionary, "the match on the disk knows what has been watched")
	app.show_menu()
	await app.swapped
	await wait(0.8)
	expect(app.scene is FeatsScreen and app.settings.crowned, "all ten are celebrated once")
	await wait(4.0)
	shot("whole")
	app.scene.back.emit()
	await app.swapped
	await wait(0.8)
	expect(app.scene is MenuScreen, "and then it is the menu again")
	shot("menu_kept")
	app.crews.erase("match")
	app.show_crew()
	await app.swapped
	await wait(0.6)
	var page: CrewScreen = app.scene
	for i in 14: if page.crews[0][0].kind != "scampi": page.turn(0, 0, "kind", 1)
	expect(page.crews[0][0].kind == "scampi", "the arrows get to her")
	expect(Link.fair_crew(page.crews[0], "match"), "she takes an ordinary place")
	page.pair = []
	await wait(0.4)
	shot("crew")
	# Both of her attacks, seen.
	app.crews.match = [page.crews[0], LevelGen.usual(Defs.TEAM)]
	app.biome = "reef"
	app.show_match()
	await app.swapped
	await wait(2.2)
	view = app.battle_view
	b = view.battle
	a = b.team(0).filter(func(u): return u.kind == "scampi")[0]
	foe = b.team(1).filter(func(u): return u.claw != 0)[0]
	a.claw = 0
	for one in b.units: if one != a and one != foe and not one.is_charger() and Hex.distance(one.pos, Vector2i.ZERO) < 3: one.pos = free_far(b)
	a.pos = Vector2i(0, 0); foe.pos = Vector2i(1, 0)
	for cell in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]: b.cells[cell].t = "sand"
	b.fury = b.fury.map(func(_f): return b.fury_full)
	a.acted = false
	view.sync()
	view.selected = a
	await wait(0.6)
	var steps := func(name: String, times: Array) -> void:
		var before := 0.0
		for t in times:
			await wait(t - before)
			before = t
			shot("%s_%02d" % [name, int(t * 10)])
	expect(view.issue({"t": "attack", "id": a.id, "weapon": "base", "at": foe.pos, "turn": 0}), "she pinches")
	await steps.call("pinch", [0.2, 0.5, 0.9])
	while view.busy: await process_frame
	expect(a.claw != 0 and foe.claw == 0 and view.node_of(a.id).gadgets.has("claw") and not view.node_of(foe.id).gadgets.has("claw"), "and has the module on")
	a.acted = false
	a.used.clear()
	b.fury = b.fury.map(func(_f): return b.fury_full)
	expect(view.issue({"t": "attack", "id": a.id, "weapon": "bang", "at": foe.pos, "turn": 0}), "she burrows")
	await steps.call("burrow", [0.3, 0.6, 1.0, 1.4, 1.8])
	while view.busy: await process_frame
	await wait(0.3)
	shot("burrow_after")
	expect(a.pos == Vector2i(1, 0) and view.node_of(a.id).position.distance_to(view.ground(a.pos)) < 0.1, "and stands where the other one stood: %s %s" % [a.pos, view.node_of(a.id).position])
	print("FEATS PLAY ", "PASS" if bad == 0 else "FAILED %d" % bad)
	quit(mini(bad, 1))

func free_far(b: Battle) -> Vector2i:
	for cell in b.cells: if Hex.distance(cell, Vector2i.ZERO) >= 3 and b.walkable(cell): return cell
	return Vector2i.ZERO
func lay_out(b: Battle, a: Borg, foe: Borg) -> bool:
	for cell in b.cells:
		if b.at(cell) == null and Hex.distance(cell, Vector2i.ZERO) <= 2 and b.walkable(cell) and b.walkable(cell + Vector2i(1, 0)) and b.walkable(cell + Vector2i(2, 0)):
			b.cells[cell + Vector2i(2, 0)].t = "abyss"
			a.pos = cell; foe.pos = cell + Vector2i(1, 0)
			return true
	return false
