class_name Pad
extends CanvasLayer
## The gamepad. In a match it leads the cursor from cell to cell, see PadBoard; on every other page it leads a frame
## from one thing that can be clicked to the next. The layout is the usual one of tactics on consoles.
## Whoever touches the mouse or the keyboard gets the mouse back at once, and all the little buttons disappear.
## The arrows of a keyboard lead the same frame over the pages; over the board they move the camera, as always.

const POINTER := 99                    # the device of our own mouse events
const FIRST := 0.34                    # a held stick repeats after this
const NEXT := 0.11
const PUSHED := 0.55
const LET_GO := 0.38
const BUTTONS := {JOY_BUTTON_A: "a", JOY_BUTTON_B: "b", JOY_BUTTON_X: "x", JOY_BUTTON_Y: "y", JOY_BUTTON_LEFT_SHOULDER: "lb", JOY_BUTTON_RIGHT_SHOULDER: "rb",
	JOY_BUTTON_BACK: "view", JOY_BUTTON_START: "menu", JOY_BUTTON_RIGHT_STICK: "r3", JOY_BUTTON_LEFT_STICK: "l3"}
const CROSS := {JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT, JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN}

static var on := false                 # the last thing touched was a gamepad
static var keys := false               # a page is led by the arrows of the keyboard
static var paging := false             # the frame is on a page: only what it is on is filled, see Chip
static var beside := false             # a list of settings: left and right change what is chosen
static var chosen: Object               # the button in the frame
var tight := false
static var at := Vector2(-50, -50)     # what stands for the mouse meanwhile
# Saved choices are one-based, with zero reserved for automatic detection.
enum { XBOX, DS4, SENSE, SWITCH, DECK, GENERIC }
static var brand := XBOX
static var steam := preload("res://game/steam/steam_pad.gd").new()
const STEAM_HAND := -2
static var words := []                 # what is written on the two little buttons of an older PlayStation gamepad
# From the settings.
static var twice := false              # the end of the turn by two presses instead of a held one
static var swift := 1.0                # how fast the camera goes
static var flipped := false            # zoom the other way round
static var dead := 0.25                # a worn stick leans a little by itself: this much does not move the camera
static var team_lights := true
static var buzz := 1.0                 # how strong the vibrations are
static var hand := 0                   # the gamepad that was touched last
static var felt := []                  # for the tests: what has been felt
static var only := -1                  # for the tests: listen to this device alone, so that nobody at the desk gets into it

var app: Node
var wish := 0                          # 0 automatic, otherwise brand + 1
var axes := {}
var down := {}                         # what is held
var pushed := false
var wait := 0.0
var board: PadBoard
var frame := PadFrame.new()
var root: Node                         # the page the frame is on
var focus := {}
# Per-match controller assignment. IDs are local to this running process.
static var active: Pad
const KEYBOARD := "keyboard"
var seat_inputs := {}
var pending_inputs := {}
var seat_view: BattleView
var seat_turn := -1
var seat_round := -1
var seated_on_board := false
var turn_input := ""
var raw_held := {}
var wait_neutral := {}
static var vibration_epoch := 0
var light_tick := 0.0
var last_light_pad := ""
var applied_lights := {}      # physical output -> last colour actually sent
const NEUTRAL_LIGHT := Color("2060ff")
var lit := {}                 # source -> the team whose colour it wears
static var struck := {}       # team -> when it was hit last, ms
const FLASH := 450.0          # ms of red after a hit
const BREATH := 2000.0        # ms of one slow pulse

static func joy_source(device: int) -> String: return "joy:%d" % device
static func steam_source(handle: int) -> String: return "steam:%d" % handle
static func current_source() -> String:
	if not on: return KEYBOARD
	return steam_source(steam.active_handle) if hand == STEAM_HAND else joy_source(hand)


static func sources() -> Array[String]:
	var result: Array[String] = ["", KEYBOARD]
	for device in Input.get_connected_joypads():
		if not steam.owns_joypad(Input.get_joy_info(device)): result.append(joy_source(device))
	for handle in steam.controllers: result.append(steam_source(handle))
	return result

static func controllers() -> Array: return sources().slice(2)

## What people call it: the make, and a number only when there are two of a kind.
static func source_name(source: String) -> String:
	if source == "": return Words.PAUSE.input_shared
	if source == KEYBOARD: return Words.PAUSE.input_keyboard
	var all := controllers()
	return named(all.map(make), all.find(source)) if source in all else Words.PAUSE.input_missing

static func named(makes: Array, index: int) -> String:
	var number := str(makes.slice(0, index + 1).count(makes[index])) if makes.count(makes[index]) > 1 else ""
	var inside: String = (makes[index] + " " + number).strip_edges()
	if makes[index] == "": return (Words.PAUSE.input_pad + " " + number).strip_edges()
	return "%s (%s)" % [Words.PAUSE.input_pad, inside]

static func make(source: String) -> String:
	var device := int(source.get_slice(":", 1))
	var which: int = steam.brand_of(device) if source.begins_with("steam:") else detect(Input.get_joy_name(device), Input.get_joy_info(device))
	return ["Xbox", "PlayStation", "PlayStation", "Switch", "Steam Deck", ""][which]

static func next_source(assignments: Dictionary, who: int, way: int) -> String:
	var choices := sources().filter(func(source): return source == "" or not assignments.values().has(source) or assignments.get(who, "") == source)
	return choices[posmod(choices.find(assignments.get(who, "")) + way, choices.size())]

