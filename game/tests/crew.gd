extends SceneTree
## The choice of crews and floors with a real mouse. Runs without a window.
## Godot --headless --path . -s res://game/tests/crew.gd
var bad := 0
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1
func tap(at: Vector2) -> void:
	for down in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT; press.pressed = down; press.position = at; press.global_position = at
		root.push_input(press, true)
		await process_frame
func run() -> void:
	root.size = Vector2i(1920, 1080)
	root.add_child(Sfx.new())
	var page := CrewScreen.new()
	page.drivers = [-1, 1]
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(page)
	for i in 4: await process_frame
	expect(page.crews.size() == 2 and page.crews.all(func(c): return c.size() == 3), "two crews are ready at once")
	expect(page.spots.size() == 2 * (3 + 3 * 2 * 3) + Defs.BIOMES.size(), "everything can be clicked")
	var started := [false]
	page.fight.connect(func(): started[0] = true)
	# Five arrows, three pictures: go round every animal and every module.
	var met := {}
	for turn in Defs.MODULES.size() + 1:
		var one: Dictionary = page.crews[0][0]
		met[one.kind] = true
		met[one.module] = true
		await tap(page.spots[4][0].get_center())
		await tap(page.spots[7][0].get_center())
		var kinds: Array = page.crews[0].map(func(c): return c.kind)
		expect(kinds.all(func(k): return kinds.count(k) == 1), "nobody is in a crew twice (%s)" % ", ".join(kinds))
	expect(met.size() == Defs.BORGS.size() - 2 + Defs.MODULES.size(), "arrows offer all free animals and all modules (%d)" % met.size())
	var before: String = page.crews[1][2].module
	var spot: int = 3 + 18 + 3 + 2 * 6 + 3
	await tap(page.spots[spot][0].get_center())
	await tap(page.spots[spot + 1][0].get_center())
	expect(page.crews[1][2].module == before, "one arrow back, one forward")
	await tap(page.spots[1][0].get_center())
	expect(page.flags == [2, 1, 0, 3], "a click changes the faction, past that of the rival")
	await tap(page.spots[0][0].get_center())
	expect(page.flags == [0, 1, 2, 3], "and back")
	for i in Defs.BIOMES.size():
		await tap(page.spots[page.spots.size() - Defs.BIOMES.size() + i][0].get_center())
		expect(page.biome == Defs.BIOMES.keys()[i], "floor %s" % page.biome)
	await tap(page.go.position + page.go.size * 0.5)
	expect(started[0], "and into battle")
	var battle := LevelGen.match_for_two(5, 2, 0, page.crews, page.biome)
	for who in 2:
		for i in 3:
			var unit: Borg = battle.team(who)[i]
			var slot: String = Defs.MODULES[page.crews[who][i].module].slot
			expect(unit.kind == page.crews[who][i].kind and battle.kind_of(unit.get(slot)) == page.crews[who][i].module, "%s has the chosen %s" % [unit.kind, battle.kind_of(unit.get(slot))])
	# One animal each, three modules, up to four seats.
	page.queue_free()
	page = CrewScreen.new()
	page.mode = "last"
	page.drivers = [-1, 1, -2, -2]
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(page)
	for i in 4: await process_frame
	expect(page.crews.size() == 4 and page.table()[0].size() == 2, "four places, two taken")
	expect(page.spots.size() == 4 * 3 + 2 * (3 + 3 * 3) + Defs.BIOMES.size(), "an empty place offers nothing to turn (%d)" % page.spots.size())
	for turn in 6:
		await tap(page.seats[2].position + page.seats[2].size * 0.5)
		expect(page.drivers[2] == [-1, 3, 0, 1, 2, -2][turn], "the third seat: %s" % Words.DRIVERS[page.drivers[2] + 2])
	for turn in 5: await tap(page.seats[0].position + page.seats[0].size * 0.5)
	expect(page.drivers[0] == -1, "the first seat never stays empty")
	var spare: String = page.crews[0][0].spares[1]
	await tap(page.spots[3 + 3 + 2 * 3 + 1][0].get_center())
	expect(page.crews[0][0].spares[1] != spare, "what is in the pocket can be changed")
	print("CREW ", "PASS" if bad == 0 else "FAILED %d" % bad)
	quit(bad)
