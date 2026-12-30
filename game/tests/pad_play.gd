extends SceneTree
## Goes through the whole game with a gamepad only: every page, a match and an exercise. Nothing is clicked with a mouse until the end.
## DIR=/out BRAND=2 SEABORGS_LANG=en Godot --path . -s res://game/tests/pad_play.gd
var app
var bad := 0
const OURS := 7                        # real gamepads, mice and keyboards are left out, see Pad.only
const PARTS := ["pages", "fight", "exercise", "first"]      # PART=fight plays only one of them
var out := OS.get_environment("DIR")
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1
func rest(sec: float) -> void: await create_timer(sec, true, false, true).timeout
func shot(label: String, wait := 0.25) -> void:
	if out == "": return
	if wait > 0.0: await rest(wait)
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/p_%s.jpg" % [out, label], 0.92)
func next(old, type: Variant) -> Node:
	var late := Time.get_ticks_msec() + 40000
	var transition_clean := true
	while Time.get_ticks_msec() < late:
		if app.swapping or app.curtain.color.a > 0.0:
			transition_clean = transition_clean and not app.pad.frame.visible
		if is_instance_valid(app.scene) and app.scene != old and app.curtain.color.a <= 0.0 and not app.swapping:
			expect(is_instance_of(app.scene, type), "the right page comes")
			expect(transition_clean, "focus frame never crosses a transition")
			await rest(0.1)
			if app.pad.focus.is_empty():
				expect(not app.pad.frame.visible and not app.pad.frame.at.has_area(), "no ghost frame without a target")
			elif Pad.led():
				expect(app.pad.frame.at.get_center().distance_to(app.pad.focus.rect.get_center()) < 4.0, "frame snaps to the new screen")
			return app.scene
		await process_frame
	expect(false, "something comes next"); return null