func hotseat(view) -> bool:
	return is_instance_valid(view) and view.battle != null and view.link == null and view.drill < 0 and view.brains.count(-1) > 1 and not view.over

func sync_turn() -> void:
	var view: BattleView = app.battle_view
	if not is_instance_valid(seat_view): seat_view = null
	if view != seat_view:
		seat_view = view
		seat_inputs = pending_inputs.duplicate() if hotseat(view) else {}
		if view != null: pending_inputs.clear()
		seat_turn = -1
		turn_input = ""
	if not hotseat(view) or app.swapping or page() != view:
		seated_on_board = false
		return
	var new_turn := seat_turn != view.battle.side or seat_round != view.battle.round_no
	if not new_turn and seated_on_board: return
	seated_on_board = true
	seat_turn = view.battle.side
	seat_round = view.battle.round_no
	if new_turn: turn_input = ""
	vibration_epoch += 1
	stop_hand()
	let_go()
	pushed = false
	wait = 0.0
	view.let_go()
	view.drag_orbit = false
	for source in raw_held:
		if not raw_held[source].is_empty(): wait_neutral[source] = true
	for handle in steam.controllers: steam.needs_neutral[handle] = true
	var assigned: String = seat_inputs.get(seat_turn, "")
	if assigned == "": assigned = turn_input
	if assigned == KEYBOARD: leave()
	elif assigned.begins_with("joy:") and assigned in sources(): take(int(assigned.get_slice(":", 1)))
	elif assigned.begins_with("steam:") and assigned in sources():
		steam.active_handle = int(assigned.get_slice(":", 1))
		steam.origins = steam.controllers[steam.active_handle]
		steam_take()
	elif assigned != "" and assigned not in sources() and not OS.has_environment("SEABORGS_TEST"):
		app.show_pause()
		if app.overlay is PauseScreen: app.overlay.lost = true
	if board != null and is_instance_valid(board.view): board.chosen = -1

func allowed_source(source: String, claim := false) -> bool:
	sync_turn()
	if app.overlay == null and is_instance_valid(app.scene) and app.scene is CrewScreen and app.scene.player_step >= 0:
		return app.scene.takes(source, claim)
	if not hotseat(seat_view) or page() != seat_view: return true
	if seat_view.brained() or wait_neutral.has(source): return false
	var assigned: String = seat_inputs.get(seat_turn, "")
	if assigned != "": return assigned == source
	if reserved(seat_inputs, seat_turn, source): return false
	if turn_input != "": return turn_input == source
	if claim: turn_input = source
	return true

## Whether it belongs to somebody else. With nothing else left to play with, even that has to go round the table.
static func reserved(given: Dictionary, who: int, source: String) -> bool:
	if source == "" or given.get(who, "") == source or not given.values().has(source): return false
	return given.get(who, "") in sources().slice(1) or sources().any(func(one): return one != "" and not given.values().has(one))

## What is still held when the page goes to the next player does nothing until it is let go.
func change_hands() -> void:
	for source in raw_held: if not raw_held[source].is_empty(): wait_neutral[source] = true
	for handle in steam.controllers: steam.needs_neutral[handle] = true
	let_go()
	reset_focus()

func steam_allowed(handle: int, activity: bool) -> bool: return allowed_source(steam_source(handle), activity)

func pause_for_input() -> bool:
	if not hotseat(seat_view) or page() != seat_view or app.swapping: return false
	app.show_pause()
	return true

static func keyboard_allowed(view: BattleView, claim := false) -> bool:
	return not is_instance_valid(active) or active.app.battle_view != view or active.allowed_source(KEYBOARD, claim)

func track_raw(source: String, key: String, held: bool) -> bool:
	if not raw_held.has(source): raw_held[source] = {}
	if held: raw_held[source][key] = true
	else: raw_held[source].erase(key)
	if not wait_neutral.has(source): return true
	if raw_held[source].is_empty(): wait_neutral.erase(source)
	return false

## Nothing shakes any more and nothing that was still to come will.
static func hush() -> void:
	vibration_epoch += 1
	for device in Input.get_connected_joypads(): Input.stop_joy_vibration(device)
	for handle in steam.motors.keys(): steam.rumble_on(handle, 0.0, 0.0, 0.0)

func stop_hand() -> void:
	if hand == STEAM_HAND: steam.rumble(0.0, 0.0, 0.0)
	else: Input.stop_joy_vibration(hand)

func assign(who: int, source: String) -> void:
	if source != "":
		for other in seat_inputs.keys():
			if other != who and seat_inputs[other] == source: seat_inputs.erase(other)
	seat_inputs[who] = source
	if who == seat_turn and app.overlay is PauseScreen: app.overlay.lost = false
	turn_input = ""
	seat_turn = -1
	let_go()


func _ready() -> void:
	active = self
	layer = 60
	process_priority = 10              # after the pages have laid themselves out
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	frame.clear()
	Input.joy_connection_changed.connect(plugged)
	steam.start()
	get_window().focus_exited.connect(func():
		if not awake():
			let_go()
			raw_held.clear()
			wait_neutral.clear())

func _exit_tree() -> void:
	release_lights()
	if active == self: active = null
	leave()
	steam.stop()

## The one in hand is gone, perhaps an empty battery: a match at one computer waits.
func plugged(device: int, there: bool) -> void:
	applied_lights.erase(joy_source(device))
	light_tick = 0.0
	if not there and last_light_pad == joy_source(device): last_light_pad = ""
	raw_held.erase(joy_source(device))
	wait_neutral.erase(joy_source(device))
	if only >= 0 and device < only: return
	refresh_layout()
	if there:
		if app.overlay is PauseScreen and (seat_inputs.get(seat_turn, "") in ["", joy_source(device)]): app.overlay.lost = false
		return
	var assigned: String = seat_inputs.get(seat_turn, "")
	if (not on or device != hand) and assigned != joy_source(device): return
	lost_controller()

