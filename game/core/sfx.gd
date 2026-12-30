class_name Sfx
extends Node
## Tiny sound bank: Sfx.play("hit"). Silently ignores missing files.

## Songs are played whole. The end of each file already holds its own beginning under the last ringing, so the next round goes on from here (seconds).
const AGAIN := {"music_menu": 3.900, "music_reef": 1.600, "music_vents": 4.400, "music_garden": 1.450, "music_wreck": 6.100, "music_mud": 4.570, "music_boss": 1.750}

## Event trims in dB. The shorter cues need more gain than a sustained burst.
const GAIN := {
	"boom": -2, "brace": 0, "bubble": -4, "bump": -1, "burrow": -3, "burst": -6, "buzz": -2,
	"chain": -4, "chainsaw": -6, "clang": -1, "clap": -4, "click": -9, "cock": 1,
	"crate": -3, "current": -1, "danger": 8, "emerge": -2, "equip": -4, "erupt": -4,
	"fall": -2, "flee": -2, "found": 6, "harpoon": -2, "hit": 2, "hover": -4,
	"hug": -4, "ignite": -3, "joined": 7, "kick": 1, "left": 7, "lob": -6,
	"bass": -4, "catapult": -1, "cheer": -3, "lose": -3, "lunge": 0, "magnet": -1, "motor": 3, "pinch": 1, "plunger": -3, "pop": -5, "powerdown": -5, "press": 1, "propeller": -3,
	"punch": -4, "ready": 6, "reward": -5, "roll": -3, "scrape": -1, "select": -9,
	"shadow": 1, "shield": 4, "skewer": -2, "slap": 2, "slash": -4, "slurp": -3, "snap": -5, "snapclaw": -5,
	"snip": -1, "spit": 3, "splash": -2, "squeak": -4, "steam": -5, "step": 6,
	"stuck": -3, "suck": -2, "target": 4, "tear": -3, "thud": -2, "tow": -6, "tunnel": -3,
	"turn": -6, "ult": -3, "undo": -4, "unlock": 7, "whoosh": -6, "win": -4,
}

# Offset measured loudness differences between the front and binaural renders.
# Per-song trim: the same mixer position gives about -14.8 LUFS before game gain.
const MUSIC_TRIM := {
	"music_boss": [0.11, 0.10], "music_garden": [0.05, 0.05], "music_menu": [0.09, 0.09],
	"music_reef": [0.09, 0.08], "music_vents": [0.09, 0.10], "music_wreck": [0.11, 0.11], "music_mud": [0.03, 0.03]
}
const WATER := {"mud": "wreck"}      # floors that sound like another one
const SEA_TRIM := {"boss": 0.01, "garden": 0.20, "menu": 0.11, "reef": 0.26, "vents": 0.04, "wreck": 0.06}
const BED_DB := {"boss": -13.0, "garden": -15.5, "menu": -15.0, "reef": -17.0, "vents": -14.0, "wreck": -14.0}
const ASIDE := -17.0          # how loud effects have to be to push the music back
const PANNING := 1.35
const HALL_DB := -7.0        # quiet reflections under the unchanged front stereo
const PLACED := -3.0          # allow for a hit, armour and debris sounding together

static var me: Sfx
var players: Array[AudioStreamPlayer] = []
var placed: Array[AudioStreamPlayer3D] = []      # for sounds with a place on the board: left, right, and behind in a home cinema
var bank := {}
var music := AudioStreamPlayer.new()
var hall := AudioStreamPlayer.new()
var ambience := AudioStreamPlayer.new()
var sea := AudioStreamPlayer.new()
var detail := AudioStreamPlayer.new()
var mode := 0
var song := ""
var song_db := -4.0
var ambience_db := -18.5
var fade: Tween
var wash: Tween
var aside: AudioEffectCompressor      # effects push the music back with it
var hushed: Tween
var small_in := 6.0
var distant_in := 26.0
var dice := RandomNumberGenerator.new()
var last := {}
const VARIANTS := {"hit": 5, "tear": 4, "snap": 3, "bump": 4, "clang": 4, "bubble": 3, "boom": 3, "click": 2, "motor": 5, "groan": 3, "fizz": 4, "catapult": 3, "propeller": 3}
var next := 0
var next_placed := 0
const NOWHERE := Vector3.INF

