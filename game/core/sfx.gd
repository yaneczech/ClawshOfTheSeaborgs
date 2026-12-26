class_name Sfx
extends Node
## Tiny sound bank: Sfx.play("hit"). Silently ignores missing files.

## Songs are played whole. The end of each file already holds its own beginning under the last ringing, so the next round goes on from here (seconds).
const AGAIN := {"music_menu": 3.900, "music_reef": 1.600, "music_vents": 4.400, "music_garden": 1.450, "music_wreck": 6.100, "music_boss": 1.750}

## Levels, so that nobody shouts over the music: big bangs lie about 17 dB above it, blows 14, tools 10, buttons 6, steps just below.
## In dB for every sound, on top of the volume the caller asks for.
const GAIN := {"boom": -1, "brace": 3, "bubble": -2, "burst": -2, "buzz": -2, "chain": -2, "chainsaw": -6, "click": -10, "cock": 1, "crate": -3, "current": -1, "emerge": -2, "equip": -4, "erupt": -1, "fall": -2, "flee": -2, "harpoon": -2, "hit": 1, "hover": -2, "ignite": -3, "lob": -6, "lose": -2, "magnet": -1, "pop": -5, "powerdown": -3, "punch": -4, "reward": -3, "roll": -3, "scrape": -1, "select": -10, "shadow": 1, "slash": -4, "snap": -5, "snapclaw": -5, "snip": -1, "spit": 3, "splash": -2, "squeak": -4, "steam": -5, "step": 3, "stuck": -3, "tear": -2, "thud": -2, "tunnel": -3, "turn": -5, "ult": -1, "undo": -4, "whoosh": -6, "win": -2}

static var me: Sfx
var players: Array[AudioStreamPlayer] = []
var bank := {}
var music := AudioStreamPlayer.new()
var ambience := AudioStreamPlayer.new()
var next := 0

func _enter_tree() -> void:
	me = self
	for label in ["Hudba", "Zvuky"]:
		if AudioServer.get_bus_index(label) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, label)
	var band := AudioServer.get_bus_index("Hudba")
	if AudioServer.get_bus_effect_count(band) == 0:
		# A big blow pushes the music aside for a moment.
		var aside := AudioEffectCompressor.new()
		aside.sidechain = "Zvuky"
		aside.threshold = -20.0
		aside.ratio = 2.5
		aside.attack_us = 8000.0
		aside.release_ms = 420.0
		AudioServer.add_bus_effect(band, aside)
		var lid := AudioEffectHardLimiter.new()      # several bangs at once must not crackle
		lid.ceiling_db = -0.8
		AudioServer.add_bus_effect(0, lid)
	for i in 16:
		var p := AudioStreamPlayer.new()
		p.bus = "Zvuky"
		add_child(p)
		players.append(p)
	music.bus = "Hudba"
	ambience.bus = "Hudba"
	add_child(music)
	add_child(ambience)

func _exit_tree() -> void:
	if me == self:
		me = null

static func stream(label: String) -> AudioStream:
	if me == null: return null
	if not me.bank.has(label):
		var path := "res://game/assets/audio/%s.%s" % [label, "ogg" if label.begins_with("music_") else "wav"]
		me.bank[label] = load(path) if ResourceLoader.exists(path) else null
	return me.bank[label]

static func play(label: String, vary := 0.08, volume := 0.0, pitch := 1.0) -> void:
	var s := stream(label)
	if s == null: return
	var p := me.players[me.next]
	me.next = (me.next + 1) % me.players.size()
	p.stream = s
	p.volume_db = volume + GAIN.get(label, 0)
	p.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	p.play()

static func tune(label: String, volume := -4.0) -> void:
	var s := stream(label)
	if s == null or (me.music.stream == s and me.music.playing): return
	if s is AudioStreamOggVorbis:
		s.loop = true
		s.loop_offset = AGAIN.get(label, 0.0)
	var tween := me.create_tween()
	tween.tween_property(me.music, "volume_db", -50.0, 0.5 if me.music.playing else 0.01)
	tween.tween_callback(func(): me.music.stream = s; me.music.play())
	tween.tween_property(me.music, "volume_db", volume, 1.2)

static func background(label: String, volume := -14.0) -> void:
	var s := stream(label)
	if s == null or me.ambience.playing: return
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	me.ambience.stream = s
	me.ambience.volume_db = volume
	me.ambience.play()
