extends SceneTree
## The faction is picked by clicking, before the simple games and at the table, and the whole match then wears it.
## DIR=/tmp keeps the pictures. godot --path . -s res://game/tests/sides_play.gd
var bad := 0
var dir := OS.get_environment("DIR")

func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	run.call_deferred()

func same(got: Variant, want: Variant, what: String) -> void:
	print("ok    " if got == want else "FAIL  ", what, "" if got == want else ": got %s, want %s" % [got, want])
	if got != want: bad += 1

func settled(app: Node) -> void:
	await process_frame
	while app.swapping: await process_frame
	await create_timer(0.6, true, false, true).timeout

func shot(label: String) -> void:
	if dir == "": return
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, label])

func worn(app: Node) -> Array:
	var units: Array = app.battle_view.battle.units
	return range(app.battle_view.battle.teams).map(func(t): return app.battle_view.views[units.filter(func(u): return u.team == t)[0].id].side)

func run() -> void:
	for file in ["user://test_nastaveni.json", "user://test_nastaveni.json.new"]: DirAccess.remove_absolute(file)
	var app: Node = load("res://game/main.tscn").instantiate()
	root.add_child(app)
	await app.swapped
	await settled(app)
	app.show_pick()
	await settled(app)
	var pick: PickScreen = app.scene
	pick.flag.stepped.emit(1)
	same(pick.flags, [1, 0, 2, 3], "the other player takes what I left")
	await shot("pick")
	pick.chosen.emit(0)
	await settled(app)
	same(worn(app), [1, 0], "I play blue and the rival yellow")
	same(Ui.SIDES[0], Ui.SKY, "and so do the panels")
	await shot("match")
	var battle: Battle = app.battle_view.battle
	battle.winner = 0
	app.show_result(battle)
	await settled(app)
	same(Ui.flags, [1, 0, 2, 3], "the result keeps the colours")
	await shot("result")
	app.show_menu()
	await settled(app)
	same(Ui.flags, [0, 1, 2, 3], "the menu has its own again")
	same(Store.read(app.SETTINGS).flags.map(func(f): return int(f)), [1, 0, 2, 3], "the choice is remembered")
	# At the table, by the arrows; an empty seat in the middle must not move the colours.
	app.card = Defs.CARDS.find("last"); app.game = 2
	app.show_crew()
	await settled(app)
	var crew: CrewScreen = app.scene
	crew.drivers = [-1, 1, -2, 1]
	for i in 2: crew.dye(0)
	same(crew.flags[0], 3, "two steps on")
	await shot("crew4")
	var want := [crew.flags[0], crew.flags[1], crew.flags[3]]
	crew.fight.emit()
	await settled(app)
	same(worn(app), want, "everybody plays for their own")
	await shot("three")
	# Over the network nobody's faction may be taken.
	crew = CrewScreen.new()
	crew.mode = "match"; crew.owners = [0, 1]; crew.me = 1; crew.drivers = [-1, -1]
	app.add_child(crew)
	crew.dye(1)
	same(crew.flags, [0, 2, 1, 3], "a guest takes a free one")
	crew.dye(1, 1); crew.dye(1, 1)
	same(crew.flags[0], 0, "and never that of the host")
	crew.queue_free()
	app.card = 2
	app.show_crew()
	await settled(app)
	await shot("crew2")
	print("SIDES ", "PASS" if bad == 0 else "FAIL")
	quit(bad)
