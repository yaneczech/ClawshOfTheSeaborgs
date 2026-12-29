extends SceneTree
## Two running games: the guest is cut off and comes back, leaves and comes back, and then the host goes away and opens the match again.
## ROLE=host or ROLE=guest, the same SEABORGS_PORT for both; see net_back.sh.
var bad := 0
var app: Node
var out := OS.get_environment("DIR")
var role := OS.get_environment("ROLE")
var rng := RandomNumberGenerator.new()
var calm := true             # nobody hits anybody until the host has been away, so that the match lasts that long
var far := OS.has_environment("FAKE_EOS")      # over the made-up internet instead of the home network
## The code goes from the host to the guests by a file, as it would by a message.
func note() -> String: return OS.get_environment("FAKE_EOS").path_join("code.txt")
func found() -> bool: return not far or FileAccess.file_exists(note())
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
## Without this nothing that follows makes sense.
func give_up(what: String) -> void:
	expect(false, what)
	print("NET BACK %s FAILED" % role)
	OS.kill(OS.get_process_id())
func rest(seconds: float) -> void: await create_timer(seconds).timeout
func shot(label: String) -> void:
	if out == "": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, role, label], 0.9)
func until(test: Callable, what: String, seconds := 60.0) -> bool:
	var late := Time.get_ticks_msec() + seconds * 1000
	while Time.get_ticks_msec() < late:
		if test.call(): return true
		await process_frame
	give_up(what)
	return false
func at(type: Variant) -> bool: return is_instance_valid(app) and is_instance_valid(app.scene) and is_instance_of(app.scene, type) and not app.swapping and app.curtain.color.a <= 0.0
func start() -> void:
	if far: preload("res://game/tests/eos_fake.gd").plug()
	app = load("res://game/main.tscn").instantiate()
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	root.add_child(app)
	app.settings.tempo = 1.0
	app.WAIT = 600000
	await until(func(): return at(MenuScreen), "menu")
	app.scene.net.emit()
	await until(func(): return at(NetScreen), "the page about the network")

## Plays its own turns until the test says so.
func play(test: Callable, what: String) -> void:
	var late := Time.get_ticks_msec() + 100000
	while Time.get_ticks_msec() < late:
		await process_frame
		if is_instance_valid(app) and app.troubles + (app.scene.trouble if at(NetScreen) else "") != "": give_up(what + ", but there is trouble: " + app.scene.trouble)
		if calm and at(DuelScreen): give_up(what + ", but the match is over")
		if test.call(): return
		var view: BattleView = app.battle_view if is_instance_valid(app) else null
		if view == null: continue
		view.auto = true
		view.pace = 0.15
		if app.swapping or view.busy or view.over or view.away(): continue
		var c: Dictionary = Brain.think(view.battle, rng, 1.0)
		if calm and c.t == "attack": c = {"t": "end"}
		if not view.issue(c): expect(false, "the board accepts %s" % c.t)
	give_up(what)

func here() -> BattleView: return app.battle_view if is_instance_valid(app) else null
func mine(view: BattleView) -> bool: return view != null and not view.busy and not view.over and not view.away()

func run() -> void:
	rng.seed = 11
	app = null
	Saved.drop(Saved.TABLE)
	await start()
	app.forget_seat()
	if role == "host": await host()
	else: await guest()
	Saved.drop(Saved.TABLE)
	app.forget_seat()
	print("NET BACK %s %s" % [role, "PASS" if bad == 0 else "FAILED"])
	quit(bad)