func lost_controller() -> void:
	leave()
	var view: BattleView = app.battle_view
	if view == null or view.over or view.link != null or app.overlay != null or app.swapping or page() != view: return
	app.show_pause()
	app.overlay.lost = true

## Nothing is held any more, whatever comes later.
func let_go() -> void:
	down = {}
	axes = {}
	if board != null and is_instance_valid(board.view): board.calm()

## Controller colours follow the same ownership as input, rather than the last device
## that happened to press a button. Dedicated pads retain their own team's colour.
func desired_lights(available: Array, preferred: String) -> Dictionary:
	var players := []
	var assigned := {}
	var colors := []
	var shared := -1
	var claimed := false
	var view: BattleView = app.battle_view
	if is_instance_valid(view) and view.battle != null and not view.over:
		players = range(view.battle.teams).filter(view.local)
		colors = Ui.SIDES
		assigned = seat_inputs if hotseat(view) else {}
		if players.size() == 1: shared = players[0]
		elif view.battle.side in players: shared = view.battle.side
		if hotseat(view) and turn_input != "":
			preferred = turn_input
			claimed = true
	elif is_instance_valid(app.scene) and app.scene is CrewScreen:
		var crew: CrewScreen = app.scene
		players = crew.humans().filter(func(who): return crew.owners.is_empty() or crew.owners[who] == crew.me)
		colors = crew.tones.map(func(tone): return Ui.FACTIONS[tone])
		assigned = crew.inputs
		if crew.player_step in players: shared = crew.player_step
		elif players.size() == 1: shared = players[0]
	lit = {}
	for who in players:
		var source: String = assigned.get(who, "")
		if source in available and source != "" and source != KEYBOARD: lit[source] = who
	if shared >= 0 and assigned.get(shared, "") == "" and preferred != KEYBOARD:
		var free := available.filter(func(source): return source != "" and source != KEYBOARD and source not in assigned.values())
		if preferred in free: lit[preferred] = shared
		elif not claimed and free.size() == 1: lit[free[0]] = shared
	var result := {}
	for source in lit: result[source] = colors[lit[source]]
	return result

## Something has hit this crew; whoever holds their gamepad sees it too.
static func strike(team: int) -> void:
	struck[team] = Time.get_ticks_msec()
	if is_instance_valid(active): active.light_tick = 0.0

## What the light has to say about a crew just now: "hit", "bang" ready, "last" life of somebody, or nothing.
func light_news(who: int, now: float) -> String:
	var view: BattleView = app.battle_view
	if not is_instance_valid(view) or view.over or app.overlay != null or Stage.calm: return ""
	if struck.has(who) and now - struck[who] < FLASH: return "hit"
	# By the picture, not by the rules, which are ahead of it.
	var ready: bool = view.battle.fury_full > 0 and who < view.hud.rage.size() and view.hud.rage[who] >= view.battle.fury_full
	var crew := view.shown.keys().filter(func(id):
		var unit := view.battle.by_id(id)
		return unit != null and unit.team == who and not unit.is_charger() and view.shown[id].get("alive", false))
	if crew.is_empty(): return ""
	var last := crew.any(func(id): return view.shown[id].hp == 1)
	if ready and (view.battle.side == who or not last): return "bang"
	return "last" if last else ""

## A hit fades from red, a ready tantrum breathes towards white and the last life towards the dark. Slowly and in steps, never a flicker.
static func light_tone(base: Color, news: String, now: float, since := 0.0) -> Color:
	if news == "": return base
	if news == "hit": return Color(1, 0, 0).lerp(base, snappedf(smoothstep(0.35, 1.0, (now - since) / FLASH), 0.125))
	var breath := snappedf(0.5 - 0.5 * cos(now / BREATH * TAU), 0.125)
	return base.lerp(Color.WHITE, breath * 0.75) if news == "bang" else base.lerp(Color.BLACK, breath * 0.85)

## Device identity, never the manually selected glyph layout.
static func sony_rgb(title: String, info: Dictionary) -> bool:
	var vendor := int(info.get("vendor_id", 0))
	var product := int(info.get("product_id", 0))
	if vendor == 0x054c and product in [0x05c4, 0x09cc, 0x0ba0, 0x0ce6, 0x0df2]: return true
	title = title.to_lower()
	return "dualshock 4" in title or "ps4" in title or "playstation 4" in title or "dualsense" in title or "ps5" in title or "playstation 5" in title

## A legacy Steam virtual Xbox device may still be a physical DualSense.
func light_output(source: String) -> String:
	var device := int(source.get_slice(":", 1))
	if source.begins_with("steam:"): return source if steam.supports_light(device) else ""
	if not source.begins_with("joy:") or device not in Input.get_connected_joypads(): return ""
	return light_for_joypad(device, Input.get_joy_name(device), Input.get_joy_info(device))

static func light_for_joypad(device: int, title: String, info: Dictionary) -> String:
	var handle := steam.handle_for_joypad(info)
	if handle != 0 and steam.supports_light(handle): return steam_source(handle)
	if info.has("steam_input_index") or handle != 0: return ""
	if Input.has_method("set_joy_light") and sony_rgb(title, info): return joy_source(device)
	return ""

