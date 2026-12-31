extends SceneTree
## One of several copies of the whole game that play a match with each other over this computer's own network.
## ROLE=host FRIENDS=1 CARD=2 or ROLE=guest [QUITS=5], the same SEABORGS_PORT for all; see net_play.sh.
var bad := 0
var app: Node
var out := OS.get_environment("DIR")
var role := OS.get_environment("ROLE")
var card := int(OS.get_environment("CARD"))
var far := OS.has_environment("FAKE_EOS")      # over the made-up internet instead of the home network
## The code goes from the host to the guests by a file, as it would by a message.
func note() -> String: return OS.get_environment("FAKE_EOS").path_join("code.txt")
func found() -> bool: return FileAccess.file_exists(note()) if far else not app.scene.scout.found.is_empty()
func address() -> String: return FileAccess.get_file_as_string(note()) if far else "127.0.0.1:%d" % Link.PORT
func open_up() -> void:
	(app.scene.create_far if far else app.scene.create).pressed.emit()
	if not far: return
	await until(func(): return app.link != null and app.link.room.state == Link.OPEN, "the room is open")
	FileAccess.open(note(), FileAccess.WRITE).store_string(Online.show_code(app.link.room.code))
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", role, " ", what)
	if not ok: bad += 1
func rest(seconds: float) -> void: await create_timer(seconds).timeout
func shot(label: String) -> void:
	if out == "": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, role, label], 0.88)
func until(test: Callable, what: String, seconds := 60.0) -> bool:
	var late := Time.get_ticks_msec() + seconds * 1000
	while Time.get_ticks_msec() < late:
		if test.call(): return true
		await process_frame
	expect(false, what)
	return false
func at(type: Variant) -> bool: return is_instance_valid(app.scene) and is_instance_of(app.scene, type) and not app.swapping and app.curtain.color.a <= 0.0
func run() -> void:
	if far: preload("res://game/tests/eos_fake.gd").plug()
	app = load("res://game/main.tscn").instantiate()
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	root.add_child(app)
	app.settings.tempo = 1.0
	app.WAIT = 4000
	await until(func(): return at(MenuScreen), "menu")
	await rest(0.3); await shot("0menu")
	app.scene.net.emit()
	await until(func(): return at(NetScreen), "the page about the network")
	if role == "host":
		await rest(0.3); await shot("1choice")
		await open_up()
		await until(func(): return app.link != null and app.link.count == int(OS.get_environment("FRIENDS")), "friends come")
		await rest(0.3); await shot("2lobby")
		app.scene.pick.pressed.emit()
		await until(func(): return at(PickScreen), "the host picks")
		await rest(1.0)
		app.scene.chosen.emit(card)
		if card >= 2:
			await until(func(): return at(CrewScreen), "crews")
			await rest(2.5)
			app.scene.pick_floor("garden")
			await rest(1.0); await shot("3crew")
			app.scene.fight.emit()
	else:
		var around := await until(func(): return found() or app.link != null, "the host is found nearby", 40.0)
		await shot("1found")
		app.scene.field.text = address()
		# Another host on this computer may have answered; ours may still be starting.
		await until(func():
			if app.link == null and at(NetScreen): app.scene.go()
			return app.link != null and app.link.me > 0, "let in")
		await rest(0.3); await shot("2inside")
		if card >= 2:
			await until(func(): return at(CrewScreen), "the host's table shows up")
			var mine: int = app.scene.owners.find(app.link.me)
			if mine >= 0:
				var was: String = app.scene.crews[mine][0].module
				app.scene.turn(mine, 0, "module", 1)
				var now: String = app.scene.crews[mine][0].module
				var theirs: String = app.scene.crews[0][0].module
				app.scene.turn(0, 0, "module", 1)
				await rest(0.8)
				if at(CrewScreen): expect(app.scene.crews[mine][0].module == now and now != was and app.scene.crews[0][0].module == theirs, "I dress my own and nobody else's")
			await shot("3crew")
	await until(func(): return at(BattleView), "the board opens")
	var view: BattleView = app.battle_view
	view.auto = true
	var number := view.get_instance_id()
	view.pace = 0.15
	var rng := RandomNumberGenerator.new(); rng.seed = OS.get_process_id()
	var late := Time.get_ticks_msec() + 200000; var acts := 0; var shots := 0
	var quits := int(OS.get_environment("QUITS"))
	var told := []
	# What the crews say and the drawings over the board; the friends have to see the same.
	var overhear := func():
		for one in view.hud.speeches + view.hud.comics:
			if one.has("told"): continue
			one.told = true
			told.append(one.get("line", one.get("word")))
	while is_instance_valid(view) and app.link != null and not view.over and Time.get_ticks_msec() < late:
		await process_frame
		if is_instance_valid(view): overhear.call()
		if not is_instance_valid(view) or view.over: break
		if view.remote() and shots < 1 and view.busy and acts > 0:
			shots += 1
			await shot("4theirs")
		if view.busy or view.away(): continue
		var c: Dictionary = Brain.think(view.battle, rng, 1.0)
		if not view.issue(c): expect(false, "the board accepts %s" % c.t)
		acts += 1
		if acts == 1 and c.t == "move":
			while view.busy: await process_frame
			view.undo()
			view.issue(c)
		if quits > 0 and acts >= quits:
			print("QUITS ", role)
			quit(0)
			return
	expect(is_instance_valid(view) and view.over, "the match ends after %d own actions" % acts)
	if is_instance_valid(view):
		expect(view.drift == 0 and acts > 0, "the picture agrees with the rules")
		print("SUM ", view.battle.checksum(), " winner ", view.battle.winner, " round ", view.battle.round_no)
		print("TOLD ", told.size(), " ", told)
	await until(func(): return at(DuelScreen), "result")
	await rest(0.2); await shot("5result")
	if role == "host":
		await rest(1.5)
		app.scene.again.emit()
	await until(func(): return at(BattleView) and app.battle_view.get_instance_id() != number, "a rematch for everybody")
	expect(app.battle_view != null and app.battle_view.battle.side == 1, "the other side starts")
	# The slowest of four games on one computer has to see the board too.
	await rest(5.0 if role == "host" else 1.0)
	if role == "host": app.leave_friends()
	else:
		await until(func(): return at(NetScreen), "the guest is told when the host leaves")
		expect(app.link == null and app.scene.trouble == "closed" and app.scene.seat, "and why, and that there is a way back")
		await shot("6lost")
	await until(func(): return at(MenuScreen if role == "host" else NetScreen), "the way back")
	print("NET PLAY %s %s" % [role, "PASS" if bad == 0 else "FAILED"])
	quit(bad)
