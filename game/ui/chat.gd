class_name Chat
extends Control
## Talking to friends in a game over the network, from the first meeting to the result. A button with a list behind it;
## what comes while the list is closed shows up beside the button for a while and never takes a click from the board.

const WIDE := 500.0
const BUTTON := 64.0
const TALL := 44.0            # a ready-made line
const GAP := 8.0
const SEEN := 7000            # ms
const KEPT := 80
const FACE := 44.0
const FACE_GAP := 3.0
const FACE_COLS := 10
const FLOW := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE

static var writing := false          # letters belong to the chat, not to the board
static var taken: Array[Rect2] = []  # where the balloons over the board must not be
var app: Node
var lines: Array[Dictionary] = []    # {"who", "line", "at"}
var seats := {}                      # who -> which colour they wear
var spoken := {}                     # who -> when they said something lately
var open := false
var unread := 0
var hint := 0                        # until when it says that somebody writes too fast
var back := 0                        # how many lines the list is turned back
var button := Chip.new("", Vector2.ZERO, Vector2(BUTTON, BUTTON), "quiet")
var sheet := Sheet.new()
var field := LineEdit.new()
var write_chip := Composer.new(Words.CHAT.write)
var steam_typing := false
var send := Chip.new(Words.CHAT.send, Vector2.ZERO, Vector2(120, 56), "quiet")
var mute := Chip.new(Words.CHAT.mute, Vector2.ZERO, Vector2(168, 44), "switch")
var close_chip := Chip.new(Words.CHAT.close, Vector2.ZERO, Vector2(140, 44), "quiet")
var older := Chip.new(Words.CHAT.older, Vector2.ZERO, Vector2(150, 40), "quiet")
var newer := Chip.new(Words.CHAT.newer, Vector2.ZERO, Vector2(150, 40), "quiet")
var phrases: Array[Chip] = []
var faces: Array[Chip] = []
static var mixed: FontVariation
static var pictures: FontFile

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	button.icon_name = "chat"
	button.pressed.connect(toggle)
	add_child(button)
	sheet.chat = self
	sheet.mouse_filter = MOUSE_FILTER_STOP
	add_child(sheet)
	for i in Link.PHRASES:
		var chip := Chip.new("", Vector2.ZERO, Vector2((WIDE - 32 - GAP) * 0.5, TALL), "quiet")
		chip.font_size = 24
		chip.pressed.connect(func(): utter({"quick": i}))
		sheet.add_child(chip)
		phrases.append(chip)
	for i in Link.FACES:
		var face := Face.new(i)
		face.pressed.connect(func(): show_face(i))
		sheet.add_child(face)
		faces.append(face)
	field.max_length = Link.LONG
	field.keep_editing_on_text_submit = true
	field.context_menu_enabled = false
	field.add_theme_font_override("font", letters())
	field.add_theme_font_size_override("font_size", 26)
	field.add_theme_color_override("font_color", Ui.PAPER)
	field.add_theme_color_override("font_placeholder_color", Color(Ui.QUIET, 0.7))
	field.add_theme_color_override("caret_color", Ui.AQUA)
	for state in ["normal", "focus", "read_only"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Ui.INK
		box.border_color = Ui.AQUA if state == "focus" else Color(Ui.AQUA, 0.45)
		box.set_border_width_all(2)
		box.content_margin_left = 16
		box.content_margin_right = 16
		field.add_theme_stylebox_override(state, box)
	field.text_submitted.connect(func(_t): submit())
	sheet.add_child(field)
	write_chip.font_size = 24
	write_chip.pressed.connect(write_with_pad)
	sheet.add_child(write_chip)
	send.font_size = 26
	send.pressed.connect(submit)
	sheet.add_child(send)
	mute.font_size = 24
	mute.pressed.connect(func(): mute.active = not mute.active)
	sheet.add_child(mute)
	close_chip.font_size = 24
	close_chip.pad = "b"
	close_chip.pressed.connect(shut)
	sheet.add_child(close_chip)
	for control in [older, newer]:
		control.font_size = 22
		sheet.add_child(control)
	older.pad = "lb"
	newer.pad = "rb"
	older.pressed.connect(func(): leaf(1))
	newer.pressed.connect(func(): leaf(-1))

## Is there anybody to talk to?
func ready_to_talk() -> bool: return app.link != null and app.link.count > 0 and not app.link.waiting

func playing() -> bool: return app.battle_view != null

func toggle() -> void:
	if open: shut()
	elif ready_to_talk() and app.overlay == null:
		open = true
		writing = true
		app.pad.let_go()
		app.pad.reset_focus()
		if playing():
			app.battle_view.let_go()
			app.battle_view.drag_orbit = false
		unread = 0
		back = 0
		if not Pad.on: field.grab_focus.call_deferred()

func shut() -> void:
	if not open and not steam_typing: return
	open = false
	writing = false
	if steam_typing:
		steam_typing = false
		if Pad.steam.initialized and Pad.steam.api.has_method("dismissGamepadTextInput"): Pad.steam.api.dismissGamepadTextInput()
	field.release_focus()
	app.pad.let_go()
	app.pad.reset_focus()

func write_with_pad() -> void:
	if not open or steam_typing: return
	var api = Pad.steam.api
	if Pad.steam.initialized and api != null and api.has_method("showGamepadTextInput") and api.has_signal("gamepad_text_input_dismissed"):
		if not api.gamepad_text_input_dismissed.is_connected(steam_text_dismissed): api.gamepad_text_input_dismissed.connect(steam_text_dismissed, CONNECT_ONE_SHOT)
		steam_typing = true
		if api.showGamepadTextInput(0, 0, Words.CHAT.write, Link.LONG, field.text): return
		steam_typing = false
		if api.gamepad_text_input_dismissed.is_connected(steam_text_dismissed): api.gamepad_text_input_dismissed.disconnect(steam_text_dismissed)
	# Physical keyboard, or the system virtual keyboard on platforms that offer one.
	app.pad.leave()
	field.grab_focus()

func steam_text_dismissed(submitted: bool, entered_text: String, _app_id: int) -> void:
	var was_typing := steam_typing
	steam_typing = false
	if not was_typing or not open or not submitted: return
	field.text = Link.clean(entered_text)
	submit()


func forget() -> void:
	shut()
	lines.clear()
	seats.clear()
	spoken.clear()
	unread = 0
	field.text = ""

func submit() -> void:
	var text := Link.clean(field.text)
	if text == "": shut()
	elif utter({"text": text}): field.text = ""

## A picture alone is said at once; in the middle of a sentence it goes where the caret is.
func show_face(which: int) -> void:
	var face := String.chr(Link.EMOJI + which)
	if field.text.strip_edges() == "": utter({"text": face})
	else:
		field.insert_text_at_caret(face)
		if not Pad.on: field.grab_focus()

## Says something to everybody. During a match the list closes, so that the keys belong to the board again.
func utter(message: Dictionary) -> bool:
	var said := Link.fair_say(message)
	if not ready_to_talk() or said.is_empty(): return false
	if not may(app.link.me):
		hint = Time.get_ticks_msec() + 2500
		Sfx.play("deny", 0.0, -10.0)
		return false
	app.link.tell(said.merged({"t": "say", "who": app.link.me}))
	add(app.link.me, said)
	back = 0
	if playing():
		app.battle_view.stir()
		shut()
	return true

## Nobody may flood the others; the host counts for everybody.
func may(who: int, most := 6) -> bool:
	var now := Time.get_ticks_msec()
	spoken[who] = spoken.get(who, []).filter(func(at): return now - at < 8000)
	if spoken[who].size() >= most: return false
	spoken[who].append(now)
	return true

## Something came: from a guest at the host, or from the host, who passes on what the others say.
func hear(from: int, message: Dictionary) -> void:
	var said := Link.fair_say(message)
	if said.is_empty(): return
	var who := from
	if app.link.hosting:
		if not may(from, 8): return      # a little more than they allow themselves: lines may come in a bunch
		app.link.tell(said.merged({"t": "say", "who": from}), from)
	else:
		if not Link.whole(message.get("who"), 0, Link.MOST) or message.who == app.link.me: return
		who = message.who
	add(who, said)
	if mute.active or open: return
	unread += 1
	Sfx.play("pop", 0.04, -8.0)

func add(who: int, said: Dictionary) -> void:
	lines.append({"who": who, "line": Words.CHAT.quick[said.quick] if said.has("quick") else said.text, "at": Time.get_ticks_msec(), "mine": who == app.link.me})
	if lines.size() > KEPT: lines.pop_front()
	if back > 0: back = mini(back + 1, lines.size() - 1)

func name_of(who: int) -> String:
	if app.link != null and who == app.link.me: return Words.NET.you
	return Words.NET.boss if who == 0 else Words.NET.friend % who

## The colour of whatever they play with; before a match the one they have in the list of friends.
func look_of(who: int) -> int: return seats.get(who, who)

func learn_seats() -> void:
	var owners: Array = []
	if playing(): owners = app.battle_view.owners
	elif is_instance_valid(app.scene) and app.scene is CrewScreen: owners = app.scene.owners
	elif is_instance_valid(app.scene) and app.scene is NetScreen: seats.clear()
	for who in Link.MOST + 1: if owners.has(who): seats[who] = owners.find(who)

func _process(_delta: float) -> void:
	visible = ready_to_talk()
	if not visible or app.overlay != null or app.swapping:
		if open: shut()
	taken.clear()
	if not visible: return
	learn_seats()
	# Over the board it grows with everything else there.
	var times := BattleHud.LARGE if BattleHud.large and playing() else 1.0
	if not is_equal_approx(scale.x, times): grow(times)
	button.pad = "l3" if Pad.steam.native() and not Pad.steam.button_origins("l3").is_empty() else ("ls" if not Pad.steam.native() else "")
	button.key_hint = "T"
	button.active = open
	if playing(): button.position = Vector2(BattleHud.RIM + BattleHud.COLUMN + GAP, size.y - BattleHud.RIM - BUTTON)
	else: button.position = Vector2(Ui.frame(size).end.x - Ui.MAIN.x - 32 - BUTTON, size.y - Ui.FOOT + (Ui.MAIN.y - BUTTON) * 0.5)
	sheet.visible = open
	writing = open
	arrange()
	if playing():
		taken.append(Rect2(button.position, button.size))
		if open: taken.append(Rect2(sheet.position, sheet.size))
		else: for one in toasts(): taken.append(one[0])
	queue_redraw()
	sheet.queue_redraw()

func grow(times: float) -> void:
	anchor_right = 1.0 / times
	anchor_bottom = 1.0 / times
	offset_right = 0.0
	offset_bottom = 0.0
	scale = Vector2.ONE * times

func arrange() -> void:
	sheet.size = Vector2(WIDE, minf(760, button.position.y - GAP - BattleHud.RIM))
	sheet.position = Vector2(button.position.x if playing() else button.position.x + BUTTON - WIDE, button.position.y - GAP - sheet.size.y)
	mute.caption = Words.CHAT.mute
	mute.position = Vector2(140, 10)
	mute.tooltip_text = Words.CHAT.mute_hint
	close_chip.position = Vector2(WIDE - 16 - close_chip.size.x, 10)
	close_chip.caption = Words.CHAT.close
	close_chip.tooltip_text = Words.CHAT.close + " (Esc)"
	older.caption = Words.CHAT.older
	newer.caption = Words.CHAT.newer
	older.position = Vector2(16, 68)
	newer.position = Vector2(WIDE - 16 - newer.size.x, 68)
	older.visible = lines.size() > 1
	newer.visible = older.visible
	older.disabled = back >= lines.size() - 1
	newer.disabled = back <= 0
	send.caption = Words.CHAT.send
	send.disabled = field.text.strip_edges().is_empty()
	send.position = Vector2(WIDE - 16 - send.size.x, sheet.size.y - 16 - 56)
	field.placeholder_text = Words.CHAT.write
	field.position = Vector2(16, send.position.y)
	field.size = Vector2(send.position.x - 16 - GAP, 56)
	write_chip.position = field.position
	write_chip.size = field.size
	write_chip.visible = open and Pad.on and not field.has_focus()
	write_chip.caption = field.text if field.text != "" else Words.CHAT.write
	var top := phrases_top()
	for i in phrases.size():
		phrases[i].caption = Words.CHAT.quick[i]
		phrases[i].hot = i == 0
		phrases[i].position = Vector2(16 + i % 2 * (phrases[i].size.x + GAP), top + i / 2 * (TALL + GAP))

	for i in faces.size():
		faces[i].position = Vector2(16 + i % FACE_COLS * (FACE + FACE_GAP), faces_top() + i / FACE_COLS * (FACE + FACE_GAP))
		faces[i].tooltip_text = Words.CHAT.faces[i]

func face_label() -> String:
	for face in faces:
		if face.pointed(): return Words.CHAT.faces[face.which]
	return Words.CHAT.emoji

## Turns the list back to what was said before.
func leaf(way: int) -> void: back = clampi(back + way, 0, maxi(0, lines.size() - 1))

func phrases_top() -> float: return sheet.size.y - 16 - 56 - 32 - Link.PHRASES / 2 * (TALL + GAP) + GAP
func faces_top() -> float: return phrases_top() - 16 - ceili(float(Link.FACES) / FACE_COLS) * (FACE + FACE_GAP) + FACE_GAP

func _input(event: InputEvent) -> void:
	if not open or steam_typing: return
	if event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_ESCAPE:
			shut()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
			leaf(1 if event.physical_keycode == KEY_PAGEUP else -1)
			get_viewport().set_input_as_handled()
		# After a click on something else the letters still go to the field.
		elif event.unicode > 32 and not field.has_focus() and not Pad.led(): field.grab_focus()
	elif event is InputEventMouseButton and event.pressed and event.device != Pad.POINTER:
		var at: Vector2 = event.position / scale.x
		if not Rect2(sheet.position, sheet.size).has_point(at):
			if Rect2(button.position, button.size).has_point(at): return
			if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]: shut()
			get_viewport().set_input_as_handled()
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			leaf(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
			get_viewport().set_input_as_handled()

# --- drawing ------------------------------------------------------------------------------

## The letters of the game together with the pictures.
static func letters() -> Font:
	if mixed == null:
		mixed = FontVariation.new()
		mixed.base_font = Ui.font()
		pictures = load("res://game/assets/emoji/emoji.fnt")
		mixed.fallbacks = [pictures]
	return mixed

static func picture(on: CanvasItem, which: int, rect: Rect2, fade := 1.0) -> void:
	letters()
	# The font calls its height of 48 dots size 36.
	var tall := roundi(rect.size.y * 0.75)
	on.draw_char(pictures, rect.position + Vector2(0, pictures.get_ascent(tall)), String.chr(Link.EMOJI + which), tall, Color(1, 1, 1, fade))

## How many pictures, when there is nothing else and only a few: they are drawn bigger.
static func lone(line: String) -> int:
	if line.length() > 4: return 0
	for i in line.length(): if line.unicode_at(i) < Link.EMOJI or line.unicode_at(i) >= Link.EMOJI + Link.FACES: return 0
	return line.length()

static func area(line: String, room: float) -> Vector2:
	if lone(line) > 0: return Vector2(lone(line) * 72 - 8, 68)
	return letters().get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, room, 24, -1, FLOW)

