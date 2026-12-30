extends SceneTree
## Tests Steam Input behavior without the Steam client or a licensed AppID.
## Replace the mock with a live GodotSteam singleton for hardware acceptance.
var failures := 0

class FakeSteam:
	extends RefCounted
	var connected := [100]
	var assigned := {"Confirm": [1], "Back": [2], "Attack": [3], "Choose": [7], "Up": [8]}
	var held := {"Confirm": true}
	var lean := Vector2(0.2, 0.8)
	var set_active := 0
	var image_path := ""
	var titles := {1: "A", 2: "B", 3: "X", 4: "Right Bumper", 5: "Left Paddle", 7: "Left Stick", 8: "D-pad Up"}
	func getActionSetHandle(_name): return 1
	func getDigitalActionHandle(name): return name
	func getAnalogActionHandle(name): return name
	func getConnectedControllers(): return connected
	func getCurrentActionSet(_handle): return set_active
	func activateActionSet(_handle, action_set): set_active = action_set
	func getDigitalActionOrigins(_handle, _set, action): return assigned.get(action, [])
	func getAnalogActionOrigins(_handle, _set, action): return assigned.get(action, [])
	func getDigitalActionData(_handle, action): return {"active": assigned.has(action), "state": held.get(action, false)}
	func getAnalogActionData(_handle, action): return {"active": action == "Choose", "x": lean.x, "y": lean.y}
	func getStringForActionOrigin(origin): return titles.get(origin, "")
	func getGlyphPNGForActionOrigin(_origin, _size, _style): return image_path
	func getControllerForGamepadIndex(index): return 100 if index == 0 else 0
	func runFrame(_explicit): pass
	func triggerVibration(_handle, _left, _right): pass

class Probe:
	extends Node
	var on := false
	var down := {}
	var axes := {}
	var events := []
	var lost := false
	var allowed_handles := []
	func steam_allowed(handle, _activity): return allowed_handles.is_empty() or handle in allowed_handles
	func pause_for_input(): return false
	func awake(): return true
	func steam_take(): on = true
	func steam_lost(disconnected = true): lost = disconnected; on = false; down = {}; axes = {}
	func press(key, pressed): down[key] = pressed; events.append([key, pressed])

class DummyApp:
	extends Node
	var pad := Pad.new()
	var swapping := false
	var battle_view: Node
	var graphics: Control
	var overlay: Control
	var scene: Node

func _initialize():
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")

func expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
	else: print("ok ", message)