func button(index: int, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index; event.pressed = down; event.device = OURS
	Input.parse_input_event(event)
	for i in 3: await process_frame
func tap(index: int) -> void:
	await button(index, true)
	await button(index, false)
func axis(index: int, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = index; event.axis_value = value; event.device = OURS
	Input.parse_input_event(event)
	for i in 3: await process_frame
const LEFT := JOY_BUTTON_DPAD_LEFT
const RIGHT := JOY_BUTTON_DPAD_RIGHT
const UP := JOY_BUTTON_DPAD_UP
const DOWN := JOY_BUTTON_DPAD_DOWN
const A := JOY_BUTTON_A
const B := JOY_BUTTON_B
const X := JOY_BUTTON_X
const MENU := JOY_BUTTON_START
const VIEW := JOY_BUTTON_BACK
## Finds the way to a thing on the page, and then goes it with the cross.
func walk(to: Callable) -> bool:
	var start: Dictionary = app.pad.focus
	if start.is_empty(): return false
	var todo := [[start, []]]
	var seen := [start.rect]
	var path = null
	while not todo.is_empty() and path == null:
		var now: Array = todo.pop_front()
		if to.call(now[0]): path = now[1]; break
		for lean in [[Vector2.LEFT, LEFT], [Vector2.RIGHT, RIGHT], [Vector2.UP, UP], [Vector2.DOWN, DOWN]]:
			app.pad.focus = now[0]
			if settings_page() and lean[0].y == 0 and now[0].has("turn"): continue
			app.pad.move(lean[0])
			if app.pad.focus.rect in seen: continue
			seen.append(app.pad.focus.rect)
			todo.append([app.pad.focus, now[1] + [lean[1]]])
	app.pad.focus = start
	if path == null: return false
	for one in path: await tap(one)
	return not app.pad.focus.is_empty() and to.call(app.pad.focus)
func key(code: int) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code; event.keycode = code; event.pressed = down; event.device = OURS
		Input.parse_input_event(event)
		await rest(0.1)
func settings_page() -> bool: return app.pad.page() is PauseScreen or app.pad.page() is PictureScreen
func named(caption: String) -> Callable: return func(f): return f.get("key") is Chip and f.key.caption == caption
## Every target can be reached from the first one with the cross alone.
func reachable(label: String) -> void:
	var list: Array = app.pad.targets()
	var seen := [app.pad.focus.rect]
	var todo := [app.pad.focus]
	while not todo.is_empty():
		var from: Dictionary = todo.pop_back()
		for lean in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			app.pad.focus = from
			if settings_page() and lean.y == 0 and from.has("turn"): continue
			app.pad.move(lean)
			if app.pad.focus.rect not in seen: seen.append(app.pad.focus.rect); todo.append(app.pad.focus)
	if settings_page() or app.pad.page() is CrewScreen or app.pad.page() is PickScreen: sensible(label)
	var lost := list.filter(func(one): return one.rect not in seen)
	expect(lost.is_empty(), "%s: everything can be reached (%d of %d) %s" % [label, list.size() - lost.size(), list.size(), lost.map(func(l): return l.rect)])
	app.pad.focus = {}
	await process_frame
	await process_frame
func calm(view: BattleView) -> void:
	var late := Time.get_ticks_msec() + 30000
	while is_instance_valid(view) and view.busy and Time.get_ticks_msec() < late: await process_frame
	await rest(0.15)
## Aside stays in the row, and from everything above the buttons there is a way down.
func sensible(label: String) -> void:
	var keep: Dictionary = app.pad.focus
	var wrong := []
	var foot := 0.0
	for one in app.pad.targets(): foot = maxf(foot, one.rect.end.y)
	for one in app.pad.targets():
		for lean in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			if lean.y == 0 and settings_page() and one.has("turn"): continue
			app.pad.focus = one
			app.pad.move(lean)
			var to: Rect2 = app.pad.focus.rect
			if lean.y == 0 and (to.end.y < one.rect.position.y or to.position.y > one.rect.end.y): wrong.append([one.rect, lean])
			if lean.y < 0 and to == one.rect and one.has("place"): wrong.append([one.rect, lean])
			if lean.y > 0 and to == one.rect and one.rect.end.y < foot - 90.0: wrong.append([one.rect, lean])
	app.pad.focus = keep
	expect(wrong.is_empty(), "%s: the cross goes where it points %s" % [label, wrong])
## The cursor goes to a cell step by step.
func lead(view: BattleView, cell: Vector2i) -> bool:
	for i in 14:
		if view.hover == cell: return true
		var to := Hex.to_world(cell) - Hex.to_world(view.hover)
		var lean := Vector3(to.x, 0, to.y).rotated(Vector3.UP, -deg_to_rad(view.stage.orbit_target))
		var push := Vector2(lean.x, lean.z).normalized()
		await axis(JOY_AXIS_LEFT_X, push.x)
		await axis(JOY_AXIS_LEFT_Y, push.y)
		await axis(JOY_AXIS_LEFT_X, 0.0)
		await axis(JOY_AXIS_LEFT_Y, 0.0)
	return view.hover == cell

func prompt_profiles() -> void:
	var old: int = app.pad.wish
	var language := Words.language
	var faces := [["A", "B", "X", "Y"], ["Cross", "Circle", "Square", "Triangle"], ["Cross", "Circle", "Square", "Triangle"], ["B", "A", "Y", "X"], ["A", "B", "X", "Y"], ["A", "B", "X", "Y"]]
	var shoulders := [["LB", "RB", "LT", "RT"], ["L1", "R1", "L2", "R2"], ["L1", "R1", "L2", "R2"], ["L", "R", "ZL", "ZR"], ["L1", "R1", "L2", "R2"], ["LB", "RB", "LT", "RT"]]
	Pad.on = true
	for model in range(1, 7):
		app.pad.rename(model)
		Words.talk("en")
		expect(["a", "b", "x", "y"].map(Glyph.label) == faces[model - 1], "face buttons for profile %d" % model)
		expect(["lb", "rb", "lt", "rt"].map(Glyph.label) == shoulders[model - 1], "shoulders for profile %d" % model)
		for lang in ["cs", "en"]:
			Words.talk(lang)
			expect(Glyph.label("a") in Words.by(Words.LESSONS[0][0][1]), "tutorial confirms with current button")
			expect(Glyph.label("view") in Words.by(Words.LESSONS[0][4][1]), "tutorial uses current end-turn button")
			expect(Glyph.label("rt") in Words.by(Words.DRILLS.bang[1]), "training uses current trigger")
			expect(Glyph.label("lb") in Words.by(Words.CREW.hint), "crew help uses current bumper")
			var texts: Array = [Words.CREW.hint, Words.NET.hint, Words.NET.address_about]
			for group in Words.LESSONS:
				for lesson in group: texts.append(lesson[1])
			for drill in Words.DRILLS.values(): texts.append_array([drill[1], drill[2]])
			for help in Words.HELP: texts.append(help[1])
			for controller in [true, false]:
				Pad.on = controller
				expect(texts.all(func(text): return not "[pad:" in Words.by(text)), "all help and tutorial text resolves for both input methods")
			Pad.on = true
	Words.talk(language)
	Pad.on = false
	app.pad.rename(old)

func run() -> void:
	for slot in [Saved.MATCH, Saved.MISSION]: Saved.drop(slot)
	if Campaign.exists(): DirAccess.remove_absolute(Campaign.SAVE)
	Pad.only = OURS
	app = load("res://game/main.tscn").instantiate()
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	root.add_child(app)
	app.settings.pad = int(OS.get_environment("BRAND"))
	app.pad.rename(app.settings.pad)
	app.settings.taught = Defs.CARDS.map(func(_i): return false)
	app.settings.drivers = [-1, -1, -2, -2]
	app.settings.drilled = []
	expect(Pad.sony("Sony DualSense Wireless Controller") == 1 and Pad.sony("PS4 Controller") == 1 and Pad.sony("Xbox Series X Controller") == 0 and Pad.sony("") == 0, "the names of gamepads are told apart")
	expect(Pad.written("PS4 Controller") == ["SHARE", "OPTIONS"] and Pad.written("DualSense Wireless Controller") == [], "and what is written on their little buttons")
	expect(Pad.detect("Wireless Controller", {"vendor_id": 0x054c, "product_id": 0x0ce6}) == Pad.SENSE, "DualSense by USB ID")
	expect(Pad.detect("PS4 Controller") == Pad.DS4 and Pad.detect("Nintendo Switch Pro Controller") == Pad.SWITCH and Pad.detect("Steam Deck") == Pad.DECK, "distinct hardware layouts")
	expect(Pad.detect("USB Gamepad") == Pad.GENERIC and Pad.detect("Xbox Series X Controller") == Pad.XBOX, "PC and Xbox layouts")
	prompt_profiles()
	var menu := await next(null, MenuScreen)
	expect(not Pad.on, "nobody has touched a gamepad yet")
	await key(KEY_DOWN)
	expect(Pad.keys and not Pad.on and Pad.chosen is Chip, "the arrows of a keyboard lead over the menu")
	var first := Pad.chosen
	await key(KEY_DOWN)
	expect(Pad.chosen is Chip and Pad.chosen != first and Pad.chosen.glow > 0.0 and first.glow < 1.0, "and only the chosen button is filled")
	await tap(DOWN)
	expect(not Pad.keys and Pad.on and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN, "the first press wakes it and hides the mouse")
	await shot("menu")
	await reachable("menu")
	for part in PARTS if OS.get_environment("PART") == "" else [OS.get_environment("PART")]: await call(part)
	var move := InputEventMouseMotion.new()
	move.device = OURS
	move.position = Vector2(400, 400); move.global_position = move.position; move.relative = Vector2(30, 0)
	Input.parse_input_event(move)
	for i in 3: await process_frame
	expect(not Pad.on and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the mouse takes over at once")
	print("PAD PLAY ", "PASS" if bad == 0 else "FAILED")
	quit(bad)

func pages() -> void:
	var menu: Node = app.scene
	expect(await walk(named(Words.MENU.help)), "to the settings"); await tap(A); await rest(0.2)
	expect(app.overlay != null, "they open")
	await shot("settings")
	await reachable("settings")
	expect(await walk(func(f): return is_same(f.get("key"), app.overlay.output)), "to the music output")
	await tap(RIGHT)
	expect(app.settings.output == 1 and Sfx.me.mode == 1, "binaural music is selected")
	await shot("headphones")
	await tap(LEFT)
	expect(app.settings.output == 0 and Sfx.me.mode == 0, "back to stereo")
	expect(await walk(func(f): return f.get("key") is Slider), "to a slider")
	var slider: Slider = app.pad.focus.key
	var much := slider.value
	await tap(LEFT)
	expect(slider.value < much, "left takes away"); await tap(RIGHT)
	expect(await walk(named(Words.PAUSE.tabs[4])), "to the graphics"); await tap(A); await rest(0.2)
	expect(app.graphics != null, "they open"); await shot("graphics"); await reachable("graphics")
	await tap(B); expect(app.graphics == null and app.overlay != null, "one back")
	await tap(JOY_BUTTON_RIGHT_SHOULDER); await rest(0.1); expect(app.overlay.open == "keys", "a bumper turns the page"); await shot("keys"); await reachable("keys")
	await tap(JOY_BUTTON_RIGHT_SHOULDER); await rest(0.1); expect(app.overlay.open == "pad", "and the next one"); await shot("pad"); await reachable("pad")
	expect(await walk(func(f): return is_same(f.get("key"), app.overlay.ends)), "to the way a turn ends")
	await tap(RIGHT); expect(app.settings.twice and Pad.twice, "two presses instead of holding")
	expect(await walk(func(f): return is_same(f.get("key"), app.overlay.sliders.swift)), "to the speed of the camera")
	await tap(RIGHT); expect(Pad.swift > 1.0, "faster")
	expect(await walk(func(f): return is_same(f.get("key"), app.overlay.anew)), "to the reset")
	await tap(A); expect(not Pad.twice and is_equal_approx(Pad.swift, 1.0) and is_equal_approx(app.overlay.sliders.swift.value, 1.0), "everything as at first")
	expect(await walk(named(Words.PAUSE.layout)), "to the outline of the gamepad"); await tap(A); await rest(0.2)
	expect(app.graphics is PadScreen, "it opens"); await shot("outline")
	await button(JOY_BUTTON_X, true); await rest(0.1); expect(app.graphics.held("x") and not app.graphics.held("y"), "what is held lights up"); await shot("outline_x"); await button(JOY_BUTTON_X, false)
	await tap(A); expect(app.graphics is PadScreen, "trying the buttons does not leave the page")
	await tap(B); expect(app.graphics == null and app.overlay != null, "only the one for back"); await tap(B); await rest(0.1)
	expect(app.overlay == null, "and one more")
	expect(await walk(named(Words.MENU.net)), "to the network"); await tap(A)
	var net := await next(menu, NetScreen)
	await reachable("network")
	expect(await walk(func(f): return not f.has("key")), "to the address"); await tap(A)
	expect(net.typing, "the digits appear")
	for one in ["1", "0", "."]: expect(await walk(named(one)), "to " + one); await tap(A)
	expect(net.field.text == "10.", "an address is written: " + net.field.text)
	await shot("network")
	await tap(B); expect(not net.typing, "back closes only the digits"); await tap(B)
	menu = await next(net, MenuScreen)
	await tap(DOWN)
	expect(await walk(named(Words.MENU.campaign)), "to the campaign"); await tap(A)
	var story := await next(menu, StoryScreen)
	await shot("story")
	var line: int = story.index
	await tap(A); await tap(A); expect(story.index == line + 1, "one line further"); await tap(B)
	var map := await next(story, CampaignScreen)
	await rest(0.3); await shot("campaign"); await reachable("campaign")
	await tap(B); menu = await next(map, MenuScreen)
	expect(await walk(named(Words.MENU.play)), "to a match"); await tap(A)
	var pick := await next(menu, PickScreen)
	await rest(0.2); await shot("pick"); await reachable("pick")
	var flag: int = pick.flags[0]
	expect(await walk(func(f): return is_same(f.get("key"), pick.signs[0])), "to the faction"); await shot("dial"); await tap(JOY_BUTTON_RIGHT_SHOULDER)
	expect(pick.flags[0] != flag, "the bumper turns it"); await tap(JOY_BUTTON_LEFT_SHOULDER); expect(pick.flags[0] == flag, "and back")
	expect(await walk(func(f): return f.rect == pick.spot(2)), "to the third game"); await tap(A)
	var crew := await next(pick, CrewScreen)
	await rest(0.2); await reachable("crew")
	if crew.local_steps():
		await tap(MENU); await rest(0.15)
		expect(crew.player_step == 0, "first human configures their own crew")
	var who: String = crew.crews[0][1].kind
	var face: Rect2 = crew.targets()[3].rect
	expect(await walk(func(f): return f.rect == face), "to the second animal"); await rest(0.1); expect(crew.line.contains(Words.NAMES[who]), "and reads about it"); await shot("crew"); await tap(JOY_BUTTON_RIGHT_SHOULDER)
	expect(crew.crews[0][1].kind != who, "the bumper changes it"); await tap(JOY_BUTTON_LEFT_SHOULDER); expect(crew.crews[0][1].kind == who, "and back")
	await tap(MENU)
	if crew.local_steps():
		expect(app.scene == crew and crew.player_step == 1, "first confirmation does not start the match")
		await rest(0.8)      # a press right after the first one is taken for a double click
		await tap(MENU)
	var view := await next(crew, BattleView)
	await calm(view); await shot("lesson")
	await tap(MENU); await rest(0.2); expect(app.overlay != null and view.paused, "the menu button pauses"); await shot("pause"); await tap(MENU); expect(app.overlay == null, "and goes on")
	app.show_menu(); await next(view, MenuScreen)

func fight() -> void:
	# A floor where every shove has a known end.
	var old: Node = app.scene
	var battle := LevelGen.match_for_two(7, 1, 0)
	for cell in battle.cells: battle.cells[cell] = {"t": "sand", "flow": -1}
	battle.crate = {}
	for unit in battle.units:
		if not unit.is_charger(): unit.pos = {0: {"crab": Vector2i(-2, 1), "shrimp": Vector2i(-3, 3), "lobster": Vector2i(-1, 3)}, 1: {"crab": Vector2i(3, -3), "shrimp": Vector2i(1, -1), "lobster": Vector2i(1, 0)}}[unit.team][unit.kind]
	var spare: int = battle.loose.values()[0]
	battle.loose = {Vector2i(-1, 2): spare}
	battle.fury_full = 7
	app.swap_scene(func(): return app.open_board(battle, [-1, -1]))
	var view: BattleView = await next(old, BattleView)
	await calm(view); await rest(1.0)
	expect(view.hover == view.selected.pos, "the cursor starts on whoever plays")
	while view.selected.kind != "crab": await tap(JOY_BUTTON_RIGHT_SHOULDER)
	expect(view.hover == view.selected.pos, "the bumper leads the cursor along")
	var crab := view.selected
	var prey: Borg = battle.team(1).filter(func(u): return u.kind == "shrimp")[0]
	var there := Vector2i(0, 0)
	expect(await lead(view, there), "the stick leads the cursor to a cell")
	expect(view.plan.get("t") == "move" and view.preview != null, "and a walk is planned"); await shot("walk")
	var points := view.selected.points()
	await tap(A); await calm(view)
	expect(view.battle.by_id(crab.id).pos == there, "A walks there")
	await tap(B); await rest(0.1)
	expect(view.battle.by_id(crab.id).pos == Vector2i(-2, 1) and view.selected.points() == points and view.hover == view.selected.pos, "B takes it back, the cursor too")
	await lead(view, there); await tap(A); await calm(view)
	await tap(JOY_BUTTON_X)
	expect(view.armed == "base" and view.battle.at(view.hover) != null and view.battle.at(view.hover).team == 1, "X takes the first attack and finds a rival"); await shot("armed")
	var first := view.hover
	await tap(JOY_BUTTON_X); expect(view.hover != first and view.battle.at(view.hover) != null, "once more, the next one")
	await tap(B); expect(view.armed == "", "B puts it away")
	expect(await lead(view, prey.pos), "to the victim"); await tap(A)
	expect(not view.aim.is_empty(), "the crab asks which way")
	var turns := {}
	for lean in [LEFT, RIGHT, UP, DOWN]: await tap(lean); turns[view.plan.turn] = lean
	expect(turns.size() == 2, "the cross picks the side"); await shot("aim")
	var life := prey.hp
	await tap(A); await calm(view)
	expect(view.battle.by_id(prey.id).hp < life, "and A shoves")
	expect(view.hover == view.selected.pos and view.selected.id != crab.id, "the cursor is on the next one")
	var orbit := view.stage.orbit_target
	await axis(JOY_AXIS_RIGHT_X, 1.0); await rest(0.3); await axis(JOY_AXIS_RIGHT_X, 0.0)
	expect(view.stage.orbit_target > orbit + 10, "the right stick turns the camera")
	await axis(JOY_AXIS_RIGHT_Y, -1.0); await rest(0.6); await axis(JOY_AXIS_RIGHT_Y, 0.0)
	expect(view.stage.distance_target < view.stage.wide * 0.7, "and comes closer"); await shot("close")
	await tap(JOY_BUTTON_RIGHT_STICK); expect(is_equal_approx(view.stage.distance_target, view.stage.wide), "pressed it shows the whole board")
	await tap(VIEW); expect(view.battle.side == 0, "a mere tap does not end the turn")
	# What was held before does not count: only a new press on the board ends a turn, and B always stops it.
	await tap(MENU); await rest(0.1); await button(VIEW, true); await tap(MENU); await rest(1.0)
	expect(app.overlay == null and view.battle.side == 0, "a button held since the pause does not end the turn"); await button(VIEW, false)
	await button(VIEW, true); await rest(0.2); await tap(B); await rest(0.9)
	expect(view.battle.side == 0 and view.hud.holding == 0.0, "B stops the end of the turn, even while it is still held"); await button(VIEW, false)
	# Let go and pressed again between two frames is a new press, and another gamepad does not inherit what this one holds.
	app.pad.press("view", true); await rest(0.4); app.pad.press("view", false); app.pad.press("view", true); await rest(0.35)
	expect(view.battle.side == 0, "holding starts anew with every press"); app.pad.press("view", false)
	var mine := Pad.hand
	app.pad.axes[JOY_AXIS_LEFT_X] = 1.0; app.pad.take(mine + 1); expect(app.pad.way() == Vector2.ZERO, "another gamepad starts with nothing pressed"); app.pad.take(mine)
	await button(VIEW, true); await rest(0.25)
	expect(view.facts.has("end_turn") and view.hud.holding > 0.0, "held, it first shows what the end will bring"); await shot("hold", 0.0)
	await rest(0.7); await button(VIEW, false)
	expect(view.battle.side == 1, "and then the turn ends"); await calm(view); await rest(0.3)
	expect(view.hover == view.selected.pos and view.selected.team == 1, "the other player has the cursor")
	# Two presses, for those who cannot hold; B takes the first one back.
	Pad.twice = true
	await tap(VIEW); expect(view.battle.side == 1 and view.hud.sure > 0.0, "the first of two presses only asks")
	await tap(B); expect(view.hud.sure == 0.0, "B takes it back"); await tap(VIEW); expect(view.battle.side == 1, "so it asks again")
	await tap(VIEW); expect(view.battle.side == 0, "and the second one ends the turn"); await calm(view); await rest(0.3)
	Pad.twice = false
	# Whoever is done is passed over.
	var team := view.battle.team(0)
	var tired: Borg = team[(team.find(view.selected) + 1) % team.size()]
	var kept := [tired.acted, tired.steps]
	tired.acted = true; tired.steps = 0
	if not view.ready_for_more(tired) and view.battle.swappable(tired) == 0:
		expect(view.beside(1) != tired and view.beside(-1) != tired, "the bumpers pass over whoever is done")
	else: expect(false, "somebody is done")
	tired.acted = kept[0]; tired.steps = kept[1]
	await tap(JOY_BUTTON_RIGHT_SHOULDER)
	expect("select" in Pad.felt and "hit" in Pad.felt, "hits can be felt: %s" % [Pad.felt])
	# An empty battery in the middle of a match.
	Input.joy_connection_changed.emit(Pad.hand + 1, false); expect(app.overlay == null, "somebody else's gamepad may go")
	Input.joy_connection_changed.emit(Pad.hand, false); await rest(0.2)
	expect(app.overlay is PauseScreen and app.overlay.lost and view.paused and not Pad.on, "without the gamepad the match waits"); await shot("lost")
	Input.joy_connection_changed.emit(Pad.hand, true); await rest(0.1); expect(not app.overlay.lost, "it is back")
	await tap(MENU); await rest(0.2); expect(app.overlay == null and Pad.on, "and the match goes on")
	# Over the edge to the toys.
	var seen := false
	for lean in [UP, RIGHT, LEFT]:
		for i in 14: await tap(lean); if app.pad.board.toy != null: break
		seen = seen or app.pad.board.toy != null
		if app.pad.board.toy != null: break
	expect(seen, "from the edge the cursor reaches for a toy"); await shot("toy")
	var poked := []
	view.toys.poked.connect(func(t): poked.append(t))
	await tap(A); expect(not poked.is_empty(), "and pokes it")
	await tap(B); expect(app.pad.board.toy == null and view.battle.cells.has(view.hover), "and comes back")
	await axis(JOY_AXIS_TRIGGER_RIGHT, 1.0); expect(view.armed == "" and view.hud.about("bang"), "the trigger explains a tantrum that is not ready"); await shot("bang"); await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0); await rest(0.1)
	expect(view.watched.size() == view.battle.foes(view.battle.side).size(), "the left trigger shows the reach of the rivals"); await shot("threat")
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0); await rest(0.1)
	expect(view.watched.is_empty(), "only while it is held")
	app.show_menu(); await next(view, MenuScreen)

func exercise() -> void:
	var menu: Node = app.scene
	expect(await walk(named(Words.DRILL.menu)), "to the training"); await tap(A)
	var list := await next(menu, DrillsScreen)
	await rest(0.2); await reachable("training"); await tap(MENU)
	var view: BattleView = await next(list, BattleView)
	await rest(1.0); await shot("drill")
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0); await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	expect(view.guide.state == "watch", "the teacher shows it")
	var late := Time.get_ticks_msec() + 40000
	while view.guide.state == "watch" and Time.get_ticks_msec() < late: await process_frame
	for command in Drills.commands(0):
		await calm(view)
		await lead(view, command.to if command.t == "move" else command.at)
		await tap(A)
		if not view.aim.is_empty(): await tap(A)
	await calm(view)
	expect(view.guide.state == "won", "done with the gamepad"); await shot("won")
	await tap(A); view = await next(view, BattleView)
	expect(view.drill == 1, "A goes to the next one")

## The first exercise straight from the menu ends with two ways on; both have a button.
func first() -> void:
	for wanted in [X, A]:
		var old: Node = app.scene
		app.show_drill(0, true)
		var view: BattleView = await next(old, BattleView)
		await rest(0.6)
		for command in Drills.commands(0):
			await calm(view)
			view.issue(command)
		await calm(view)
		expect(view.guide.state == "won" and view.guide.more.visible and view.guide.more.pad == "x", "won, and the second way has a button too"); await shot("first_won")
		var prologue_seen := "prologue" in Campaign.restore().heard
		await tap(wanted)
		if wanted == X:
			view = await next(view, BattleView)
			expect(view.drill == 1, "X goes to the next exercise")
		else:
			await next(view, CampaignScreen if prologue_seen else StoryScreen)
	app.show_menu(); await next(app.scene, MenuScreen)