static func put(on: CanvasItem, at: Vector2, line: String, room: float, color: Color) -> void:
	if lone(line) > 0:
		for i in line.length(): picture(on, line.unicode_at(i) - Link.EMOJI, Rect2(at + Vector2(i * 72, 2), Vector2(64, 64)), color.a)
		return
	on.draw_multiline_string(letters(), at + Vector2(0, 24), line, HORIZONTAL_ALIGNMENT_LEFT, room, 24, -1, color, FLOW)

func signed(on: CanvasItem, at: Vector2, who: int, fade := 1.0) -> void:
	var tone: Color = Color(Ui.SIDES[look_of(who)], fade)
	Ui.icon(on, Ui.MARKS[look_of(who)], at + Vector2(10, 14), 9, tone)
	Ui.text(on, at + Vector2(28, 22), name_of(who), 24, tone, "head")

## The newest ones, from below: [Rect2, line, how visible].
func toasts() -> Array:
	var list := []
	if open: return list
	var now := Time.get_ticks_msec()
	var below := button.position.y - GAP if playing() else button.position.y + BUTTON
	for i in range(lines.size() - 1, -1, -1):
		var one: Dictionary = lines[i]
		var age: int = now - one.at
		if age > SEEN or list.size() >= (3 if playing() else 1): break
		if mute.active and not one.mine: continue
		var most := 408.0 if playing() else 560.0
		var words := area(one.line, most)
		var wide := ceilf(maxf(words.x, 28 + Ui.wide(name_of(one.who), 24, "head"))) + 32.0
		var tall := words.y + 48.0
		var x := button.position.x if playing() else button.position.x - 16 - wide
		list.append([Rect2(x, below - tall, wide, tall), one, minf(1.0, minf(age / 120.0, (SEEN - age) / 400.0))])
		below -= tall + GAP
	return list