func write_light(output: String, color: Variant) -> bool:
	var device := int(output.get_slice(":", 1))
	if output.begins_with("steam:"): return steam.light_on(device, color)
	if device not in Input.get_connected_joypads() or not Input.has_method("set_joy_light"): return false
	# Godot cannot read the previous RGB colour; use a neutral blue outside play.
	Input.call("set_joy_light", device, NEUTRAL_LIGHT if color == null else color)
	return true

func apply_lights(desired: Dictionary) -> void:
	for output in applied_lights.keys():
		if output not in desired:
			write_light(output, null)
			applied_lights.erase(output)
	for output in desired:
		if applied_lights.get(output) == desired[output]: continue
		if write_light(output, desired[output]): applied_lights[output] = desired[output]

func release_lights() -> void: apply_lights({})

func sync_lights(delta: float) -> void:
	light_tick -= delta
	if light_tick > 0.0: return
	light_tick = 0.18
	if not team_lights or app.swapping or not awake():
		release_lights()
		return
	var preferred := current_source() if on else last_light_pad
	var desired := {}
	var targets := desired_lights(sources(), preferred)
	var now := float(Time.get_ticks_msec())
	for source in targets:
		var output := light_output(source)
		if output == "": continue
		var news := light_news(lit[source], now)
		if news != "": light_tick = 0.06
		desired[output] = light_tone(targets[source], news, now, struck.get(lit[source], 0))
	apply_lights(desired)

## How the gamepad shakes in the hand: weak and strong motor of 1, for so many seconds.
const FEEL := {"select": [0.18, 0.0, 0.05], "hit": [0.35, 0.25, 0.12], "snap": [0.45, 0.0, 0.06], "tear": [0.6, 0.9, 0.16], "bump": [0.2, 0.8, 0.26], "bang": [1.0, 1.0, 0.5],
	"ouch": [0.7, 0.8, 0.22], "push": [0.3, 0.55, 0.18], "quake": [0.7, 1.0, 0.45]}      # what others do to my crew

static func vibration_source() -> String:
	if is_instance_valid(active):
		active.sync_turn()
		if active.hotseat(active.seat_view) and active.page() == active.seat_view:
			if active.seat_view.brained(): return ""
			var assigned: String = active.seat_inputs.get(active.seat_turn, "")
			var source: String = assigned if assigned != "" else active.turn_input
			return "" if source == KEYBOARD else source
	return (steam_source(steam.active_handle) if hand == STEAM_HAND else joy_source(hand)) if on else ""

## The gamepads of those whose crew something has happened to, whoever is on turn.
static func sources_of(teams: Array) -> Array:
	if not is_instance_valid(active): return []
	active.sync_turn()
	var view: BattleView = active.app.battle_view
	if not is_instance_valid(view): return []
	teams = teams.filter(func(who): return view.local(who))
	if teams.is_empty(): return []
	var result := []
	if not active.hotseat(view): result = [vibration_source()]
	else:
		for who in teams:
			var source: String = active.seat_inputs.get(who, "")
			# One gamepad goes round the table. It tells what the sea and the computers do, and what happens to whoever holds it;
			# a blow of the one on turn they have felt already as their own.
			if source == "" and (view.brained() or view.by_sea or who == view.battle.side):
				source = active.turn_input if active.turn_input != "" else current_source()
				if source in active.seat_inputs.values(): source = ""
			if source not in result: result.append(source)
	return result.filter(func(source): return source not in ["", KEYBOARD])

## False when the gamepad itself says that it has nothing to shake with, or a program in between hides it.
static func test_vibration() -> bool:
	var source := vibration_source()
	if source == "":
		for option in sources():
			if option != "" and option != KEYBOARD: source = option; break
	feel("tear", source)
	return not source.begins_with("joy:") or int(source.get_slice(":", 1)) not in Input.get_connected_joypads() or Input.has_joy_vibration(int(source.get_slice(":", 1)))

static func feel(what: String, source := "") -> void:
	if buzz <= 0.0: return
	if source == "": source = vibration_source()
	if source == "": return
	if OS.has_environment("SEABORGS_TEST"): felt.append(what)
	var epoch := vibration_epoch
	if what == "fall":
		for i in 4: later(i * 0.13, [0.1, 0.7 - i * 0.18, 0.14], source, epoch)
	elif what == "snap":
		for i in 2: later(i * 0.12, FEEL.snap, source, epoch)
	elif FEEL.has(what): later(0.0, FEEL[what], source, epoch)

static func later(wait_for: float, how: Array, source: String, epoch: int) -> void:
	if wait_for > 0.0: await Engine.get_main_loop().create_timer(wait_for, true, false, true).timeout
	if vibration_epoch != epoch or buzz <= 0.0: return
	var device := int(source.get_slice(":", 1))
	if source.begins_with("steam:"): steam.rumble_on(device, how[0] * buzz, how[1] * buzz, how[2])
	elif source.begins_with("joy:"): Input.start_joy_vibration(device, how[0] * buzz, how[1] * buzz, how[2])