func host() -> void:
	await open_up()
	await until(func(): return app.link != null and app.link.count == 1, "the friend comes")
	app.scene.pick.pressed.emit()
	await until(func(): return at(PickScreen), "the host picks")
	app.scene.chosen.emit(1)
	await until(func(): return at(BattleView), "the board opens")
	# Cut off.
	await play(func(): return here() != null and here().missing.has(1), "the host notices that somebody is missing")
	expect(here().owners[1] == 1 and here().brains[1] == -1, "and keeps the seat")
	await play(func(): return here() != null and here().missing.is_empty(), "they come back")
	expect(app.link.count == 1, "there is one friend, not two")
	# Left on purpose.
	await play(func(): return here() != null and here().brains[1] >= 0, "a goodbye calls the computer at once")
	await play(func(): return here() != null and here().owners[1] == 1 and here().brains[1] == -1, "the seat is given back")
	# The host goes away in the middle, as if the game crashed, and starts again.
	var from := here().battle.round_no
	await play(func(): return here() != null and here().battle.round_no > from and here().link.inbox.is_empty() and here().battle.side == 1, "their turn")
	var there := here().battle.checksum()
	var old: Node = app
	app = null
	old.queue_free()
	await rest(2.0)
	await start()
	expect(app.scene.kept != "" and app.scene.again.visible, "the match can be opened again: " + app.scene.kept)
	await rest(0.4); await shot("1reopen")
	app.scene.again.pressed.emit()
	await until(func(): return at(BattleView) or here() != null and here().missing.is_empty(), "the board is back")
	expect(here().battle.checksum() == there or here().missing.is_empty(), "as it was")
	await rest(0.2)
	if not here().missing.is_empty(): await shot("2waiting")
	else: print("ok    host the friend was faster than the camera")
	await play(func(): return here() != null and here().missing.is_empty(), "the friend finds the way")
	calm = false
	await play(func(): return here() == null or here().over, "the match ends")
	if here() != null: print("SUM ", here().battle.checksum()); expect(here().drift == 0, "the picture agrees")
	await until(func(): return at(DuelScreen), "result")
	expect(Saved.read(Saved.TABLE).is_empty(), "a finished match does not wait any more")
	await rest(3.0)
	app.scene.again.emit()
	await until(func(): return at(BattleView), "a rematch")
	expect(here().owners == [0, 1], "with the same two")
	await rest(4.0)

func guest() -> void:
	await until(found, "the host is there")
	app.scene.field.text = address()
	await until(func():
		if app.link == null and at(NetScreen): app.scene.go()
		return app.link != null and app.link.me > 0, "let in")
	await until(func(): return at(BattleView), "the board opens")
	# One step of an own turn, so that there is something to take back after the return.
	await until(func():
		if here() != null: here().pace = 0.15; here().auto = true
		return mine(here()), "my turn")
	var unit: Borg = here().battle.team(1)[0]
	var step: Vector2i = here().battle.reachable(unit).keys().filter(func(c): return c != unit.pos)[0]
	expect(here().issue({"t": "move", "id": unit.id, "to": step}), "a step")
	await until(func(): return mine(here()), "it is played")
	await rest(0.5)
	var there := here().battle.checksum()
	app.link.peers[0].wire.cut()
	var board := here().get_instance_id()
	await until(func(): return app.recall > 0, "it calls back by itself")
	await until(func(): return at(BattleView) and here().get_instance_id() != board and mine(here()), "and is back on the board")
	expect(here().battle.checksum() == there and here().history.size() == 1, "the same board and the step can still be taken back")
	here().undo()
	await rest(0.5)
	expect(app.link != null and here().history.is_empty(), "both take it back")
	var from := here().battle.round_no
	await play(func(): return mine(here()) and here().battle.round_no > from, "one more round")
	# Goodbye and back again.
	app.show_pause(); await rest(0.2); await shot("2pause")
	app.overlay.leave.emit()
	await until(func(): return at(MenuScreen), "the menu")
	await rest(3.0)
	app.scene.net.emit()
	await until(func(): return at(NetScreen), "the page about the network")
	expect(app.scene.home.visible, "it offers the way back")
	await rest(0.4); await shot("3choice")
	app.scene.home.pressed.emit()
	await until(func(): return at(BattleView), "back in the match")
	expect(here().owners == [0, 1] and here().brains == [-1, -1], "with my own crew")
	await play(func(): return here() == null, "the host goes away")
	await until(func(): return at(NetScreen), "waiting for the host")
	await rest(0.6); await shot("4lost")
	expect(app.scene.returning, "it keeps calling")
	await until(func(): return at(BattleView), "the host is back")
	calm = false
	await play(func(): return here() == null or here().over, "the match ends")
	if here() != null: print("SUM ", here().battle.checksum()); expect(here().drift == 0, "the picture agrees")
	await until(func(): return at(DuelScreen), "result")
	await until(func(): return at(BattleView), "a rematch")