func _draw() -> void:
	for one in toasts():
		var rect: Rect2 = one[0]
		Ui.plate(self, rect, Color(Ui.PANEL, 0.96 * one[2]), Color(0, 0, 0, 0), false)
		draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), Color(Ui.SIDES[look_of(one[1].who)], one[2]))
		signed(self, rect.position + Vector2(16, 8), one[1].who, one[2])
		put(self, rect.position + Vector2(16, 36), one[1].line, rect.size.x - 32, Color(Ui.PAPER, one[2]))

class Sheet extends Control:
	var chat: Chat
	func _draw() -> void:
		Ui.plate(self, Rect2(Vector2.ZERO, size), Color(Ui.PANEL, 0.98), Color(Ui.LINE, 0.8), false, 2.0)
		draw_rect(Rect2(0, 0, size.x, 4), Ui.AQUA)
		Ui.text(self, Vector2(16, 44), Words.CHAT.title, 34, Ui.PAPER, "head")
		var top := 120.0 if chat.older.visible else 68.0
		var y := chat.faces_top() - 44.0
		Ui.rule(self, Vector2(16, top - 6), size.x - 32, Ui.LINE, 1.0)
		Ui.rule(self, Vector2(16, y), size.x - 32, Ui.LINE, 1.0)
		Ui.text(self, Vector2(16, y + 28), chat.face_label(), 22, Ui.QUIET)
		Ui.rule(self, Vector2(16, chat.field.position.y - 16), size.x - 32, Ui.LINE, 1.0)
		if Time.get_ticks_msec() < chat.hint:
			Ui.text(self, Vector2(16, y - 12), Words.CHAT.fast, 24, Ui.RED.lightened(0.25), "bold")
			y -= 36
		y -= 8
		if chat.lines.is_empty(): Ui.block(self, Vector2(16, top + 34), Words.by(Words.CHAT.empty), size.x - 32, 24, Ui.QUIET)
		# From the newest one up, as many as there is room for.
		for i in range(chat.lines.size() - 1 - chat.back, -1, -1):
			var one: Dictionary = chat.lines[i]
			var follows: bool = i > 0 and chat.lines[i - 1].who == one.who
			var tall := Chat.area(one.line, size.x - 32).y + (4.0 if follows else 38.0)
			# The first one that is shown says whose it is.
			if follows and y - tall - Chat.area(chat.lines[i - 1].line, size.x - 32).y - 38.0 < top:
				follows = false
				tall += 34.0
			if y - tall < top: break
			y -= tall
			if not follows: chat.signed(self, Vector2(16, y + 6), one.who)
			Chat.put(self, Vector2(16, y + (2.0 if follows else 34.0)), one.line, size.x - 32, Ui.PAPER)