func _input(event: InputEvent) -> void:
	if steam.overlay_active or (app.get("chat") != null and app.chat.steam_typing):
		get_viewport().set_input_as_handled()
		return
	if only >= 0 and event.device not in [only, POINTER]:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		if steam.started and event.device in Input.get_connected_joypads() and steam.owns_joypad(Input.get_joy_info(event.device)):
			get_viewport().set_input_as_handled()
			return
		if not awake(): return
		sync_turn()
		var source := joy_source(event.device)
		var neutral := track_raw(source, "b%d" % event.button_index, event.pressed)
		if neutral and event.pressed and event.button_index == JOY_BUTTON_START and not allowed_source(source) and pause_for_input():
			get_viewport().set_input_as_handled()
			take(event.device)
			return
		if not neutral or not allowed_source(source, event.pressed and (BUTTONS.has(event.button_index) or CROSS.has(event.button_index))):
			get_viewport().set_input_as_handled()
			return
		get_viewport().set_input_as_handled()
		if event.pressed: take(event.device)
		elif event.device != hand: return
		if CROSS.has(event.button_index): down[event.button_index] = event.pressed
		elif BUTTONS.has(event.button_index): press(BUTTONS[event.button_index], event.pressed)
	elif event is InputEventJoypadMotion:
		if steam.started and event.device in Input.get_connected_joypads() and steam.owns_joypad(Input.get_joy_info(event.device)):
			get_viewport().set_input_as_handled()
			return
		if not awake(): return
		sync_turn()
		var source := joy_source(event.device)
		var strength: float = event.axis_value if event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] else absf(event.axis_value)
		if not track_raw(source, "a%d" % event.axis, strength > LET_GO) or not allowed_source(source, strength > PUSHED):
			get_viewport().set_input_as_handled()
			return
		if strength > PUSHED: take(event.device)
		elif event.device != hand: return        # another one that lies on the table and drifts
		var before: float = axes.get(event.axis, 0.0)
		axes[event.axis] = event.axis_value
		for one in [[JOY_AXIS_TRIGGER_LEFT, "lt"], [JOY_AXIS_TRIGGER_RIGHT, "rt"]]:
			if event.axis != one[0]: continue
			if before <= PUSHED and event.axis_value > PUSHED: press(one[1], true)
			elif down.get(one[1], false) and event.axis_value < LET_GO: press(one[1], false)
	elif event.device != POINTER:
		var key := event is InputEventKey
		var mouse := event is InputEventMouse
		if key or mouse or event is InputEventGesture:
			sync_turn()
			var neutral := true
			if key: neutral = track_raw(KEYBOARD, "k%d" % event.physical_keycode, event.pressed)
			elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
				neutral = track_raw(KEYBOARD, "m%d" % event.button_index, event.pressed)
			var claim: bool = (key and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or event is InputEventGesture
			# Escape remains available to open settings and recover a disconnected pad.
			var emergency: bool = key and event.physical_keycode in [KEY_ESCAPE, KEY_F11]
			if key and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE and not allowed_source(KEYBOARD) and pause_for_input():
				get_viewport().set_input_as_handled()
				leave()
				return
			if not emergency and (not neutral or not allowed_source(KEYBOARD, claim)):
				get_viewport().set_input_as_handled()
				return
		if led() and ((event is InputEventMouseMotion and event.relative.length() > 2.0) or (event is InputEventMouseButton and event.pressed)): leave()
		elif event is InputEventKey and event.pressed:
			if on: leave()
			type(event)

const ARROWS := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}

static func led() -> bool: return on or keys

## The keyboard on a page: arrows lead the frame, Enter takes what is in it, Q and E turn it over.
func type(event: InputEventKey) -> void:
	if app.swapping or event.alt_pressed or event.ctrl_pressed or event.meta_pressed: return
	if not event.echo and app.has_method("cheat_input") and app.cheat_input(String.chr(event.keycode) if event.keycode >= KEY_A and event.keycode <= KEY_Z else "", KEYBOARD):
		get_viewport().set_input_as_handled()
		return
	var top := page()
	if top == null or top == app.battle_view or top is StoryScreen or top is PadScreen: return
	var writing := get_viewport().gui_get_focus_owner() is LineEdit
	if ARROWS.has(event.physical_keycode):
		if writing and ARROWS[event.physical_keycode].y == 0.0: return
		get_viewport().gui_release_focus()
		get_viewport().set_input_as_handled()
		if keys:
			follow()
			move(ARROWS[event.physical_keycode])
			return
		keys = true
		paging = true
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		root = null
		follow()
	elif not keys or writing or event.echo: return
	elif event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not focus.is_empty():
		get_viewport().set_input_as_handled()
		focus.act.call()
	elif event.physical_keycode in [KEY_Q, KEY_E]:
		get_viewport().set_input_as_handled()
		turn(-1 if event.physical_keycode == KEY_Q else 1)

## A gamepad speaks to every window at once; only the one in front listens.
func awake() -> bool: return not steam.overlay_active and not (app.get("chat") != null and app.chat.steam_typing) and (get_window().has_focus() or OS.has_environment("SEABORGS_TEST"))

func take(device: int) -> void:
	if device != STEAM_HAND and steam.native():
		steam.rumble(0.0, 0.0, 0.0)
		steam.clear()
	if device != hand:
		vibration_epoch += 1
		stop_hand()
		let_go()                  # what the other one holds is nobody's any more
	hand = device
	last_light_pad = steam_source(steam.active_handle) if device == STEAM_HAND else joy_source(device)
	light_tick = 0.0
	if not on or last_layout_device != device: refresh_layout()
	if on: return
	on = true
	keys = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	root = null
	point(Vector2(-50, -50))
	if board != null and is_instance_valid(board.view): board.wake()

func steam_take() -> void:
	# Native Steam Input has already resolved the physical bindings.
	let_go()
	take(STEAM_HAND)
	hand = STEAM_HAND