func _enter_tree() -> void:
	me = self
	# "Kolem" and "Moře" are for what plays from more sides than the front.
	for pair in [["Hudba", "Master"], ["Zvuky", "Master"], ["Kolem", "Zvuky"], ["Moře", "Zvuky"], ["Sál", "Hudba"]]:
		if AudioServer.get_bus_index(pair[0]) >= 0: continue
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, pair[0])
		AudioServer.set_bus_send(AudioServer.bus_count - 1, pair[1])
		if not cinema() or pair[1] == "Master" or pair[0] == "Sál": continue
		# The engine sends all of it to the subwoofer too, and receivers add 10 dB there. So the lows go down by as much.
		var lows := AudioEffectEQ6.new()
		lows.set_band_gain_db(0, -10.0)      # 32 Hz
		lows.set_band_gain_db(1, -9.0)       # 100 Hz
		AudioServer.add_bus_effect(AudioServer.bus_count - 1, lows)
	# Home cinema keeps the dry music entirely in the two front channels. Only
	# quiet, band-limited room reflections go to the surround mix (including LFE).
	var hall_bus := AudioServer.get_bus_index("Sál")
	if AudioServer.get_bus_effect_count(hall_bus) == 0:
		var high_pass := AudioEffectHighPassFilter.new()
		high_pass.cutoff_hz = 180.0
		high_pass.db = AudioEffectFilter.FILTER_24DB
		high_pass.resonance = 0.7
		AudioServer.add_bus_effect(hall_bus, high_pass)
		var low_pass := AudioEffectLowPassFilter.new()
		low_pass.cutoff_hz = 7800.0
		low_pass.resonance = 0.7
		AudioServer.add_bus_effect(hall_bus, low_pass)
		var reflections := AudioEffectDelay.new()
		reflections.dry = 0.0
		reflections.tap1_delay_ms = 31.0
		reflections.tap1_level_db = -4.0
		reflections.tap1_pan = -0.55
		reflections.tap2_delay_ms = 49.0
		reflections.tap2_level_db = -7.0
		reflections.tap2_pan = 0.55
		reflections.feedback_active = false
		AudioServer.add_bus_effect(hall_bus, reflections)
	var band := AudioServer.get_bus_index("Hudba")
	if AudioServer.get_bus_effect_count(band) == 0:
		# A big blow pushes the music aside for a moment.
		aside = AudioEffectCompressor.new()
		aside.sidechain = "Zvuky"
		aside.threshold = ASIDE
		aside.ratio = 2.0
		aside.attack_us = 8000.0
		aside.release_ms = 310.0
		AudioServer.add_bus_effect(band, aside)
		var lid := AudioEffectHardLimiter.new()      # several bangs at once must not crackle
		lid.ceiling_db = -1.5
		AudioServer.add_bus_effect(0, lid)
	else: aside = AudioServer.get_bus_effect(band, 0) as AudioEffectCompressor
	for i in 16:
		var p := AudioStreamPlayer.new()
		p.bus = "Zvuky"
		add_child(p)
		players.append(p)
		var there := AudioStreamPlayer3D.new()
		there.bus = "Kolem"
		# Only the direction counts. How loud everything is stays with GAIN, wherever the camera is.
		there.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		there.attenuation_filter_cutoff_hz = 20500.0
		there.panning_strength = PANNING
		there.max_db = 6.0
		add_child(there)
		placed.append(there)
	music.bus = "Hudba"
	ambience.bus = "Moře"
	ambience.mix_target = AudioStreamPlayer.MIX_TARGET_SURROUND      # the sea is on all sides; the music plays from the front
	add_child(music)
	hall.bus = "Sál"
	hall.mix_target = AudioStreamPlayer.MIX_TARGET_SURROUND
	add_child(hall)
	add_child(ambience)
	for layer in [sea, detail]:
		layer.bus = "Moře"
		layer.mix_target = AudioStreamPlayer.MIX_TARGET_SURROUND
		add_child(layer)
	dice.randomize()

## More than two speakers. The computer says how many there are, when the game starts.
static func cinema() -> bool: return AudioServer.get_speaker_mode() != AudioServer.SPEAKER_MODE_STEREO

func _exit_tree() -> void:
	if me == self:
		me = null

static func stream(label: String) -> AudioStream:
	if me == null: return null
	if not me.bank.has(label):
		var path := "res://game/assets/audio/%s.%s" % [label, "ogg" if label.begins_with("music_") or label.begins_with("phones_") or label.begins_with("sea_") else "wav"]
		me.bank[label] = load(path) if ResourceLoader.exists(path) else null
	return me.bank[label]

## `at` is where on the board it happens; without it the sound comes from the front, as everything of the interface does.
static func play(label: String, vary := 0.08, volume := 0.0, pitch := 1.0, at := NOWHERE) -> void:
	if me == null: return
	var s := stream(me.variant(label))
	if s == null: return
	if label.begins_with("walk_"): label = "step"
	if at != NOWHERE and me.get_viewport().get_audio_listener_3d() != null:
		var there := me.placed[me.next_placed]
		me.next_placed = (me.next_placed + 1) % me.placed.size()
		there.stream = s
		there.volume_db = volume + GAIN.get(label, 0) + PLACED
		there.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
		there.global_position = at
		there.play()
		return
	var p := me.players[me.next]
	me.next = (me.next + 1) % me.players.size()
	p.stream = s
	p.volume_db = volume + GAIN.get(label, 0)
	p.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	p.play()

## Two songs at once are a mess: while somebody plays their own, the soundtrack stays far behind the effects.
static func hush(seconds: float) -> void:
	if me == null or me.aside == null: return
	if me.hushed != null: me.hushed.kill()
	me.aside.threshold = -40.0
	me.hushed = me.create_tween()
	me.hushed.tween_property(me.aside, "threshold", ASIDE, 0.6).set_delay(seconds)

