extends SceneTree
## Requires installed GodotSteam but never initializes Steam or needs an AppID.
const Checks := preload("res://game/steam/steam_checks.gd")
func _initialize():
	OS.set_environment("SEABORGS_TEST", "1")
	Pad.steam.start()
	quit(0 if Checks.check() else 1)
