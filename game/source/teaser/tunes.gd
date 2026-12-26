extends SceneTree
## Songs as plain numbers for build.py: Godot --headless --path . -s res://game/source/teaser/tunes.gd -- <folder> music_boss music_menu

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for song in args.slice(1):
		var stream: AudioStreamOggVorbis = load("res://game/assets/audio/%s.ogg" % song)
		stream.loop = false
		var player := stream.instantiate_playback()
		player.start()
		var out := FileAccess.open(args[0] + "/" + song + ".raw", FileAccess.WRITE)
		for i in ceili(stream.get_length()): out.store_buffer(player.mix_audio(1.0, int(AudioServer.get_mix_rate())).to_byte_array())
		print("%s %d Hz %.1f s" % [song, AudioServer.get_mix_rate(), stream.get_length()])
	quit()
