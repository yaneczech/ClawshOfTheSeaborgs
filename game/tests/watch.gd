extends SceneTree
## Lets computers play a mode or a mission on the real board and compares the picture with the rules after every action.
## MODE=last SEATS=4 SEED=3 PACE=0.3 DIR=/out [MISSION=boss] Godot --path . -s res://game/tests/watch.gd
var bad := 0
var out := OS.get_environment("DIR")
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1
func shot(label: String) -> void:
	if out == "": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/w_%s_%s.jpg" % [out, label_of(), label], 0.88)
func label_of() -> String: return OS.get_environment("MISSION") + OS.get_environment("MODE") + OS.get_environment("SEATS")
func run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	root.add_child(Sfx.new())
	var portraits := Portraits.new()
	root.add_child(portraits)
	await portraits.build()
	var number := int(OS.get_environment("SEED"))
	seed(number)
	var rng := RandomNumberGenerator.new(); rng.seed = number
	var setup := {}
	if OS.has_environment("MISSION"): setup = load("res://game/core/campaign.gd").new().trial(OS.get_environment("MISSION"), number)
	else:
		var mode := OS.get_environment("MODE")
		var plan: Dictionary = Defs.MODES[mode]
		var crews := []
		for who in int(OS.get_environment("SEATS")) if OS.has_environment("SEATS") else plan.seats: crews.append(LevelGen.random_crew(rng, plan.crew, plan.get("spares", 0)))
		setup = {"mode": mode, "seed": 700 + number, "crews": crews, "biome": Defs.BIOMES.keys()[number % Defs.BIOMES.size()]}
	var view := BattleView.new()
	root.add_child(view)
	view.pace = float(OS.get_environment("PACE")) if OS.has_environment("PACE") else 0.3
	view.auto = view.pace < 0.9
	view.setup(LevelGen.make(setup), number, setup.crews.map(func(_c): return 1))
	var late := Time.get_ticks_msec() + 200000
	var drawn := 0; var said := 0; var aimed := 0; var frame := 0; var last_round := 0
	var ended := [false]
	var pulse := Time.get_ticks_msec(); var beat := 0
	var same := 0; var last := {}; var since := Time.get_ticks_msec()
	view.finished.connect(func(_b): ended[0] = true)
	if OS.has_environment("DRAW"):      # nobody wins
		view.battle.winner = Battle.DRAW
		view.conclude()
	while not ended[0] and Time.get_ticks_msec() < late:
		await process_frame
		frame += 1
		if OS.has_environment("PULSE") and Time.get_ticks_msec() > pulse + 4000:
			print("PULSE %d s, frame %d, %d ms per frame, can draw %s, round %d, %s" % [Time.get_ticks_msec() / 1000, frame, (Time.get_ticks_msec() - pulse) / maxi(1, frame - beat), DisplayServer.window_can_draw(), view.battle.round_no, view.playing.get("type")])
			pulse = Time.get_ticks_msec(); beat = frame
		# The same event for 1500 frames: something is waited for that never comes. Few frames in a long time: a covered window.
		same = same + 1 if is_same(view.playing, last) else 0
		if same == 0: since = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - since > 12000:
			print("SLOW  %d frames in 12 s, visible %s, busy %s, thinking %s, paused %s, after %s" % [same, DisplayServer.window_can_draw(), view.busy, view.thinking, view.paused, view.playing.get("type")])
			since = Time.get_ticks_msec()
		last = view.playing
		if same == 1500:
			expect(false, "stuck in round %d, side %d, thinking %s, busy %s, scale %s, after %s" % [view.battle.round_no, view.battle.side, view.thinking, view.busy, Engine.time_scale, view.playing])
			break
		if view.battle.round_no != last_round and not view.busy or frame == 100: last_round = view.battle.round_no; shot("round%d" % last_round)
		if drawn < 7 and view.hud.comics.any(func(c): return c.age > 0.22 and c.age < 0.6) and frame % 5 == 0: drawn += 1; shot("comic%d" % drawn)
		if said < 7 and view.hud.speeches.any(func(c): return c.age > 0.4 and c.age < 0.9) and frame % 5 == 0: said += 1; shot("speech%d" % said)
		if aimed < 2 and not view.intent.is_empty() and frame % 7 == 0: aimed += 1; shot("aim%d" % aimed)
	shot("end")
	expect(ended[0], "the match ends (round %d, winner %d, score %s)" % [view.battle.round_no, view.battle.winner, view.battle.score])
	expect(view.drift == 0, "the picture never differs from the rules (%d times)" % view.drift)
	print("WATCH %s %s" % [label_of(), "PASS" if bad == 0 else "FAILED"])
	quit(bad)
