extends RefCounted
## Optional native Steam Input. The game still works with Godot's normal
## gamepad events when GodotSteam or a native Steam layout is unavailable.

const ACTION_SET := "Game"
const BUTTONS := {
	"a": "Confirm", "b": "Back", "x": "Attack", "y": "ModuleAttack",
	"lb": "Previous", "rb": "Next", "lt": "Hint", "rt": "Tantrum",
	"view": "EndTurn", "menu": "Menu", "r3": "WholeBoard",
	"up": "Up", "down": "Down", "left": "Left", "right": "Right"
}
const STICKS := {"ls": "Choose", "rs": "Camera"}
const DIRECTIONS := {
	"up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN,
	"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT
}
var api: Object
var initialized := false
var started := false
var overlay_active := false
var action_set := 0
var digital := {}
var analog := {}
var controllers := {}
var connected_handles := []   # physical Steam devices, including legacy-emulated ones
var active_handle := 0
var origins := {}
var pictures := {}
var names := {}
var previous := {}
var needs_neutral := {}
var next_scan := 0.0
var motor_generation := 0
var motors := {}

func start() -> void:
	if OS.has_environment("SEABORGS_TEST") or not Engine.has_singleton("Steam"): return
	# Native Steam integration ships in Steam depots, and can be tested in the editor.
	if not OS.has_feature("steam") and not OS.has_feature("editor"): return
	# A Steam build is launched with its own AppID. Never initialize another app.
	var app_id := int(OS.get_environment("SteamAppId"))
	if app_id <= 0 or app_id > 0xffffffff: return
	api = Engine.get_singleton("Steam")
	if not api.has_method("steamInitEx") or not api.has_method("inputInit") or not api.isSteamRunning():
		api = null
		return
	var result: Dictionary = api.steamInitEx(app_id, true)
	if result.get("status", 1) != 0:
		push_warning("Steamworks initialization failed: " + str(result.get("verbal", result.get("status", "unknown"))))
		api = null
		return
	initialized = true
	if api.has_signal("overlay_toggled"): api.overlay_toggled.connect(overlay_changed)
	started = api.inputInit(true)

func overlay_changed(active: bool, _user_initiated: bool, _app_id: int) -> void:
	overlay_active = active

func stop() -> void:
	if not initialized and not started: return
	if started:
		for handle in motors: api.triggerVibration(handle, 0, 0)
		motors.clear()
		api.inputShutdown()
	if initialized:
		if api.has_signal("overlay_toggled") and api.overlay_toggled.is_connected(overlay_changed):
			api.overlay_toggled.disconnect(overlay_changed)
		api.steamShutdown()
	initialized = false
	started = false
	overlay_active = false
	clear()
	api = null
	controllers.clear()
	connected_handles.clear()
	previous.clear()
	needs_neutral.clear()
	origins.clear()
	pictures.clear()
	names.clear()
	digital.clear()
	analog.clear()
	action_set = 0
	next_scan = 0.0

func clear() -> void:
	motor_generation += 1
	active_handle = 0
	origins = {}

func native() -> bool:
	return active_handle != 0

func prepare() -> bool:
	if action_set: return true
	action_set = api.getActionSetHandle(ACTION_SET)
	if not action_set: return false
	for key in BUTTONS:
		digital[key] = api.getDigitalActionHandle(BUTTONS[key])
	for key in STICKS:
		analog[key] = api.getAnalogActionHandle(STICKS[key])
	# Wait until the Steam layout is ready, including after an overlay edit.
	if digital.values().has(0) or analog.values().has(0):
		action_set = 0
		return false
	# Older layouts remain valid if the new optional chat action is unavailable.
	var chat_action = api.getDigitalActionHandle("Chat")
	if chat_action: digital["l3"] = chat_action
	return true

func bindings(handle: int) -> Dictionary:
	var result := {}
	for key in digital:
		result[key] = api.getDigitalActionOrigins(handle, action_set, digital[key])
	for key in analog:
		result[key] = api.getAnalogActionOrigins(handle, action_set, analog[key])
	result["dpad"] = []
	for key in DIRECTIONS:
		for origin in result[key]:
			if origin not in result.dpad: result.dpad.append(origin)
	return result

func scan(pad: Node) -> void:
	var found := {}
	var connected: Array = api.getConnectedControllers()
	connected_handles = connected.duplicate()
	if prepare():
		for handle: int in connected:
			if api.getCurrentActionSet(handle) != action_set:
				api.activateActionSet(handle, action_set)
			var map := bindings(handle)
			# Legacy Steam Input sends ordinary joypad events. No native
			# binding means it should stay on that path.
			if map.values().any(func(items): return items.any(func(origin): return origin > 0)):
				found[handle] = map
	controllers = found
	if native():
		if not controllers.has(active_handle):
			var disconnected := active_handle not in connected
			rumble(0.0, 0.0, 0.0)
			clear()
			pad.steam_lost(disconnected)
		else:
			origins = controllers[active_handle]
	for handle in previous.keys():
		if not controllers.has(handle):
			previous.erase(handle)
			needs_neutral.erase(handle)