func run() -> void:
	var fake := FakeSteam.new()
	var probe := Probe.new()
	var steam = Pad.steam
	var image := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	fake.image_path = ProjectSettings.globalize_path("user://steam_test_glyph_%d.png" % OS.get_process_id())
	image.save_png(fake.image_path)
	steam.api = fake
	steam.started = true
	steam.poll(probe, 0.5)
	expect(steam.native() and probe.on, "native action activates controller")
	expect(probe.events.has(["a", true]), "Confirm drives the existing logical action")
	expect(probe.axes[JOY_AXIS_LEFT_Y] < -0.7, "native joystick converts Y axis")
	expect(steam.owns_joypad({"steam_input_index": 0}), "native controller does not also consume virtual joypad events")
	expect(not steam.owns_joypad({"steam_input_index": 1}), "a different emulated pad remains usable")
	expect(Glyph.label("a") == "A" and steam.glyphs("a").size() == 1, "initial binding supplies native prompt and image")
	Pad.on = true
	Words.talk("en")
	expect("A" in Words.by(Words.LESSONS[0][0][1]), "tutorial uses initial binding")
	expect("Left Stick" in Words.by(Words.LESSONS[0][0][1]), "tutorial uses native navigation binding")
	fake.held.Confirm = false
	fake.assigned.Confirm = [4, 5]
	fake.assigned.Choose = [9]
	fake.titles[9] = "Right Trackpad"
	steam.poll(probe, 0.5)
	expect(Glyph.label("a") == "Right Bumper / Left Paddle" and steam.glyphs("a").size() == 2, "live rebind supplies both new physical origins")
	expect(Glyph.wide("a", 30) == 60.0, "multiple bindings reserve wider UI space")
	expect("Right Bumper / Left Paddle" in Words.by(Words.LESSONS[0][0][1]), "tutorial text follows live rebind")
	expect("Right Trackpad" in Words.by(Words.LESSONS[0][0][1]), "tutorial text follows native movement rebind")
	expect(probe.events.has(["a", false]), "release remains the same logical action")
	fake.held.Confirm = true
	steam.poll(probe, 0.1)
	expect(probe.events.count(["a", true]) == 2, "new physical button still performs Confirm")
	fake.assigned.Confirm = []
	steam.poll(probe, 0.5)
	expect(Glyph.label("a") == Words.PAUSE.steam_unbound, "missing native binding is explicitly unbound")
	expect(steam.glyphs("a").is_empty(), "never substitutes a fabricated glyph")
	fake.connected = []
	steam.poll(probe, 0.5)
	expect(probe.lost and not steam.native(), "disconnect restores standard input")
	expect(Pad.detect("Wireless Controller", {"steam_input_index": 0}) == Pad.XBOX, "legacy Steam emulation has virtual Xbox output")

	# Two native controllers can report the same action during one poll. Only
	# the handle assigned to the current seat may become active.
	fake.connected = [100, 101]
	fake.assigned.Confirm = [4]
	fake.held.Confirm = true
	probe.allowed_handles = [101]
	steam.poll(probe, 0.5)
	expect(steam.active_handle == 101, "simultaneous native input selects only the assigned handle")
	probe.allowed_handles = [100]
	fake.held.Confirm = false
	fake.lean = Vector2.ZERO
	steam.poll(probe, 0.1)
	steam.poll(probe, 0.1)
	fake.held.Confirm = true
	steam.poll(probe, 0.1)
	expect(steam.active_handle == 100, "new seat receives its native action after neutral")
	# Whoever is not on turn and holds nothing is heard at once: the first press may be a pause.
	probe.allowed_handles = [101]
	fake.held.Confirm = false
	fake.lean = Vector2.ZERO
	for i in 3: steam.poll(probe, 0.1)
	expect(not steam.needs_neutral.has(100), "a controller at rest does not have to be let go first")
	fake.connected = []
	steam.poll(probe, 0.5)
	probe.allowed_handles = []
	fake.lean = Vector2(0.2, 0.8)

	# Run the real Pad path, too, so the test cannot pass only on a mock receiver.
	Pad.on = false
	var app := DummyApp.new()
	root.add_child(app)
	app.pad.app = app
	app.add_child(app.pad)
	app.pad.set_process(false)
	fake.connected = [100]
	fake.assigned.Confirm = [4]
	fake.held.Confirm = true
	steam.poll(app.pad, 0.5)
	expect(Pad.on and Pad.hand == Pad.STEAM_HAND and app.pad.down.get("a", false), "real Pad accepts native Steam Input action")
	expect(Glyph.label("a") == "Right Bumper", "real Pad uses native remapped glyph")
	fake.held.Confirm = false
	steam.poll(app.pad, 0.1)
	expect(not app.pad.down.get("a", true), "real Pad observes release")
	# Steam's overlay may take control without changing OS window focus.
	fake.held.Confirm = true
	steam.poll(app.pad, 0.1)
	steam.overlay_changed(true, true, 0)
	steam.poll(app.pad, 0.1)
	expect(app.pad.watch_steam_overlay() and not app.pad.awake(), "Steam overlay blocks gamepad input")
	expect(app.pad.down.is_empty() and not app.pad.frame.visible, "Steam overlay clears held input and focus")
	app.pad.track_raw(Pad.KEYBOARD, "k", true)
	app.pad.wait_neutral[Pad.KEYBOARD] = true
	steam.overlay_changed(false, true, 0)
	expect(not app.pad.watch_steam_overlay() and app.pad.awake(), "closing Steam overlay returns control")
	expect(app.pad.track_raw(Pad.KEYBOARD, "l", true), "a key let go under the overlay does not block the next one")
	fake.connected = []
	steam.poll(app.pad, 0.5)
	expect(not Pad.on and not steam.native(), "real Pad leaves native mode when disconnected")
	Pad.on = false
	steam.started = false
	steam.api = null
	steam.pictures.clear()
	steam.names.clear()
	DirAccess.remove_absolute(fake.image_path)
	probe.free()
	root.remove_child(app)
	app.free()
	print("STEAM INPUT ", "PASS" if failures == 0 else "FAIL")
	quit(failures)
