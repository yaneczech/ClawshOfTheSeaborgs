extends SceneTree
## Run with --headless. Verify every generated asset and real stream transitions.
var failures := 0

func expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)

func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")

func run() -> void:
	var sound := Sfx.new()
	root.add_child(sound)
	print("Speaker mode ", AudioServer.get_speaker_mode(), " via ", AudioServer.get_driver_name())
	if not Sfx.cinema(): await check_pan(sound)
	var counts := Sfx.VARIANTS.duplicate()
	for kind in Defs.BORGS.keys() + Defs.EARNED.keys(): counts["walk_" + kind] = 4
	for key in counts:
		for i in counts[key]:
			var label: String = key + str(i)
			expect(Sfx.stream(label) != null, label)
		var prev := ""
		for i in 50:
			var now := sound.variant(key)
			expect(now != prev and Sfx.stream(now) != null, key + " rotation")
			prev = now
	for key in ["danger","target","ready","found","joined","left","unlock","shield","equip","crunch","tunnel","emerge"]:
		expect(Sfx.stream(key) != null, key)
	for key in Sfx.AGAIN:
		var stereo := Sfx.stream(key) as AudioStreamOggVorbis
		var phones := Sfx.stream("phones_" + key) as AudioStreamOggVorbis
		expect(phones != null and stereo != null and absf(phones.get_length() - stereo.get_length()) < 0.001, key)
		Sfx.tune(key)
		await create_timer(0.75).timeout
		expect(sound.music.stream == stereo and sound.music.playing, key + " front")
		expect(sound.sea.playing and sound.sea.stream == Sfx.stream(("sea_" + Sfx.WATER.get(key.trim_prefix("music_"), key.trim_prefix("music_")))), key + " ambience")
		sound.music.seek(8.0)
		await create_timer(0.12).timeout
		var sea_pos := sound.sea.get_playback_position()
		var bed_id: String = ("sea_" + Sfx.WATER.get(key.trim_prefix("music_"), key.trim_prefix("music_")))
		var binaural_bed := Sfx.stream("phones_" + bed_id) as AudioStreamOggVorbis
		expect(binaural_bed != null and absf(binaural_bed.get_length() - sound.sea.stream.get_length()) < 0.001, key + " matching binaural ambience length")
		Sfx.output(1)
		await create_timer(0.32).timeout
		expect(sound.sea.stream == binaural_bed and sound.sea.mix_target == AudioStreamPlayer.MIX_TARGET_STEREO, key + " binaural ambience")
		expect(absf(sound.sea.get_playback_position() - sea_pos) < 0.6, key + " ambience resumes without restart")
		expect(sound.music.stream == phones and sound.music.get_playback_position() > 7.9, key + " resume")
		expect(phones.loop and is_equal_approx(phones.loop_offset, Sfx.AGAIN[key]), key + " offset")
		sound.music.seek(phones.get_length() - 0.12)
		await create_timer(0.5).timeout
		var at := sound.music.get_playback_position()
		print(key, " after loop ", at)
		expect(sound.music.playing and absf(at - phones.loop_offset) < 0.8, key + " loop")
		Sfx.output(2)
		await create_timer(0.32).timeout
		expect(sound.music.stream == stereo and sound.music.mix_target == AudioStreamPlayer.MIX_TARGET_STEREO and sound.music.bus == "Hudba", key + " cinema keeps unfiltered front stereo")
		expect(sound.hall.playing == Sfx.cinema(), key + " cinema reflections only on multichannel output")
		expect(sound.sea.stream == Sfx.stream(bed_id), key + " cinema returns to original ambience")
		if Sfx.cinema():
			expect(sound.hall.stream == stereo and sound.hall.mix_target == AudioStreamPlayer.MIX_TARGET_SURROUND and sound.hall.bus == "Sál", key + " surround reflections")
			expect(absf(sound.hall.get_playback_position() - sound.music.get_playback_position()) < 0.1, key + " reflections synchronized")
			expect(absf(sound.hall.volume_db - sound.music.volume_db - Sfx.HALL_DB) < 0.5, key + " quiet room level")
		Sfx.output(0)
		await create_timer(0.32).timeout
		expect(not sound.hall.playing, key + " reflections stop in stereo")
	Sfx.output(1)
	await create_timer(0.03).timeout
	Sfx.output(0)
	await create_timer(0.4).timeout
	expect(sound.music.stream == Sfx.stream(sound.song), "rapid output switch leaves stereo music")
	expect(sound.sea.stream == Sfx.stream(sound.song.replace("music_", "sea_")), "rapid output switch leaves stereo ambience")
	sound.queue_free()
	await create_timer(0.35).timeout
	print("AUDIO ", "PASS" if failures == 0 else "FAIL")
	quit(failures)

# Capture only the positional bus. Screen left must stay left at either limit
# of the orbit, without changing the level or dragging a central hit sideways.
func check_pan(sound: Sfx) -> void:
	var stage := Stage.new()
	root.add_child(stage)
	var bus := AudioServer.get_bus_index("Kolem")
	var cap := AudioEffectCapture.new()
	cap.buffer_length = 1.0
	AudioServer.add_bus_effect(bus, cap)
	# A newly selected PulseAudio sink can still be waking up when the test starts.
	# Warm the positional bus before comparing the same cue in three directions.
	await create_timer(0.25).timeout
	Sfx.play("snip", 0.0, -5.0, 1.0, Vector3.ZERO)
	await create_timer(0.6).timeout
	for voice in sound.placed: voice.stop()
	cap.clear_buffer()
	for angle in [0, 60, -60]:
		stage.look_from(Vector3.ZERO, 24.0, 52.0, angle, true)
		await create_timer(0.1).timeout
		var reference := 0.0
		for side in [0, -1, 1]:
			cap.clear_buffer()
			Sfx.play("snip", 0.0, -5.0, 1.0, stage.camera.global_basis.x * (5.0 * side))
			await create_timer(0.4).timeout
			var total := Vector2.ZERO
			for v in cap.get_buffer(cap.get_frames_available()): total += v * v
			var balance := linear_to_db(sqrt(maxf(total.x, 0.000001) / maxf(total.y, 0.000001)))
			var level := total.x + total.y
			if side == 0: reference = level
			expect(level > 0.01 and absf(level - reference) < 0.2 * reference, "even gain %.4f vs %.4f, yaw %s" % [level, reference, angle])
			expect(absf(balance + 4.0 * side) < 0.8, "balance %.1f dB at yaw %s, side %s" % [balance,angle,side])
			for voice in sound.placed: voice.stop()
			await create_timer(0.1).timeout
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	stage.queue_free()
