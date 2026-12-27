extends SceneTree
## Leaves matches half done and comes back to them through the real app: a free match and a mission, and what the menu says.
## DIR=/out Godot --path . -s res://game/tests/saved_play.gd
var app
var bad := 0
var out := OS.get_environment("DIR")
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1
func rest(sec: float) -> void: await create_timer(sec, true, false, true).timeout
func shot(label: String) -> void:
	if out == "": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/s_%s.jpg" % [out, label], 0.9)
func next(old: Node, type: Variant) -> Node:
	var late := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < late:
		if is_instance_valid(app.scene) and app.scene != old and app.curtain.color.a <= 0.0 and not app.swapping:
			expect(is_instance_of(app.scene, type), "the right page comes")
			return app.scene
		await process_frame
	expect(false, "something comes next"); return null
func chip(from: Node, caption: String) -> Chip:
	for one in from.find_children("*", "Button", true, false): if one is Chip and one.caption == caption and one.is_visible_in_tree(): return one
	expect(false, "there is a button " + caption); return null
## So many actions of the computer in the place of whoever is on turn.
func act(view: BattleView, many: int) -> void:
	view.auto = true
	view.pace = 0.1
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var late := Time.get_ticks_msec() + 60000
	while many > 0 and is_instance_valid(view) and not view.over and Time.get_ticks_msec() < late:
		await process_frame
		if not is_instance_valid(view) or view.busy or view.over: continue
		var c: Dictionary = Brain.think(view.battle, rng, 1.0)
		if c.has("id"): view.select(view.battle.by_id(c.id))
		if not view.issue(c): view.issue({"t": "end"})
		many -= 1
	while many == 0 and is_instance_valid(view) and view.busy and not view.brained() and not view.over: await process_frame

func run() -> void:
	for slot in [Saved.MATCH, Saved.MISSION]: Saved.drop(slot)
	if Campaign.exists(): DirAccess.remove_absolute(Campaign.SAVE)
	app = load("res://game/main.tscn").instantiate()
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	root.add_child(app)
	app.settings.taught = Defs.CARDS.map(func(_i): return true)
	app.settings.drivers = [-1, -1, -2, -2]
	var menu := await next(null, MenuScreen)
	expect(menu.kept == "" and menu.mission == "", "nothing to go on with at first")
	await open_match(menu)
	await mission()
	Saved.drop(Saved.MATCH)
	DirAccess.remove_absolute(Campaign.SAVE)
	print("SAVED PLAY ", "PASS" if bad == 0 else "FAILED")
	quit(bad)

func open_match(menu: Node) -> void:
	app.settings.flags = [2, 3, 0, 1]
	app.settings.tones = [3, 1, 2, 0]
	app.card = 1; app.game = 1; app.first = 0
	app.show_match()
	var view: BattleView = await next(menu, BattleView)
	expect(Saved.read(Saved.MATCH).is_empty(), "looking at the board is not a match yet")
	# Somebody has to be gone, so that the dead stay dead.
	await act(view, 3)
	var gone := 0
	while view.battle.units.all(func(u): return u.alive) and not view.over and gone < 90: gone += 1; await act(view, 1)
	expect(not view.over and gone < 90, "somebody is down after %d actions" % gone)
	view.pace = 1.0
	var there := view.battle.checksum()
	var place := view.terrain.stands
	var around: int = app.scenery
	var left := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for i in 5:
		app.show_pause(); await rest(0.05)
		app.close_pause(); await rest(0.05)
	expect(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == left, "a pause leaves nothing behind")
	app.show_pause(); await rest(0.3); await shot("pause")
	chip(app.overlay, Words.PAUSE.leave).pressed.emit()
	menu = await next(view, MenuScreen)
	await rest(0.5); await shot("menu")
	expect(menu.kept.contains(Words.GAMES[1][0]), "the menu offers it: " + menu.kept)
	# Meanwhile everything else may change.
	app.settings.flags = [0, 1, 2, 3]; app.settings.tones = [0, 1, 2, 3]; app.card = 4
	Ui.wear()
	chip(menu, Words.MENU.resume).pressed.emit()
	view = await next(menu, BattleView)
	expect(view.battle.checksum() == there and app.scenery == around and app.card == 1 and view.terrain.stands == place, "and it is the same match in the same reef")
	expect(Ui.flags[0] == 2 and Ui.tones[0] == 3, "in the same colours")
	expect(view.difference() == "", "the picture agrees with the rules: " + view.difference())
	await rest(2.0); await shot("again")
	await act(view, 200)
	expect(view.drift == 0 if is_instance_valid(view) else true, "it can be played to the end")
	# As if the game went away during the cheering.
	expect(Saved.read(Saved.MATCH).get("battle", Battle.new()).winner >= 0 or app.scene is DuelScreen, "the winner is on the disk too")
	var result := await next(view, DuelScreen)
	expect(Saved.read(Saved.MATCH).is_empty(), "a finished match does not wait any more")
	result.done.emit()
	menu = await next(result, MenuScreen)
	expect(menu.kept == "", "and the menu knows")

func mission() -> void:
	app.campaign = Campaign.new()
	app.campaign.level = 0
	app.campaign.heard = ["prologue", "gate", "gate+"]
	app.campaign.save()
	var old: Node = app.scene
	app.show_mission("gate")
	var view: BattleView = await next(old, BattleView)
	await act(view, 2)
	var there := view.battle.checksum()
	app.show_pause(); await rest(0.1)
	app.overlay.leave.emit()
	var map := await next(view, CampaignScreen)
	expect(map.running == "gate" and map.here == "gate" and map.start.caption == Story.UI.on and map.afresh.visible, "the map offers the mission")
	await rest(0.5); await shot("map")
	# Changes of the crew do not touch those who are already inside.
	app.campaign.turn_part(0, "claw")
	map.leave.pressed.emit()
	var menu := await next(map, MenuScreen)
	expect(menu.mission == "gate" and menu.kept == "", "the menu tells them apart")
	menu.campaign.emit()
	map = await next(menu, CampaignScreen)
	map.start.pressed.emit()
	view = await next(map, BattleView)
	expect(view.battle.checksum() == there and app.campaign.fit[0].claw == "saw" and view.brains == [-1, 0], "the mission goes on with the crew that went")
	for foe in view.battle.team(1): view.battle.knock_out(foe, 0)
	Saved.write(Saved.MISSION, view.battle, {"drivers": view.brains, "scenery": 5, "mission": "gate", "fit": app.campaign.fit})
	app.show_campaign()
	map = await next(view, CampaignScreen)
	map.start.pressed.emit()
	await next(map, DuelScreen)
	expect(app.campaign.done == ["gate"] and Saved.read(Saved.MISSION).is_empty(), "a victory that nobody saw still counts, once")
