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

func _ready() -> void:
	layer = 60
	process_priority = 10              # after the pages have laid themselves out
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	frame.clear()
	Input.joy_connection_changed.connect(plugged)
	steam.start()
	get_window().focus_exited.connect(func(): if not awake(): let_go())

func _exit_tree() -> void:
	leave()
	steam.stop()

## The one in hand is gone, perhaps an empty battery: a match at one computer waits.
func plugged(device: int, there: bool) -> void:
	if only >= 0 and device < only: return
	refresh_layout()
	if there:
		if app.overlay is PauseScreen: app.overlay.lost = false
		return
	if not on or device != hand: return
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

## How the gamepad shakes in the hand: weak and strong motor of 1, for so many seconds.
const FEEL := {"select": [0.18, 0.0, 0.05], "hit": [0.35, 0.25, 0.12], "snap": [0.45, 0.0, 0.06], "tear": [0.6, 0.9, 0.16], "bump": [0.2, 0.8, 0.26], "bang": [1.0, 1.0, 0.5]}

static func feel(what: String) -> void:
	if not on or buzz <= 0.0: return
	if OS.has_environment("SEABORGS_TEST"): felt.append(what)
	if what == "fall":
		# Weaker and weaker on the way down.
		for i in 4: later(i * 0.13, [0.1, 0.7 - i * 0.18, 0.14])
	elif what == "snap": for i in 2: later(i * 0.12, FEEL.snap)
	else: later(0.0, FEEL[what])

static func later(wait_for: float, how: Array) -> void:
	var whose := hand
	var steam_handle: int = steam.active_handle
	if wait_for > 0.0: await Engine.get_main_loop().create_timer(wait_for, true, false, true).timeout
	if on and whose == hand:
		if hand == STEAM_HAND:
			if steam_handle == steam.active_handle: steam.rumble(how[0] * buzz, how[1] * buzz, how[2])
		else: Input.start_joy_vibration(whose, how[0] * buzz, how[1] * buzz, how[2])

func _input(event: InputEvent) -> void:
	if steam.overlay_active:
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
		if absf(event.axis_value) > PUSHED: take(event.device)
		elif event.device != hand: return        # another one that lies on the table and drifts
		var before: float = axes.get(event.axis, 0.0)
		axes[event.axis] = event.axis_value
		for one in [[JOY_AXIS_TRIGGER_LEFT, "lt"], [JOY_AXIS_TRIGGER_RIGHT, "rt"]]:
			if event.axis != one[0]: continue
			if before <= PUSHED and event.axis_value > PUSHED: press(one[1], true)
			elif down.get(one[1], false) and event.axis_value < LET_GO: press(one[1], false)
	elif event.device != POINTER:
		if led() and ((event is InputEventMouseMotion and event.relative.length() > 2.0) or (event is InputEventMouseButton and event.pressed)): leave()
		elif event is InputEventKey and event.pressed:
			if on: leave()
			type(event)

const ARROWS := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}

static func led() -> bool: return on or keys

## The keyboard on a page: arrows lead the frame, Enter takes what is in it, Q and E turn it over.
func type(event: InputEventKey) -> void:
	if app.swapping or event.alt_pressed or event.ctrl_pressed or event.meta_pressed: return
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
func awake() -> bool: return not steam.overlay_active and (get_window().has_focus() or OS.has_environment("SEABORGS_TEST"))

func take(device: int) -> void:
	if device != STEAM_HAND and steam.native():
		steam.rumble(0.0, 0.0, 0.0)
		steam.clear()
	if device != hand: let_go()                  # what the other one holds is nobody's any more
	hand = device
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
		if hand == STEAM_HAND: steam.rumble(0.0, 0.0, 0.0)
		else: Input.stop_joy_vibration(hand)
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
		steam_overlay_open = false
	return steam_overlay_open

func _process(delta: float) -> void:
	steam.poll(self, delta / maxf(Engine.time_scale, 0.01))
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
		board.process(real)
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
	if playing: board.step(lean, fresh)
	else: move(lean)

func press(key: String, now: bool) -> void:
	var was: bool = down.get(key, false)
	down[key] = now
	# Let go and pressed again within one frame is still a new press.
	if key == "view" and not now and board != null and is_instance_valid(board.view): board.calm()
	if not now or was or app.swapping: return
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
			if top is PauseScreen: top.flip(-1 if key == "lb" else 1)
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
	if list.is_empty():
		if not focus.is_empty(): point(Vector2(-50, -50))
		focus = {}
		chosen = null
		frame.clear()
		return
	var found := {}
	if focus.has("key"): for one in list: if is_same(one.get("key"), focus.key): found = one
	if found.is_empty() and focus.has("rect"):
		var near := 90.0
		for one in list:
			var far: float = one.rect.get_center().distance_to(focus.rect.get_center())
			if far < near and not one.has("key"): near = far; found = one
	if found.is_empty():
		# A removed/hidden target cannot be the starting point of an animation.
		if not focus.is_empty(): frame.clear()
		var best := list.filter(func(one): return one.get("best", false))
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
	for one in targets():
		var rect: Rect2 = one.rect
		var ahead := (rect.get_center()[axis] - from.get_center()[axis]) * sense
		if ahead < 6.0: continue
		var gap := (rect.position[axis] - from.end[axis]) if sense > 0 else (from.position[axis] - rect.end[axis])
		if gap < -minf(rect.size[axis], from.size[axis]) * 0.5: continue
		var side := maxf(0.0, maxf(rect.position[1 - axis] - from.end[1 - axis], from.position[1 - axis] - rect.end[1 - axis]))
		var cost := maxf(0.0, gap) + side * (3.0 if axis == 0 else 1.6) + absf(rect.get_center()[1 - axis] - from.get_center()[1 - axis]) * 0.15
		if cost < least: least = cost; found = one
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
