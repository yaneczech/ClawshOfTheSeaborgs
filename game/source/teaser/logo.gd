extends SceneTree
## The logo as a picture for build.py: -s logo.gd -- <out.png>
func _initialize() -> void:
	var picture := Image.new()
	picture.load_svg_from_string(FileAccess.get_file_as_string("res://game/assets/logo.svg"), 2.0)
	picture.save_png(OS.get_cmdline_user_args()[0])
	quit()