## Controller focus for the editor: it looks like the same text field as on a keyboard.
class Composer extends Chip:
	func _init(label: String) -> void:
		super(label, Vector2.ZERO, Vector2(280, 56), "quiet")
	func _draw() -> void:
		var area := Rect2(Vector2.ZERO, size)
		Ui.plate(self, area, Ui.INK, Color(Ui.AQUA, 0.45).lerp(Ui.AQUA, glow), false, 2.0)
		var placeholder: bool = caption == Words.CHAT.write
		var ink := Ui.QUIET if placeholder else Ui.PAPER
		var shown := caption
		var font := Chat.letters()
		while shown.length() > 1 and font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x > size.x - 36:
			shown = shown.left(shown.length() - 2) + "…"
		draw_string(font, Vector2(16, size.y * 0.5 + 9), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)

## One picture to click on.
class Face extends Chip:
	var which := 0
	func _init(number: int) -> void:
		super("", Vector2.ZERO, Vector2(FACE, FACE), "quiet")
		which = number
	func _draw() -> void:
		if glow > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.AQUA, 0.25 * glow))
		var side := FACE if glow > 0.5 else 40.0
		Chat.picture(self, which, Rect2((size - Vector2.ONE * side) * 0.5 + Vector2(0, 2 if button_pressed else 0), Vector2.ONE * side))

## How many lines wait, on the corner of the button. The button draws itself later, so this is a child of it.
class Badge extends Control:
	var chat: Chat
	func _process(_delta: float) -> void: queue_redraw()
	func _draw() -> void:
		if chat.unread == 0: return
		var count := str(chat.unread) if chat.unread < 10 else "9+"
		var room := maxf(28.0, Ui.wide(count, 24, "head") + 14.0)
		draw_rect(Rect2(BUTTON - room + 6, -8, room, 28), Ui.GOLD)
		Ui.text(self, Vector2(BUTTON - room + 6, 14), count, 24, Ui.INK, "head", HORIZONTAL_ALIGNMENT_CENTER, room)

func _enter_tree() -> void:
	var badge := Badge.new()
	badge.chat = self
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	button.add_child(badge)