func variant(label: String) -> String:
	var count: int = 4 if label.begins_with("walk_") else VARIANTS.get(label, 1)
	if count < 2: return label
	var pick := dice.randi_range(0, count - 1)
	if last.has(label): pick = (int(last[label]) + dice.randi_range(1, count - 1)) % count
	last[label] = pick
	return label + str(pick)

# 0 = front stereo, 1 = pre-rendered IEM binaural, 2 = front stereo with surround reflections.
static func output(which: int) -> void:
	if me == null or me.mode == which: return
	me.mode = which
	var spread := AudioStreamPlayer.MIX_TARGET_STEREO if which == 1 else AudioStreamPlayer.MIX_TARGET_SURROUND
	for layer in [me.ambience, me.sea, me.detail]: layer.mix_target = spread
	me.ambience.volume_db = me.ambience_db - (5.0 if cinema() and which != 1 else 0.0)
	if me.song != "":
		me.change_track(true)
		me.change_water(me.song.trim_prefix("music_"), true)

static func tune(label: String, volume := -4.0) -> void:
	if me == null or label == me.song: return
	me.song = label
	me.song_db = volume
	me.change_track(false)
	me.change_water(label.trim_prefix("music_"))

func change_track(same: bool) -> void:
	if fade != null: fade.kill()
	var track := stream(("phones_" if mode == 1 else "") + song) as AudioStreamOggVorbis
	if track == null: track = stream(song) as AudioStreamOggVorbis
	if track == null: return
	track.loop = true
	track.loop_offset = AGAIN.get(song, 0.0)
	var surround := mode == 2 and cinema()
	# Switching output during a pending song change must not seek the new song.
	var resume := same and music.playing and music.stream in [stream(song), bank.get("phones_" + song)]
	fade = create_tween()
	var out_time := (0.08 if same else 0.5) if music.playing else 0.01
	fade.tween_property(music, "volume_db", -55.0, out_time)
	fade.parallel().tween_property(hall, "volume_db", -55.0, out_time)
	fade.tween_callback(func():
		var at := music.get_playback_position() if resume else 0.0
		hall.stop()
		music.stream = track
		music.play(at)
		if surround:
			hall.stream = track
			hall.play(at))
	var target: float = song_db + MUSIC_TRIM[song][int(mode == 1)]
	var in_time := 0.15 if same else 1.2
	fade.tween_property(music, "volume_db", target, in_time)
	if surround: fade.parallel().tween_property(hall, "volume_db", target + HALL_DB, in_time)

func change_water(place: String, same := false) -> void:
	place = WATER.get(place, place)
	var label := "sea_" + place
	var bed := stream(("phones_" if mode == 1 else "") + label) as AudioStreamOggVorbis
	if bed == null: bed = stream(label) as AudioStreamOggVorbis
	if bed == null: return
	if same and sea.playing and sea.stream == bed and (wash == null or not wash.is_running()): return
	bed.loop = true
	if wash != null: wash.kill()
	var resume := same and sea.playing and sea.stream in [stream(label), bank.get("phones_" + label)]
	wash = create_tween()
	wash.tween_property(sea, "volume_db", -60.0, (0.10 if same else 0.4) if sea.playing else 0.01)
	wash.tween_callback(func():
		var at := sea.get_playback_position() if resume else dice.randf_range(0.0, 55.0)
		sea.stream = bed
		sea.play(at))
	var trim: float = SEA_TRIM.get(place, 0.0) if mode == 1 else 0.0
	wash.tween_property(sea, "volume_db", BED_DB.get(place, -16.0) + trim - (5.0 if cinema() and mode != 1 else 0.0), 0.18 if same else 1.2)
	if not same:
		small_in = dice.randf_range(5.0, 15.0)
		distant_in = dice.randf_range(25.0, 60.0)

func _process(delta: float) -> void:
	if song.is_empty(): return
	small_in -= delta
	distant_in -= delta
	if detail.playing or minf(small_in, distant_in) > 0: return
	var far := distant_in <= 0
	var label := "fizz"
	match song:
		"music_menu": label = "groan" if far else "motor"
		"music_wreck", "music_mud": label = "groan" if far else "chain"
		"music_vents": label = "tunnel" if far else "steam"
		"music_boss": label = "groan" if far else "shadow"
		_: if far: label = "emerge"
	if far: distant_in = dice.randf_range(25.0, 60.0)
	else: small_in = dice.randf_range(5.0, 15.0)
	detail.stream = stream(variant(label))
	detail.pitch_scale = dice.randf_range(0.66, 0.94)
	detail.volume_db = (-14.0 if label in VARIANTS else -24.0) - (5.0 if cinema() and mode != 1 else 0.0)
	detail.play()

static func background(label: String, volume := -18.5) -> void:
	var s := stream(label)
	if s == null or me.ambience.playing: return
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	me.ambience.stream = s
	me.ambience_db = volume
	me.ambience.volume_db = volume - (5.0 if cinema() and me.mode != 1 else 0.0)      # more speakers, the same sea
	me.ambience.play()