func steam_lost(disconnected := true) -> void:
	if hand == STEAM_HAND:
		if on:
			if disconnected: lost_controller()
			else: leave()
		hand = current_device()
		refresh_layout()

## Discard every reference to the outgoing page, including its animated frame.
func reset_focus(move_pointer := true) -> void:
	var had_pointer := at.x >= 0.0 or at.y >= 0.0
	root = null
	focus = {}
	chosen = null
	paging = false
	beside = false
	tight = false
	if is_instance_valid(frame): frame.clear()
	at = Vector2(-50, -50)
	if move_pointer and had_pointer and is_inside_tree() and led(): point(at)

func leave() -> void:
	down = {}
	axes = {}
	reset_focus(false)
	if not led(): return
	if on:
		vibration_epoch += 1
		stop_hand()
	on = false
	keys = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if board != null and is_instance_valid(board.view): board.sleep()

func rename(new_wish: int) -> void:
	wish = new_wish
	refresh_layout()

var last_layout_device := -1

static func current_device() -> int:
	var devices := Input.get_connected_joypads()
	return hand if hand in devices or devices.is_empty() else devices[0]

static func steam_emulated() -> bool:
	if steam.native(): return false
	var devices := Input.get_connected_joypads()
	if devices.is_empty(): return false
	var device := current_device()
	return Input.get_joy_info(device).has("steam_input_index") or "steam virtual gamepad" in Input.get_joy_name(device).to_lower()

func refresh_layout() -> void:
	last_layout_device = hand
	if steam.native():
		words = []
		return
	var device := current_device()
	var connected := device in Input.get_connected_joypads()
	var title := Input.get_joy_name(device) if connected else ""
	var info := Input.get_joy_info(device) if connected else {}
	brand = wish - 1 if wish else detect(title, info)
	words = []
	if brand == DS4:
		words = written(title) if not wish else []
		if words.is_empty(): words = written("ps4")
	elif brand == GENERIC: words = ["SELECT", "START"]
	elif brand == XBOX and not wish and "360" in title.to_lower(): words = ["BACK", "START"]

static func detect(title: String, info := {}) -> int:
	# When Steam presents a virtual joypad, its gamepad output is Xbox-shaped.
	if info.has("steam_input_index"): return XBOX
	var vendor := int(info.get("vendor_id", 0))
	var product := int(info.get("product_id", 0))
	title = title.to_lower()
	if vendor == 0x054c:
		if product in [0x05c4, 0x09cc, 0x0ba0]: return DS4
		if product in [0x0ce6, 0x0df2]: return SENSE
	if "steam deck" in title or "steamdeck" in title: return DECK
	if vendor == 0x057e or "switch" in title or "nintendo" in title or "joy-con" in title or title == "pro controller": return SWITCH
	if vendor == 0x054c or sony(title):
		if "dualshock" in title or "playstation 4" in title or not written(title).is_empty(): return DS4
		return SENSE
	if title == "" or vendor == 0x045e or "xbox" in title or "xinput" in title or "x-box" in title or "steam virtual gamepad" in title: return XBOX
	return GENERIC

static func written(title: String) -> Array:
	title = title.to_lower()
	if "ps4" in title or "dualshock 4" in title: return ["SHARE", "OPTIONS"]
	if "dualshock 3" in title or "ps3" in title or "playstation 3" in title or "playstation(r)3" in title: return ["SELECT", "START"]
	return []

static func sony(title: String) -> int:
	title = title.to_lower()
	for word in ["dualsense", "dualshock", "playstation", "sony", "ps3", "ps4", "ps5"]: if word in title: return 1
	return 0

## The pages know only a mouse, so whatever is chosen lies under one.
func point(spot: Vector2) -> void:
	at = spot
	var move := InputEventMouseMotion.new()
	move.device = POINTER
	move.position = get_viewport().get_screen_transform() * spot
	move.global_position = move.position
	Input.parse_input_event(move)

func stick(x: int, y: int) -> Vector2: return Vector2(axes.get(x, 0.0), axes.get(y, 0.0))

## Where the cross or the left stick points to, or zero.
func way() -> Vector2:
	var result := Vector2.ZERO
	for one in CROSS: if down.get(one, false): result += CROSS[one]
	if result != Vector2.ZERO: return result.normalized()
	var lean := stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	return lean.normalized() if lean.length() > (LET_GO if pushed else PUSHED) else Vector2.ZERO

var steam_overlay_open := false

func watch_steam_overlay() -> bool:
	if steam.overlay_active and not steam_overlay_open:
		steam_overlay_open = true
		let_go()
		reset_focus()
		# Local matches wait while the overlay is open. Network matches may
		# continue for the other players. The local pause is dismissed normally.
		var view: BattleView = app.battle_view
		if view != null and not view.over and view.link == null and app.overlay == null and not app.swapping:
			app.show_pause()
	elif not steam.overlay_active:
		if steam_overlay_open:
			# What was let go meanwhile was not heard.
			raw_held.clear()
			wait_neutral.clear()
		steam_overlay_open = false
	return steam_overlay_open

