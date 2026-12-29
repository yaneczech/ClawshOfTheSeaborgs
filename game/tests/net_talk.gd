extends SceneTree
## Two running games: friends talk to each other from the first meeting to the match, and somebody who does nothing does not hold up the rest.
## ROLE=host or ROLE=guest, the same SEABORGS_PORT for both; see net_talk.sh.
var bad := 0
var app: Node
var out := OS.get_environment("DIR")
var role := OS.get_environment("ROLE")
var recruit := OS.get_environment("BOSS") == "1"
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", role, " ", what)
	if not ok: bad += 1
func rest(seconds: float) -> void: await create_timer(seconds, true, false, true).timeout
func shot(label: String) -> void:
	if out == "": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, role, label], 0.9)
func until(test: Callable, what: String, seconds := 40.0) -> void:
	var late := Time.get_ticks_msec() + seconds * 1000
	while Time.get_ticks_msec() < late:
		if test.call():
			print("ok    ", role, " ", what)
			return
		await process_frame
	print("FAIL  ", role, " ", what)
	print("NET TALK %s FAILED" % role)
	OS.kill(OS.get_process_id())
func at(type: Variant) -> bool: return is_instance_valid(app.scene) and is_instance_of(app.scene, type) and not app.swapping and app.curtain.color.a <= 0.0
func said(line: String) -> bool: return app.chat.lines.any(func(l): return l.line == line)
func key(code: Key, letter := 0) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = letter if down else 0
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
func button(code: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = code
		event.pressed = down
		Input.parse_input_event(event)
		await rest(0.12)
func view() -> BattleView: return app.battle_view
func mine() -> bool: return view() != null and not app.swapping and not view().busy and not view().away()

func run() -> void:
	app = load("res://game/main.tscn").instantiate()
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	root.add_child(app)
	if OS.get_environment("LARGE") == "1": BattleHud.large = true
	await until(func(): return at(MenuScreen), "menu")
	expect(not app.chat.visible, "nobody to talk to in the menu")
	if recruit:
		if role == "host": app.giant_cheat = true
		else: app.settings.giant_unlocked = true
	app.scene.net.emit()
	await until(func(): return at(NetScreen), "the page about the network")
	if role == "host": await host()
	else: await guest()
	print("NET TALK %s %s" % [role, "PASS" if bad == 0 else "FAILED"])
	quit(bad)

func host() -> void:
	app.scene.create.pressed.emit()
	await until(func(): return app.link != null, "open")
	await rest(0.2)
	if app.link.count == 0: expect(not app.chat.visible, "nobody to talk to alone")
	var was: int = app.settings.clock
	app.scene.timer.stepped.emit(1)
	expect(app.settings.clock == (was + 1) % 4 and app.scene.clock == app.settings.clock, "the limit can be changed")
	app.scene.timer.stepped.emit(-1)
	await shot("1alone")
	await until(func(): return app.link.count == 1 and app.chat.visible, "the friend comes and can be talked to")
	await until(func(): return said("Ahoj krabe"), "their words arrive")
	expect(app.chat.unread == 1 and app.chat.name_of(app.chat.lines[-1].who) == Words.NET.friend % 1, "and wait to be read")
	await rest(0.3); await shot("2toast")
	await key(KEY_T)
	expect(app.chat.open and app.chat.unread == 0 and Chat.writing, "T opens the list")
	await rest(0.1)
	for letter in "Nazdar!": await key(KEY_NONE, letter.unicode_at(0))
	expect(app.chat.field.text == "Nazdar!", "what is typed goes there: " + app.chat.field.text)
	app.chat.faces[4].pressed.emit()
	expect(app.chat.field.text.ends_with(String.chr(Link.EMOJI + 4)), "a picture goes into the sentence")
	await rest(0.1); await shot("2typing")
	await key(KEY_ENTER)
	expect(app.chat.field.text == "" and app.chat.open and at(NetScreen), "Enter sends it and presses nothing else")
	await until(func(): return app.chat.lines.size() >= 6, "a flood comes")
	await rest(1.0)
	expect(app.chat.lines.filter(func(l): return l.who == 1).size() <= 8, "but only a part of it: %d" % app.chat.lines.size())
	expect(app.chat.faces[8].tooltip_text == Words.CHAT.faces[8], "the crab claw has a readable label")
	expect(app.chat.faces.size() == Link.FACES and app.chat.faces[-1].position.y == app.chat.faces[10].position.y, "twenty emoji fill two rows")
	for face in app.chat.faces:
		expect(face.position.x + face.size.x <= app.chat.sheet.size.x - 16 + 0.01 and face.tooltip_text != "", "each emoji fits and is named")
	app.chat.older.pressed.emit()
	expect(app.chat.back == 1, "older messages are accessible by a visible control")
	app.chat.newer.pressed.emit()
	expect(app.chat.back == 0, "newer messages return to the bottom")
	app.chat.close_chip.pressed.emit()
	expect(not app.chat.open and at(NetScreen), "visible close button closes only chat")
	await key(KEY_T)
	await rest(0.1)
	expect(app.chat.open and app.chat.send.disabled, "empty messages cannot be sent")
	await shot("3list")
	await key(KEY_ESCAPE)
	expect(not app.chat.open and at(NetScreen), "Escape closes only the list")
	app.scene.pick.pressed.emit()
	await until(func(): return at(PickScreen), "which game")
	await rest(0.5)
	app.scene.chosen.emit(2)
	await until(func(): return at(CrewScreen), "crews")
	if recruit:
		expect(not app.scene.giant_allowed, "temporary local unlock is unavailable in the network roster")
		await until(func(): return app.scene.crews[1].any(func(one): return one.kind == "giant"), "the earned guest giant arrives at the host")
	await rest(1.5); await shot("4crew")
	app.scene.fight.emit()
	await until(func(): return at(BattleView) and mine(), "my turn")
	if recruit: expect(view().battle.team(1).size() == 2 and view().battle.team(1).any(func(u): return u.kind == "giant"), "the host has the correct two-creature guest team")
	expect(view().limit == 90.0 and view().left > 80.0 and not view().clock_shown(), "there is time enough, so no clock")
	view().left = 31.0
	await until(func(): return view().clock_shown(), "near the end the clock shows up", 5.0)
	await shot("5clock")
	view().left = 12.0
	await rest(3.5); await shot("6hurry")
	app.show_pause()
	await rest(0.3); await shot("7pause")
	app.close_pause()
	await until(func(): return view().battle.side == 1, "the turn ends by itself", 15.0)
	expect(view().dozing, "and somebody seems to be asleep")
	await until(func(): return mine(), "my turn again", 60.0)
	expect(view().left <= 20.0 and view().clock_shown(), "so there is less time")
	var at_left := view().left
	await rest(0.5)
	view().stir()
	expect(view().left > at_left and view().left > 80.0 and not view().dozing, "until they touch something")
	# Letters typed into the chat must not play.
	var before := view().battle.checksum()
	await key(KEY_T)
	expect(app.chat.open, "T opens the list over the board")
	await rest(0.1)
	for letter in "1za ": await key(KEY_NONE if letter == " " else KEY_A, letter.unicode_at(0))
	await rest(0.2); await shot("8open")
	await key(KEY_ENTER)
	expect(not app.chat.open and view().battle.checksum() == before and view().armed == "" and said("1za"), "the board does not listen meanwhile")
	await button(JOY_BUTTON_LEFT_STICK)
	expect(app.chat.open and Pad.on, "the left stick opens it too")
	await rest(0.4); await shot("9pad")
	await button(JOY_BUTTON_A)
	expect(not app.chat.open and app.chat.lines[-1].line == Words.CHAT.quick[0], "and says the first phrase: " + app.chat.lines[-1].line)
	await button(JOY_BUTTON_LEFT_STICK)
	await button(JOY_BUTTON_B)
	expect(not app.chat.open and view().battle.checksum() == before, "B closes it")
	await until(func(): return said(new_emoji()), "the four new emoji arrive together")
	await rest(3.0)

func new_emoji() -> String:
	var result := ""
	for i in range(Link.FACES - 4, Link.FACES): result += String.chr(Link.EMOJI + i)
	return result

func guest() -> void:
	app.scene.field.text = "127.0.0.1:%d" % Link.PORT
	await until(func():
		if app.link == null and at(NetScreen): app.scene.go()
		return app.link != null and app.link.me > 0 and app.link.count > 0, "let in")
	await rest(0.5)
	expect(app.chat.visible, "there is somebody to talk to")
	app.chat.utter({"text": "Ahoj  \nkrabe"})
	await until(func(): return said("Nazdar!" + String.chr(Link.EMOJI + 4)), "the answer")
	await rest(0.3); await shot("1answer")
	# Around the limit at this end, as a changed game might do it.
	for i in 12: app.link.tell({"t": "say", "text": "Tohle je zpráva číslo %d a je schválně trochu delší" % i})
	app.link.tell({"t": "say", "text": 7})
	app.link.tell({"t": "say", "quick": 99})
	app.link.tell({"t": "clock", "turn": 5, "left": 3})
	var sent := 0
	for i in 12: if app.chat.utter({"quick": 1}): sent += 1
	expect(sent <= 6, "nobody says more than anybody can read: %d" % sent)
	if recruit:
		await until(func(): return at(CrewScreen), "guest sees the roster")
		var page: CrewScreen = app.scene
		expect(page.giant_allowed, "permanent campaign reward is available online")
		var mine: int = page.owners.find(page.me)
		page.crews[mine] = LevelGen.usual(["spiny", "crab", "shrimp"])
		page.turn(mine, 0, "kind", 1)
	await until(func(): return at(BattleView), "the board opens", 60.0)
	if recruit: expect(view().battle.team(1).size() == 2 and view().battle.team(1).any(func(u): return u.kind == "giant"), "the guest plays the same giant team")
	expect(view().limit == 90.0, "with the same limit")
	await until(func(): return view().clock_shown() and view().left <= 30.0, "their clock is seen here", 30.0)
	await shot("2theirs")
	await until(func(): return mine(), "my turn", 40.0)
	await rest(0.5)
	expect(app.chat.utter({"quick": 5}), "a word over the board")
	await rest(0.4); await shot("3board")
	await rest(2.0)
	app.chat.toggle()
	app.chat.faces[8].pressed.emit()
	expect(app.chat.lines[-1].line == String.chr(Link.EMOJI + 8), "a picture alone goes at once")
	await rest(0.4); await shot("3face")
	expect(app.chat.utter({"text": new_emoji()}), "the four new emoji can be sent together")
	view().end_turn()
	await until(func(): return said("1za") and said(Words.CHAT.quick[0]), "they still talk", 60.0)
	await rest(0.3); await shot("4toasts")
