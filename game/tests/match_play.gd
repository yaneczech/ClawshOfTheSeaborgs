extends SceneTree
## Plays whole matches through the real app, from the menu to the result and into a rematch.
## GAME=0 to 6 (index to Defs.CARDS) DRIVERS=-1,1,1,1 BIOME=vents SEED=n DIR=/out PACE=0.3 Godot --path . -s res://game/tests/match_play.gd
var app
var out := OS.get_environment("DIR")
var game := int(OS.get_environment("GAME"))
var bad := 0
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")   # before anything touches user://
	call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1
func rest(sec: float) -> void: await create_timer(sec, true, false, true).timeout
func shot(label: String) -> void:
	if out == "": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/g%d%s_%s.jpg" % [out, game, OS.get_environment("BIOME"), label], 0.88)
func arrive(type) -> bool:
	var late := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < late:
		if is_instance_valid(app.scene) and is_instance_of(app.scene, type) and app.curtain.color.a <= 0.0 and not app.swapping: return true
		await process_frame
	return false
func run() -> void:
	app = load("res://game/main.tscn").instantiate()
	# The person at this computer keeps their mouse; the test brings its own.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	root.add_child(app)
	app.settings.taught = Defs.CARDS.map(func(_i): return OS.get_environment("COACH") == "")
	app.settings.tempo = 1.0
	app.settings.drivers = [-1, -1, -2, -2]
	if OS.has_environment("DRIVERS"): app.settings.drivers = Array(OS.get_environment("DRIVERS").split(",")).map(func(d): return int(d))
	expect(await arrive(MenuScreen), "menu"); await rest(0.5); await shot("1menu")
	app.show_pause(true); await rest(0.2); await shot("2help"); app.close_pause()
	app.scene.play.emit()
	expect(await arrive(PickScreen), "choice of the game"); await rest(0.2); await shot("3pick")
	app.scene.chosen.emit(game)
	if game >= 2 or app.settings.drivers[1] == -1:
		expect(await arrive(CrewScreen), "crews and floors")
		if OS.has_environment("BIOME"): app.scene.biome = OS.get_environment("BIOME")
		await rest(0.3); await shot("3crew")
		app.scene.fight.emit()
	expect(await arrive(BattleView), "board opens")
	var view: BattleView = app.battle_view
	await rest(1.8); await shot("4board")
	app.show_pause(); await rest(0.2)
	expect(view.paused, "the pause stops the board"); await shot("4pause"); app.close_pause()
	expect(not view.paused, "and lets it go on")
	view.auto = true
	view.pace = float(OS.get_environment("PACE")) if OS.has_environment("PACE") else 0.3
	var rng := RandomNumberGenerator.new(); rng.seed = int(OS.get_environment("SEED")) + 5
	var late := Time.get_ticks_msec() + 150000
	var acts := 0; var undone := false; var pictures := 0
	while is_instance_valid(view) and not view.over and Time.get_ticks_msec() < late:
		await process_frame
		if not is_instance_valid(view) or view.busy or view.over: continue
		var c: Dictionary = Brain.think(view.battle, rng, 1.0)
		if c.has("id"): view.select(view.battle.by_id(c.id))
		if c.t == "attack" and pictures < 5:
			pictures += 1
			view.mouse_at = Hex.to_world(c.at) + Hex.to_world(Hex.DIRS[view.battle.shove_dir(view.selected, c.at, c.turn)]) * 0.4
			view.armed = c.weapon
			view.look_at_cell(c.at); await process_frame; await process_frame; await shot("5preview%d" % pictures)
			var trial := view.preview.checksum() if view.preview != null else 0
			if view.plan != c: print("PLAN ", view.plan, " wanted ", c, " sides ", view.battle.sides(view.selected, c.weapon, c.at))
			expect(view.issue(c) and trial == view.battle.checksum(), "what the preview showed is what happened")
			continue
		expect(view.issue(c), "the board accepts %s" % c.t)
		if c.t == "move" and not undone:
			undone = true
			while view.busy: await process_frame
			var there := view.battle.checksum()
			view.undo()
			expect(view.battle.checksum() != there and view.difference() == "", "a step can be taken back")
			view.issue(c)
		acts += 1
	expect(is_instance_valid(view) and view.over, "the match ends after %d actions" % acts)
	if is_instance_valid(view):
		expect(view.drift == 0, "the picture never differs from the rules (%d times)" % view.drift)
		print("END winner ", view.battle.winner, " round ", view.battle.round_no, " torn ", view.battle.tears)
	expect(await arrive(DuelScreen), "result opens"); await rest(0.3); await shot("6result")
	app.scene.again.emit(); await rest(0.6)
	expect(await arrive(BattleView) and app.battle_view.battle.side == 1, "in a rematch the other side starts")
	print("PLAY game %d %s" % [game, "PASS" if bad == 0 else "FAILED"])
	quit(bad)