func _process(delta: float) -> void:
	sync_turn()
	steam.poll(self, delta / maxf(Engine.time_scale, 0.01))
	sync_lights(delta / maxf(Engine.time_scale, 0.01))
	if watch_steam_overlay(): return
	var view: BattleView = app.battle_view
	if board != null and board.view != view: board = null
	if view != null and board == null:
		board = PadBoard.new()
		board.view = view
		board.pad = self
		if on: board.wake()
	if app.swapping:
		if frame.at.has_area() or not focus.is_empty(): reset_focus()
		return
	if not led(): return
	var real := delta / maxf(Engine.time_scale, 0.01)
	var playing: bool = page() == view and view != null
	# Over the board the mouse is needed again.
	if playing and keys:
		leave()
		return
	paging = not playing
	beside = page() is PauseScreen or page() is PictureScreen
	if not playing:
		follow()
		if board != null and is_instance_valid(board.view): board.calm()
	else:
		if not focus.is_empty(): point(Vector2(-50, -50))
		focus = {}
		root = null
		if allowed_source(steam_source(steam.active_handle) if hand == STEAM_HAND else joy_source(hand)): board.process(real)
		else: board.calm()
	var key = focus.get("key")
	chosen = key if key is Object else null
	# Whoever has its two bumpers at the sides needs no arrow there.
	frame.arrow = (beside or chosen != null or not focus.has("turn")) and not tight
	frame.show_at(focus.get("rect", Rect2()), real)
	# The focus layer is above the transition curtain; keep it hidden until the
	# new scene is visible, even though its navigation targets are ready.
	if app.curtain.color.a > 0.0: frame.hide()
	if keys: return
	var lean := way()
	if lean == Vector2.ZERO:
		pushed = false
		return
	wait -= real
	if pushed and wait > 0.0: return
	var fresh := not pushed
	wait = FIRST if fresh else NEXT
	pushed = true
	if playing:
		if allowed_source(steam_source(steam.active_handle) if hand == STEAM_HAND else joy_source(hand)): board.step(lean, fresh)
	else:
		if fresh and app.has_method("cheat_input"):
			var direction := "left" if lean == Vector2.LEFT else "right" if lean == Vector2.RIGHT else "up" if lean == Vector2.UP else "down" if lean == Vector2.DOWN else ""
			app.cheat_input(direction, current_source())
		move(lean)

func press(key: String, now: bool) -> void:
	var was: bool = down.get(key, false)
	down[key] = now
	# Let go and pressed again within one frame is still a new press.
	if key == "view" and not now and board != null and is_instance_valid(board.view): board.calm()
	if not now or was or app.swapping: return
	if app.has_method("cheat_input") and app.cheat_input(key, current_source()): return
	if key == "l3" and app.overlay == null and app.graphics == null:
		if app.get("chat") != null: app.chat.toggle()
		return
	var top := page()
	if top == null: return
	if top == app.battle_view:
		if key == "menu":
			if not app.battle_view.over: app.show_pause()
		elif board != null: board.press(key)
		return
	match key:
		"a":
			if not top is StoryScreen: follow()      # the page may have changed since the last frame
			if top is StoryScreen: top.advance()
			elif not focus.is_empty(): focus.act.call()
		"b": app.step_out()
		"menu":
			if top is SeaPage: top.press(KEY_ENTER)
			elif top is PadScreen: app.close_graphics()
			elif top == app.overlay: app.close_pause()
		"lb", "rb":
			if top is Chat.Sheet: top.chat.leaf(1 if key == "lb" else -1)
			elif top is PauseScreen: top.flip(-1 if key == "lb" else 1)
			else: turn(-1 if key == "lb" else 1)

## What turns the chosen thing over, drawn in the place of its arrow. False when the arrows themselves say it.
static func knob(c: CanvasItem, at_spot: Vector2, way: int) -> bool:
	if not led() or beside: return false
	if on: Glyph.draw(c, "lb" if way < 0 else "rb", at_spot)
	else: Ui.key(c, at_spot - Vector2(18, 18), "Q" if way < 0 else "E")
	return true

func turn(by: int) -> void: if focus.has("turn"): focus.turn.call(by)

# --- pages ------------------------------------------------------------------------------------

## Whatever is on top just now.
func page() -> Node:
	if app.graphics != null: return app.graphics
	if app.overlay != null: return app.overlay
	if app.get("chat") != null and app.chat.open: return app.chat.sheet
	return app.scene if is_instance_valid(app.scene) else null

## Everything on the page that can be chosen: {rect, act, and turn when it goes both ways}.
func targets() -> Array:
	var top := page()
	var list := []
	if top == null or top is StoryScreen or top is PadScreen: return list
	if top is SeaPage: list = top.targets()
	for one in top.find_children("*", "Control", true, false):
		if not one.is_visible_in_tree(): continue
		var rect: Rect2 = one.get_global_rect()
		if one is Chip:
			if one.disabled: continue
			var thing := {"rect": rect, "act": func(): one.way = 1; one.pressed.emit(), "key": one, "best": one.hot}
			if one.look in ["dial", "switch"]: thing.turn = func(by: int): one.way = by; one.pressed.emit()
			list.append(thing)
		elif one is Slider: list.append({"rect": rect.grow(8), "act": func(): pass, "key": one, "turn": func(by: int): one.value += by * one.step})
		elif one is Dyes:
			for tone in 4:
				if tone == one.mine or one.may.call(tone): list.append({"rect": Rect2(rect.position + one.spot(tone).position, one.spot(tone).size), "act": one.pick.bind(tone)})
	return list

