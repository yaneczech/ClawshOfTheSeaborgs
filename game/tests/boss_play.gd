extends SceneTree
## Actual menu input, the two-slot roster, the campaign reward and its persisted profile.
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
	if out == "": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(out + "/" + name + ".png")

func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event, true)
		await process_frame

func button(code: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = 7
		event.button_index = code
		event.pressed = down
		root.push_input(event, true)
		for frame in 2: await process_frame

func run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	for path in [App.SETTINGS, Campaign.SAVE, App.SETTINGS + Store.ASIDE, Campaign.SAVE + Store.ASIDE]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	app = load("res://game/main.tscn").instantiate()
	root.add_child(app)
	await app.swapped
	await wait(0.7)
	expect(app.scene is MenuScreen and not app.giant_available(false), "boss is locked on a new profile")
	for code in [KEY_I, KEY_D, KEY_K, KEY_F, KEY_A]: await key(code)
	expect(app.giant_cheat and app.giant_available(false) and not app.giant_available(true), "IDKFA works only for local play")
	app.apply_settings()
	expect(not Store.read(App.SETTINGS).giant_unlocked, "cheat is not stored even when settings are saved")
	shot("keyboard_cheat")
	app.giant_cheat = false
	for code in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_B, JOY_BUTTON_A]:
		await button(code)
	expect(app.giant_cheat and app.scene is MenuScreen, "controller Konami code unlocks without selecting a menu item")
	shot("pad_cheat")
	expect(not app.scampi_cheat, "his codes do not let the langoustine in")
	app.giant_cheat = false
	for code in [KEY_I, KEY_D, KEY_D, KEY_Q, KEY_D]: await key(code)
	expect(app.scampi_cheat and not app.giant_cheat and app.scampi_available(false) and not app.scampi_available(true), "IDDQD lets in only her, and only for local play")
	shot("scampi_cheat")
	app.scampi_cheat = false
	for code in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_B, JOY_BUTTON_A]:
		await button(code)
	expect(app.scampi_cheat and not app.giant_cheat and app.scene is MenuScreen, "the other way round it is hers on a controller")
	app.scampi_cheat = false
	app.giant_cheat = true
	app.card = 2
	app.game = 2
	app.show_crew()
	await app.swapped
	await wait(0.7)
	var page: CrewScreen = app.scene
	expect(page.giant_allowed, "the local roster offers the reward")
	page.crews[0] = LevelGen.usual(["spiny", "crab", "shrimp"])
	page.turn(0, 0, "kind", 1)
	await wait(0.3)
	expect(page.crews[0].size() == 2 and page.crews[0][0].kind == "giant" and Link.fair_crew(page.crews[0], "match"), "selecting Kanimiso consumes two ordinary slots")
	shot("crew")
	page.turn(0, 0, "module", 1)
	page.turn(0, 0, "0", 1)
	expect(Link.fair_crew(page.crews[0], "match"), "both of the giant's equipment selectors keep the correct slot")
	page.turn(0, 0, "kind", -1)
	expect(page.crews[0].size() == 3 and Link.fair_crew(page.crews[0], "match"), "unselecting Kanimiso restores three ordinary slots")
	await wait(0.1)
	# The frame of a gamepad stays on the animal while the crew closes ranks around it.
	for index in [0, 2]:
		page.crews[0] = LevelGen.usual(["crab", "shrimp", "spiny"] if index == 2 else ["spiny", "crab", "shrimp"])
		await wait(0.2)
		app.pad.take(7)
		app.pad.follow()
		app.pad.focus = app.pad.targets().filter(func(one): return one.get("place") == [0, index, "kind"])[0]
		app.pad.turn(1)
		await wait(0.2)
		var there: Array = app.pad.focus.get("place", [])
		expect(page.crews[0].size() == 2 and there == [0, mini(index, 1), "kind"] and page.crews[0][there[1]].kind == "giant", "the frame stays on Kanimiso taken in slot %d" % index)
		app.pad.turn(1)
		await wait(0.2)
		expect(page.crews[0].size() == 3 and app.pad.focus.get("place") == [0, index, "kind"], "and on whoever comes after him")
	page.crews[0] = LevelGen.usual(["spiny", "crab", "shrimp"])
	page.turn(0, 0, "kind", 1)
	app.crews.match = page.crews
	app.giant_cheat = false
	var plan: Array = app.plan_match()
	expect(plan[0].crews[0].size() == 3 and plan[0].crews[0].all(func(one): return one.kind != "giant"), "a subsequent match after losing temporary access cannot use the giant")
	app.campaign = Campaign.new()
	app.campaign.reach("boss", 1)
	app.mission = "boss"
	var b := LevelGen.make(app.campaign.setup("boss", 42))
	b.knock_out(b.boss_of(1), 0)
	app.close_mission(b)
	await app.swapped
	await wait(0.7)
	expect(app.settings.giant_unlocked and app.giant_available(true) and app.scene.recruit_unlocked, "defeating the campaign boss earns the permanent reward, including online selection")
	expect(Store.read(App.SETTINGS).giant_unlocked and "boss" in Campaign.restore().done, "both saved profile and campaign record the victory")
	shot("reward")
	var old_profile := Store.read(App.SETTINGS)
	old_profile.erase("giant_unlocked")
	Store.write(App.SETTINGS, old_profile)
	app.settings.giant_unlocked = false
	app.load_settings()
	expect(app.settings.giant_unlocked, "an older profile with the completed mission earns the reward on load")
	# Resetting the campaign must not revoke the reward.
	Campaign.new().save()
	expect(Store.read(App.SETTINGS).giant_unlocked and app.giant_available(true), "starting a new campaign preserves the reward")
	app.show_menu()
	await app.swapped
	await wait(0.7)
	app.show_pause(true)
	await wait(0.3)
	app.overlay.show_tab("keys")
	await wait(0.3)
	shot("help_keys")
	Pad.brand = Pad.SENSE
	app.show_gamepad()
	await wait(0.3)
	shot("help_dualsense")
	app.close_graphics()
	await wait(0.3)
	app.overlay.show_tab("rules")
	await wait(0.3)
	shot("help_rules")
	app.close_pause()
	app.show_drills()
	await app.swapped
	await wait(0.5)
	var drill_page: DrillsScreen = app.scene
	expect(not drill_page.previous.get_global_rect().intersects(drill_page.next_page.get_global_rect()), "Czech previous and next page buttons are disjoint")
	shot("help_training")
	drill_page.page_change(1)
	await wait(0.3)
	shot("help_training_2")
	app.card = 2
	app.game = 2
	app.crews.match = [[{"kind": "giant", "module": "saw", "spares": ["armor"]}, {"kind": "spiny", "module": "battery"}], LevelGen.usual(Defs.TEAM)]
	app.show_match()
	await app.swapped
	await wait(1.0)
	var view: BattleView = app.battle_view
	app.pad.leave()
	view.hud.watch_lesson()
	if view.hud.coach >= 0 and view.hud.skip_chip.visible:
		expect(view.hud.skip_chip.get_global_rect().end.x + 8.0 <= view.hud.next_chip.get_global_rect().position.x, "Czech tutorial navigation has a gap")
	view.set_process(false)
	var path := []
	for unit in view.battle.team(0):
		for route in view.battle.reachable(unit).values():
			var cells: Array = [unit.pos] + route.filter(func(c): return c != unit.pos)
			if cells.size() > 2 and cells[1] - cells[0] != cells[2] - cells[1]:
				path = cells.slice(0, 3)
				break
		if not path.is_empty(): break
	expect(not path.is_empty(), "a genuine reachable path contains a bend")
	if path.is_empty(): path = [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(0, 1)]
	view.terrain.lines.way(path)
	await wait(0.3)
	var rim: PackedVector3Array = view.terrain.lines.layers.way_rim.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var fill: PackedVector3Array = view.terrain.lines.layers.way.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var rim_center := rim[rim.size() - 195]
	var fill_center := fill[fill.size() - 195]
	expect(rim_center.is_equal_approx(fill_center), "the inner and outer dot share the same world-space center")
	var planar := true
	for i in 96:
		if not is_equal_approx(rim[rim.size() - 195 + i].y, rim_center.y) or not is_equal_approx(fill[fill.size() - 195 + i].y, fill_center.y): planar = false
	expect(planar, "both discs lie at the same height on the bend")
	shot("giant_and_route")
	var events: Array[Dictionary] = [{"type": "turn", "side": 0}]
	expect(view.chatter(events).get("line", "") != Words.NET.langusta, "the LAN joke is unavailable in a local match")
	var network := Link.new()
	view.link = network
	expect(view.chatter(events).get("line", "") == Words.NET.langusta, "Langouste makes the LAN joke in a network match")
	expect(view.chatter(events).get("line", "") != Words.NET.langusta, "the LAN joke only appears once per match")
	view.link = null
	network.free()
	print("BOSS PLAY ", "PASS" if bad == 0 else "FAIL %d" % bad)
	quit(bad)
