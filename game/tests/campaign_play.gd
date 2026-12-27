extends SceneTree
## Walks through the whole campaign in the real app: stories, map, choices, results, both endings, saving.
## The missions in PLAY are really played (by the computer in the player's place), the others are handed over as won.
## PLAY=gate ROAD=0 DIR=/out PACE=0.3 Godot --path . -s res://game/tests/campaign_play.gd
var app
var bad := 0
var out := OS.get_environment("DIR")
var road := int(OS.get_environment("ROAD"))
var pictures := 0
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1
func rest(sec: float) -> void: await create_timer(sec, true, false, true).timeout
func shot(label: String) -> void:
	if out == "": return
	pictures += 1
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/k%d_%02d_%s.jpg" % [out, road, pictures, label], 0.88)
## Waits for a new scene and says what it is.
func next(old: Node) -> Node:
	var late := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < late:
		if is_instance_valid(app.scene) and app.scene != old and app.curtain.color.a <= 0.0 and not app.swapping: return app.scene
		await process_frame
	expect(false, "something comes next"); return null
func run() -> void:
	if Campaign.exists(): DirAccess.remove_absolute(Campaign.SAVE)
	app = load("res://game/main.tscn").instantiate()
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	root.add_child(app)
	var play := (OS.get_environment("PLAY") if OS.has_environment("PLAY") else "gate").split(",")
	var here := await next(null)
	expect(here is MenuScreen, "menu"); await rest(0.4); await shot("menu")
	here.campaign.emit()
	var steps := 0; var told := 0; var lost := false; var missions := 0
	while steps < 80:
		steps += 1
		here = await next(here)
		if here == null: break
		await rest(0.15)
		if here is StoryScreen:
			told += 1
			if told == 1:
				var both := InputEventKey.new()
				both.physical_keycode = KEY_ENTER; both.pressed = true; both.alt_pressed = true
				here.age = 1000.0
				here._unhandled_key_input(both)
				expect(here.index == 0, "Alt+Enter is for the window, not for the story")
				both.alt_pressed = false
				here._unhandled_key_input(both)
				expect(here.index == 1, "Enter alone turns the page")
			for i in here.lines.size() * 2 + 2:
				if here.closed: break
				if told in [1, 3, 16, 17] and i in [1, 3, 5]: await rest(0.4); await shot("story")
				here.advance()
			expect(here.closed, "the story ends after %d sentences" % here.lines.size())
		elif here is ChoiceScreen:
			await shot("choice")
			here.chosen.emit(1 if here.options.size() == 2 and road == 1 else 0)
		elif here is CampaignScreen:
			await shot("map")
			var c: Campaign = here.campaign
			expect(Campaign.restore().done == c.done, "the way so far is saved (%s)" % ", ".join(c.done))
			if c.ended != "": break
			here.here = c.open()[mini(road, c.open().size() - 1)]
			await process_frame; await process_frame
			expect(here.spots.size() > 12, "there is something to click")
			here.go.emit(here.here)
		elif here is BattleView:
			var view: BattleView = here
			var id: String = app.mission
			expect(view.battle.side == 0 and not view.brained(), "%s: the player begins" % id)
			if missions % 2 == 0 or id == "self": await rest(1.6); await shot("board_" + id)
			missions += 1
			if id == "gate" and not lost:
				# The first try ends badly, so that the way back works too.
				lost = true
				view.battle.winner = 1 if road == 0 else Battle.DRAW
				await view.conclude()
			elif id in play: await fight(view)
			else:
				for foe in view.battle.team(1): view.battle.knock_out(foe, 0)
				view.battle.winner = 0
				view.finished.emit(view.battle)
		elif here is DuelScreen:
			await shot("result")
			expect(here.mission, "the result knows it belongs to a mission")
			here.again.emit()
	expect(app.campaign.ended == ["peace", "screw"][road], "the campaign ends: %s" % app.campaign.ended)
	expect(app.campaign.roster.size() == Defs.BORGS.size() and app.campaign.perks.size() == 4, "with everybody aboard and four advantages (%d)" % app.campaign.perks.size())
	DirAccess.remove_absolute(Campaign.SAVE)
	print("CAMPAIGN PLAY road %d %s" % [road, "PASS" if bad == 0 else "FAILED"])
	quit(bad)
func fight(view: BattleView) -> void:
	view.auto = true
	view.pace = float(OS.get_environment("PACE")) if OS.has_environment("PACE") else 0.3
	var rng := RandomNumberGenerator.new(); rng.seed = 4
	var late := Time.get_ticks_msec() + 100000
	var ended := [false]
	view.finished.connect(func(_b): ended[0] = true)
	while not ended[0] and Time.get_ticks_msec() < late:
		await process_frame
		if ended[0] or view.busy or view.over: continue
		expect(view.issue(Brain.decide(view.battle, rng, 1)), "a move")
	expect(ended[0] and view.drift == 0, "%s was played, the picture never differed (%d)" % [app.mission, view.drift])
	# Lost or won, the story goes on.
	if view.battle.winner != 0: print("      lost, trying again")
