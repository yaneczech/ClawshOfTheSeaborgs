extends SceneTree
## The reach of the rivals on demand, in the real app: over a rival, over its card, with the key and with the gamepad.
## DIR=/out Godot --path . -s res://game/tests/threat_play.gd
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
	if out == "" or DisplayServer.get_name() == "headless": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(out + "/" + name + ".png")

func hold(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	await wait(0.15)
func mouse(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * at
	event.relative = Vector2(3, 0)
	Input.parse_input_event(event)

func run() -> void:
	app = load("res://game/main.tscn").instantiate()
	root.add_child(app)
	await app.swapped
	if OS.has_environment("LANG_TO"):
		app.settings.language = OS.get_environment("LANG_TO")
		app.speak()
	app.settings.taught = app.settings.taught.map(func(_t): return true)
	app.settings.drivers = [-1, -1, -2, -2]
	app.card = 2; app.game = 2; app.first = 0; app.biome = OS.get_environment("BIOME") if OS.has_environment("BIOME") else "reef"
	app.crews.match = [[{"kind": "crab", "module": "hammer"}, {"kind": "lobster", "module": "battery"}, {"kind": "shrimp", "module": "saw"}], LevelGen.usual(Defs.TEAM)]
	app.show_match()
	await app.swapped
	await wait(2.6)
	var view: BattleView = app.battle_view
	var rival: Borg = view.battle.team(1)[0]
	expect(view.watched.is_empty(), "nothing is drawn unasked")
	shot("none")
	mouse(view.stage.camera.unproject_position(view.ground(rival.pos) + Vector3(0, 0.3, 0)))
	await wait(0.08)
	expect(view.watched.is_empty(), "not while the mouse only passes over")
	await wait(0.5)
	expect(view.watched == [rival.id] and view.terrain.lines.layer("threat").visible, "the rival under the mouse shows its reach")
	shot("one")
	expect(not view.hud.notes.is_empty() and view.hud.hidden_by(view.hud.notes[0]) < 10.0, "the note about it hides no crustacean")
	var before: int = app.settings.outlined
	for i in 30:      # a busy computer needs longer
		await wait(0.2)
		if app.settings.outlined > before or not view.hud.explains: break
	expect(app.settings.outlined == before + (1 if view.hud.explains else 0), "an explanation that could be read is counted")
	BattleHud.told = BattleHud.OFTEN
	view.hud.explains = false
	view.hud.telling = 0.0
	await wait(0.2)
	expect(not view.hud.explains, "and after a few times it is left out")
	BattleHud.told = 0
	mouse(view.stage.camera.unproject_position(view.ground(Vector2i(0, 0))))
	await wait(0.2)
	expect(view.watched.is_empty() and not view.terrain.lines.layer("threat").visible, "and hides it at once")
	await hold(KEY_V, true)
	expect(view.watched.size() == view.battle.foes(0).size(), "the key shows all of them")
	shot("all")
	await hold(KEY_V, false)
	expect(view.watched.is_empty(), "only while it is held")
	var place: Rect2 = view.hud.cards.filter(func(card): return card[1].id == rival.id)[0][0]
	expect(view.hud.on_card(place.get_center()) == rival and view.hud.on_card(Vector2(900, 500)) == null, "its card stands for it")      # the HUD asks the real mouse, which nobody moves here
	mouse(Vector2(700, 5))
	var took := Time.get_ticks_usec()
	for i in 20: for unit in view.battle.foes(0): view.battle.threat(unit)
	print("      all rivals take %.1f ms" % ((Time.get_ticks_usec() - took) / 20000.0))
	app.show_pause()
	app.overlay.open = "keys"
	app.overlay.queue_redraw()
	await wait(0.5)
	shot("pause")
	print("THREAT PLAY ", "PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)
