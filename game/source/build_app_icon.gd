extends SceneTree
## The picture of the application from source/logo/ikona.svg, which build_logo.py draws: the claw of the logo alone.
## Godot --headless --path . -s res://game/source/build_app_icon.gd      (writes assets/app_icon.png and docs/web/ikona.png)

func _initialize() -> void:
	var picture := Image.new()
	picture.load_svg_from_string(FileAccess.get_file_as_string("res://game/source/logo/ikona.svg"), 2.0)
	picture.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	picture.save_png("res://game/assets/app_icon.png")
	picture.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	picture.save_png("res://docs/web/ikona.png")
	quit()
