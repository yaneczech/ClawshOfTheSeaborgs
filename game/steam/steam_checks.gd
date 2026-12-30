extends RefCounted
## A local diagnostic for an exported Steam build. No client or AppID needed.

const INPUT_METHODS := [
	"steamInitEx", "inputInit", "getDigitalActionOrigins", "getAnalogActionOrigins",
	"getGlyphPNGForActionOrigin", "getStringForActionOrigin", "getControllerForGamepadIndex",
	"getActionSetHandle", "getDigitalActionHandle", "getAnalogActionHandle",
	"getConnectedControllers", "getCurrentActionSet", "activateActionSet",
	"getDigitalActionData", "getAnalogActionData", "runFrame", "triggerVibration",
	"getInputTypeForHandle", "setLEDColor",
	"steamShutdown", "inputShutdown"
]

static func check(exported := false) -> bool:
	if not Engine.has_singleton("Steam"):
		printerr("STEAM INSTALLATION FAIL: GodotSteam singleton not loaded")
		return false
	var api = Engine.get_singleton("Steam")
	var missing := []
	for method in INPUT_METHODS:
		if not api.has_method(method): missing.append(method)
	var safe := int(ProjectSettings.get_setting("steam/initialization/app_data/app_id")) == 0
	safe = safe and not bool(ProjectSettings.get_setting("steam/initialization/processes/initialize_on_startup"))
	safe = safe and not Pad.steam.initialized and not Pad.steam.started
	var features_ok := not exported or OS.has_feature("steam")
	var missing_assets := assets_missing()
	var ok := missing.is_empty() and api.has_signal("overlay_toggled") and safe and features_ok and missing_assets.is_empty()
	print("GodotSteam ", api.get_godotsteam_version(), ", SDK loaded and app ID absent")
	print("STEAM ASSETS ", "PASS" if missing_assets.is_empty() else "FAIL", " missing=", missing_assets)
	print("STEAM INSTALLATION ", "PASS" if ok else "FAIL", " missing=", missing, " safe=", safe, " steam_feature=", OS.has_feature("steam"))
	return ok

## These resources are loaded by name; the export dependency scan alone
## cannot detect that a newly defined module is missing from a release.
static func assets_missing() -> Array[String]:
	var missing: Array[String] = []
	var models := Defs.BORGS.keys() + Defs.MODULES.keys() + Defs.SUPPLIES + Defs.EARNED.keys() + Portraits.FLOORS.values()
	for label in models:
		var path := "res://game/assets/models/%s.glb" % label
		if not ResourceLoader.exists(path, "PackedScene"): missing.append(path)
	var sounds := Sfx.GAIN.keys() + Sfx.VARIANTS.keys()
	for kind in Defs.BORGS.keys() + Defs.EARNED.keys(): sounds.append("walk_" + kind)
	for label in sounds:
		if label == "step": continue
		var variants: int = 4 if label.begins_with("walk_") else Sfx.VARIANTS.get(label, 0)
		for index in maxi(1, variants):
			var name: String = label + str(index) if variants > 0 else label
			var path := "res://game/assets/audio/%s.wav" % name
			if not ResourceLoader.exists(path) and not missing.has(path): missing.append(path)
	for song in Sfx.AGAIN:
		var bed: String = song.replace("music_", "sea_")
		for name in [song, "phones_" + song, bed, "phones_" + bed]:
			var path := "res://game/assets/audio/%s.ogg" % name
			if not ResourceLoader.exists(path): missing.append(path)
	if not ResourceLoader.exists("res://game/assets/audio/ambience.wav"):
		missing.append("res://game/assets/audio/ambience.wav")
	return missing