func poll(pad: Node, delta: float) -> void:
	if not started: return
	api.runFrame(true)
	next_scan -= delta
	if next_scan <= 0.0:
		next_scan = 0.45
		scan(pad)
	for handle: int in controllers:
		var state := read(handle)
		var before: Dictionary = previous.get(handle, {})
		previous[handle] = state
		if not pad.awake():
			needs_neutral[handle] = true
			continue
		var neutral := true
		for key in digital:
			if state[key]: neutral = false
		for key in analog:
			if state[key].length() > 0.38: neutral = false
		if needs_neutral.has(handle):
			if neutral: needs_neutral.erase(handle)
			continue
		var activity := false
		for key in digital:
			if state[key] and not before.get(key, false): activity = true
		for key in analog:
			if state[key].length() > 0.55 and before.get(key, Vector2.ZERO).length() <= 0.55: activity = true
		if pad.has_method("steam_allowed") and not pad.steam_allowed(handle, activity):
			if state.get("menu", false) and not before.get("menu", false) and pad.pause_for_input():
				rumble(0.0, 0.0, 0.0)
				active_handle = handle
				origins = controllers[handle]
				pad.steam_take()
				# Do not immediately deliver the menu press as a close-pause action.
				needs_neutral[handle] = true
				continue
			# An inactive player cannot take ownership or inherit a held action.
			if not neutral: needs_neutral[handle] = true
			continue
		if activity:
			if active_handle != handle:
				rumble(0.0, 0.0, 0.0)
				active_handle = handle
				origins = controllers[handle]
				pad.steam_take()
			elif not pad.on:
				pad.steam_take()
		if active_handle == handle and pad.on:
			deliver(pad, state)

func read(handle: int) -> Dictionary:
	var state := {}
	for key in digital:
		var data: Dictionary = api.getDigitalActionData(handle, digital[key])
		state[key] = data.get("active", false) and data.get("state", false)
	for key in analog:
		var data: Dictionary = api.getAnalogActionData(handle, analog[key])
		# Steam Input's joystick Y is positive up, Godot's positive down.
		state[key] = Vector2(data.get("x", 0.0), -data.get("y", 0.0)) if data.get("active", false) else Vector2.ZERO
	return state

func deliver(pad: Node, state: Dictionary) -> void:
	for key in DIRECTIONS:
		pad.down[DIRECTIONS[key]] = state[key]
	for entry in [["ls", JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y], ["rs", JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]]:
		var lean: Vector2 = state[entry[0]]
		pad.axes[entry[1]] = lean.x
		pad.axes[entry[2]] = lean.y
	for key in digital:
		if not DIRECTIONS.has(key) and pad.down.get(key, false) != state[key]:
			pad.press(key, state[key])
			if needs_neutral.has(active_handle): return      # the page has just gone to somebody else

## Physical handle behind an emulated joypad, when the Steam mapping is known.
func handle_for_joypad(info: Dictionary) -> int:
	if not started or api == null or not api.has_method("getControllerForGamepadIndex"): return 0
	var index: int = info.get("steam_input_index", info.get("xinput_index", -1))
	return api.getControllerForGamepadIndex(index) if index >= 0 else 0

func owns_joypad(info: Dictionary) -> bool: return controllers.has(handle_for_joypad(info))

## One of the makes of Pad, by InputType of Steam.
func brand_of(handle: int) -> int:
	if api == null or not api.has_method("getInputTypeForHandle"): return Pad.GENERIC
	return {2: Pad.XBOX, 3: Pad.XBOX, 5: Pad.DS4, 8: Pad.SWITCH, 9: Pad.SWITCH, 10: Pad.SWITCH, 12: Pad.DS4, 13: Pad.SENSE, 14: Pad.DECK}.get(int(api.getInputTypeForHandle(handle)), Pad.GENERIC)

## Steam InputType values: PS4 = 5, PS5 = 13. Only the RGB lightbars are changed.
func supports_light(handle: int) -> bool:
	return started and api != null and handle in connected_handles and api.has_method("getInputTypeForHandle") and api.has_method("setLEDColor") and api.getInputTypeForHandle(handle) in [5, 13]

func light_on(handle: int, color: Variant) -> bool:
	if not supports_light(handle): return false
	if color == null:
		api.setLEDColor(handle, 0, 0, 0, 1)     # RestoreUserDefault
	else:
		api.setLEDColor(handle, color.r8, color.g8, color.b8, 0)
	return true

func button_origins(key: String) -> Array:
	return origins.get(key, []).filter(func(origin): return origin > 0)

func origin_name(origin: int) -> String:
	if not names.has(origin):
		names[origin] = str(api.getStringForActionOrigin(origin))
	return names[origin]

func label(key: String, unbound: String) -> String:
	var labels := []
	for origin in button_origins(key):
		var value := origin_name(origin)
		if value.is_empty(): value = "Steam #%d" % origin
		if not labels.has(value): labels.append(value)
	return " / ".join(labels) if not labels.is_empty() else unbound

func picture(origin: int) -> Texture2D:
	if not pictures.has(origin):
		# Medium PNG glyph, neutral white-on-dark to suit the game's UI.
		var path: String = api.getGlyphPNGForActionOrigin(origin, 1, 0x12)
		var image := Image.new()
		pictures[origin] = ImageTexture.create_from_image(image) if not path.is_empty() and image.load(path) == OK else null
	return pictures[origin]

func glyphs(key: String) -> Array:
	var result := []
	for origin in button_origins(key):
		var image := picture(origin)
		if image == null: return []  # Use text if even one glyph is missing.
		result.append(image)
	return result

func rumble(weak: float, strong: float, seconds: float) -> void:
	if not native(): return
	rumble_on(active_handle, weak, strong, seconds)

func rumble_on(handle: int, weak: float, strong: float, seconds: float) -> void:
	if not started or handle == 0: return
	motor_generation += 1
	var generation := motor_generation
	motors[handle] = generation
	api.triggerVibration(handle, roundi(clampf(strong, 0, 1) * 65535.0), roundi(clampf(weak, 0, 1) * 65535.0))
	if seconds <= 0.0: return
	await Engine.get_main_loop().create_timer(seconds, true, false, true).timeout
	if started and motors.get(handle) == generation:
		api.triggerVibration(handle, 0, 0)
