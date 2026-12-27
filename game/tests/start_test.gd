extends SceneTree
## The first seconds and the sound: every picture has its pass, sounds with a place find their way, and frozen time does not hold them back.
## godot --headless --path . -s res://game/tests/start_test.gd

var bad := 0
func expect(ok: bool, what: String) -> void:
	if ok: print("ok ", what)
	else: bad += 1; print("FAIL ", what)

func _initialize() -> void: run.call_deferred()

func run() -> void:
	for tongue in ["cs", "en"]:
		Words.speak(tongue)
		var kinds: Array = Portraits.FACES.keys() + Defs.MODULES.keys() + Defs.SUPPLIES + Portraits.FLOORS.keys() + Toy.KINDS.map(func(k): return "toy_" + k)
		expect(kinds.all(func(k): return Splash.title(Splash.kind_of(k)) != "" and Splash.line_of(Splash.kind_of(k)) != ""), "%s: a name and a remark for each of %d" % [tongue, kinds.size()])
		var known := kinds.map(func(k): return Splash.kind_of(k)) + ["any"]
		expect(Words.LOADING.lines.keys().all(func(k): return k in known), tongue + ": no remark for somebody who is never there")
	Words.speak("cs")
	expect(Splash.title("giant") == "???" and Splash.title("toy") == "???", "what is to be discovered stays secret")
	var sfx := Sfx.new()
	root.add_child(sfx)
	Sfx.play("hit", 0.0, 0.0, 1.0, Vector3(4, 0, 0))
	expect(sfx.players[0].playing and not sfx.placed[0].playing, "without a board it plays from the front")
	var stage := Stage.new()
	root.add_child(stage)
	await process_frame
	expect(root.get_audio_listener_3d() == stage.ears, "somebody listens at the edge of the board")
	var right := stage.ears.global_basis.x
	expect(right.dot(stage.camera.global_basis.x) > 0.95, "right is right on the screen as well")
	Sfx.play("hit", 0.0, 0.0, 1.0, Vector3(4, 0, 0))
	expect(sfx.placed[0].global_position == Vector3(4, 0, 0), "a sound has its place")
	await physics_frame
	Engine.time_scale = 0.04
	await create_timer(0.12, true, false, true).timeout
	expect(sfx.placed[0].has_stream_playback() and sfx.placed[0].get_playback_position() > 0.0, "a blow is heard although time stands still")
	Engine.time_scale = 1.0
	print("START PASS" if bad == 0 else "START FAILED: %d" % bad)
	quit(bad)