## Keeps the frame on the same thing while the page moves or changes under it.
func follow() -> void:
	var top := page()
	var list := targets()
	if top != root:
		reset_focus()
		root = top
		paging = true
		beside = top is PauseScreen or top is PictureScreen
	if top is CrewScreen and top.moved: return      # it knows only after drawing itself where everything is
	if list.is_empty():
		if not focus.is_empty(): point(Vector2(-50, -50))
		focus = {}
		chosen = null
		frame.clear()
		return
	var found := {}
	if focus.has("key"): for one in list: if is_same(one.get("key"), focus.key): found = one
	if focus.has("place"):
		for one in list: if one.get("place") == focus.place: found = one
		# It is gone, perhaps under the giant: at least the frame stays with the same crew.
		if found.is_empty():
			var mine := list.filter(func(one): return one.has("place") and one.place[0] == focus.place[0])
			mine.sort_custom(func(a, b): return a.rect.get_center().distance_to(focus.rect.get_center()) < b.rect.get_center().distance_to(focus.rect.get_center()))
			if not mine.is_empty(): found = mine[0]
	if found.is_empty() and focus.has("rect"):
		var near := 90.0
		for one in list:
			var far: float = one.rect.get_center().distance_to(focus.rect.get_center())
			if far < near and not one.has("key"): near = far; found = one
	if found.is_empty():
		# A removed/hidden target cannot be the starting point of an animation.
		if not focus.is_empty(): frame.clear()
		var best := list.filter(func(one): return one.get("best", false))
		if top is PauseScreen:
			# Another leaf of the settings: about where it was. From the menu it starts on the open leaf, where A does no harm.
			if focus.has("rect"):
				var was: Vector2 = focus.rect.get_center()
				list.sort_custom(func(a, b): return a.rect.get_center().distance_to(was) < b.rect.get_center().distance_to(was))
				best = [list[0]]
			elif top.in_menu: best = list.filter(func(one): return is_same(one.get("key"), top.tabs[top.open]))
		found = best[0] if not best.is_empty() else list[0]
	# No room for the arrow between two things standing close together: the frame has to do.
	var arrow := Rect2(found.rect.position.x - 7 - 38, found.rect.get_center().y - 19, 38, 38)
	tight = list.any(func(one): return not is_same(one, found) and one.rect.intersects(arrow))
	var moved: bool = focus.is_empty() or found.rect.get_center().distance_to(focus.rect.get_center()) > 1.0
	focus = found
	if moved: point(found.rect.get_center())

func move(lean: Vector2) -> void:
	if focus.is_empty(): return
	var axis := 0 if absf(lean.x) > absf(lean.y) else 1
	var sense := signf(lean[axis])
	# In a list of settings there is nothing beside, so left and right change what is chosen.
	if axis == 0 and focus.has("turn") and beside:
		turn(int(sense))
		return
	var from: Rect2 = focus.rect
	var least := INF
	var found := {}
	var spare := INF
	var other := {}
	var top := page()
	# These pages are rows of things: aside means in the same row, and nothing far across the page is above or below.
	var rows := top is CrewScreen or top is PickScreen or top is PauseScreen
	for one in targets():
		var rect: Rect2 = one.rect
		var ahead := (rect.get_center()[axis] - from.get_center()[axis]) * sense
		if ahead < 6.0: continue
		var gap := (rect.position[axis] - from.end[axis]) if sense > 0 else (from.position[axis] - rect.end[axis])
		if gap < -minf(rect.size[axis], from.size[axis]) * 0.5: continue
		var side := maxf(0.0, maxf(rect.position[1 - axis] - from.end[1 - axis], from.position[1 - axis] - rect.end[1 - axis]))
		if rows and axis == 0 and side > 0.0: continue
		if top is CrewScreen and axis == 1:
			# Up and down never lead to another crew. Between a crew and what is under it: what is right there, otherwise the nearest row.
			var here: int = top.whose(from.get_center())
			var there: int = top.whose(rect.get_center())
			if here >= 0 and there >= 0 and here != there: continue
			if (here < 0 or there < 0) and side > 60.0:
				var row := maxf(0.0, gap) + side * 0.2
				if row < spare: spare = row; other = one
				continue
		var cost := maxf(0.0, gap) + side * 0.2 if top is PauseScreen and axis == 1 else maxf(0.0, gap) + side * (3.0 if axis == 0 else 1.6) + absf(rect.get_center()[1 - axis] - from.get_center()[1 - axis]) * 0.15
		if cost < least: least = cost; found = one
	if found.is_empty(): found = other
	if found.is_empty(): return
	focus = found
	point(found.rect.get_center())

## What is chosen: a frame that slides from one thing to the next, and an arrow beside it that needs no colour to be seen.
class PadFrame extends Control:
	var at := Rect2()
	var goal := Rect2()
	var arrow := true
	func clear() -> void:
		at = Rect2()
		goal = Rect2()
		hide()
		queue_redraw()
	func show_at(rect: Rect2, delta: float) -> void:
		goal = rect.grow(7) if rect.has_area() else Rect2()
		var ease_in := 1.0 - exp(-delta * 26.0)
		at = goal if not at.has_area() or not goal.has_area() else Rect2(at.position.lerp(goal.position, ease_in), at.size.lerp(goal.size, ease_in))
		visible = at.has_area()
		queue_redraw()
	func _draw() -> void:
		if not Pad.led() or not at.has_area(): return
		draw_rect(at, Color(Ui.INK, 0.6), false, 6.0)
		draw_rect(at, Ui.PAPER, false, 3.0)
		if not arrow: return
		var tip := Vector2(at.position.x - 9.0, at.get_center().y)
		for one in [[19.0, Ui.INK, 4.0], [13.0, Ui.PAPER, 0.0]]:
			draw_colored_polygon(PackedVector2Array([tip + Vector2(one[2], 0), tip + Vector2(-one[0] * 1.5, -one[0]), tip + Vector2(-one[0] * 1.5, one[0])]), one[1])
