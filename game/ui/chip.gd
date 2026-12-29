class_name Chip
extends Button
## Every button in the game. `look`: solid (main action), quiet (outline-free
## secondary), link (a way out: an empty frame as wide as its words), tile (picture with a caption underneath),
## dial (one of several, turned by its arrows), switch (on and off) or meter
## (a tile lying down that fills up and only then can be used).

signal stepped(way: int)     # a dial was turned; anywhere but on the left arrow means forward

var look := "solid"
var caption := "":
	set(value):
		caption = value
		hug()
var sub := "":
	set(value):
		sub = value
		hug()
var icon_name := ""
var loud := false            # and whether somebody helps with it
var number := ""             # damage, in the corner of a tile
var key_hint := ""
var pad := ""                # the button of a gamepad that does the same, shown only when one is used
var held := 0.0             # how long it has been held, of 1
var font_size := 30
var active := false
var hot := false            # lights a solid button: this is the thing to do now
var tint := Ui.GOLD        # the accent; in a match the colour of whoever plays
var glow := 0.0
var way := 1
var filled := 0
var parts := 1

func _init(label := "", at := Vector2.ZERO, dimensions := Vector2(200, 64), new_look := "solid") -> void:
	position = at
	size = dimensions
	custom_minimum_size = Vector2(0, dimensions.y) if new_look == "link" else dimensions
	look = new_look
	caption = label
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(func(): if not disabled: Sfx.play("hover", 0.0, -10.0))
	pressed.connect(func(): Sfx.play("click", 0.05, -4.0); stepped.emit(way))

## A link is as wide as its words, also when they change later.
func hug() -> void:
	if look == "link": size.x = roundf(maxf(Ui.wide(caption, font_size, "head") + lead(), Ui.wide(sub, 24) if sub != "" else 0.0) + 56.0)

## The button of the gamepad is never bigger than the words beside it.
func badge() -> float: return clampf(font_size * 0.8, 26.0, 34.0)
func lead() -> float: return Glyph.wide(pad, badge()) + 12.0 if Pad.on and pad != "" else 0.0

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse: way = -1 if look == "dial" and event.position.x < size.y else 1

var padded := 0.0
func _process(delta: float) -> void:
	var now := lead()
	if now != padded:
		padded = now
		hug()
	glow = move_toward(glow, 1.0 if pointed() and not disabled else 0.0, delta * 8.0)
	queue_redraw()

## Under the mouse, or in the frame that stands for it.
func pointed() -> bool: return Pad.chosen == self if Pad.paging else is_hovered()

func _draw() -> void:
	var fore := Ui.PAPER
	var rect := Rect2(Vector2(0, 2.0 if button_pressed else 0.0), size)
	if look == "tile":
		draw_tile(rect)
		return
	if look == "meter":
		draw_meter(rect)
		return
	if look == "dial":
		Ui.plate(self, rect, Ui.RAISED, edge(), false, 2.0)
		for side in [-1, 1]:
			if pointed() and Pad.knob(self, Vector2(size.y * 0.5 if side < 0 else size.x - size.y * 0.5, rect.get_center().y), side): continue
			var on: bool = glow > 0.0 and (way == side or Pad.paging)
			Ui.arrow(self, Vector2(size.y * 0.5 if side < 0 else size.x - size.y * 0.5, rect.get_center().y), 11.0, side, Ui.AQUA.lerp(Ui.PAPER, glow if on else 0.0))
		Ui.text(self, rect.position + Vector2(size.y, size.y * 0.5 + font_size * 0.35), caption, fit(caption, font_size, size.x - size.y * 2, "head"), fore, "head", HORIZONTAL_ALIGNMENT_CENTER, size.x - size.y * 2)
		return
	if look == "switch":
		var box := Rect2(rect.position + Vector2(0, size.y * 0.5 - 14), Vector2(56, 28))
		if active: Ui.shine(self, box, tint, 0.35, 12)
		draw_rect(box, tint if active else Ui.RAISED)
		if not active: draw_rect(box.grow(-1), edge(), false, 2.0)
		draw_rect(Rect2(box.position + Vector2(32 if active else 4, 4), Vector2(20, 20)), Ui.INK if active else Ui.QUIET)
		Ui.text(self, rect.position + Vector2(76, size.y * 0.5 + font_size * 0.35), caption, font_size, (Ui.PAPER if active else Ui.QUIET).lerp(Ui.GOLD, glow))
		return
	var ink := fore
	# Led by a frame, only what it is on is filled; the main action keeps a golden edge.
	var lit := hot and (not Pad.paging or glow > 0.0)
	var rim := edge() if lit == hot else Color(tint, 0.9)
	match look:
		"solid":
			ink = Ui.INK if lit or glow >= 0.5 else fore
			if disabled: ink = Color(fore, 0.55)
			elif lit: Ui.shine(self, rect, tint, 0.38 + 0.22 * glow, 26)
			Ui.plate(self, rect, Color(Ui.PANEL, 0.92) if disabled else (tint.lerp(tint.lightened(0.3), glow) if lit else Ui.RAISED.lerp(tint, glow)), Color(0, 0, 0, 0) if lit or disabled else rim, true, 2.0 if lit == hot else 4.0)
		"quiet":
			Ui.plate(self, rect, Color(Ui.PANEL, 0.92) if disabled else Ui.RAISED.lerp(tint, glow), Color(0, 0, 0, 0) if disabled else edge(), false, 2.0)
			if glow >= 0.5: ink = Ui.INK
			if disabled: ink = Color(fore, 0.75 if icon_name == "" else 0.3)
			# One of several pages: this one is open.
			if active: draw_rect(Rect2(rect.position + Vector2(0, size.y - 6.0), Vector2(size.x, 6)), Ui.INK if glow >= 0.5 else Ui.GOLD)
		"link":
			Ui.plate(self, rect, Color(Ui.PANEL, 0.78).lerp(tint, glow), Color(Ui.LINE, 0.5) if disabled else edge(), false, 2.0)
			ink = Color(fore, 0.4) if disabled else (Ui.INK if glow >= 0.5 else fore)
	if icon_name != "" and caption == "":
		var both := Pad.on and pad != ""
		Ui.icon(self, icon_name, rect.get_center() + (Vector2(7, 7) if both else Vector2.ZERO), size.y * 0.24, Color(ink, 0.3 if disabled else 1.0))
		if both: Glyph.draw(self, pad, rect.position + Vector2(5 + Glyph.wide(pad, 24) * 0.5, 17), 24, 0.4 if disabled else 1.0)
		return
	# Two lines are set as one block: the same air above and below, less between them.
	var base := size.y * 0.5 + font_size * 0.35 - (0.0 if sub == "" else 16.0)
	var before := lead()
	var letters := fit(caption, font_size, size.x - 24.0 - before, "head")
	if held > 0.0: draw_rect(Rect2(rect.position + Vector2(0, size.y - 6.0), Vector2(size.x * held, 6)), Ui.PAPER if not lit else Ui.INK)
	if before > 0.0:
		# The button and the words are set as one line.
		var from := roundf((size.x - before - Ui.wide(caption, letters, "head")) * 0.5)
		Glyph.draw(self, pad, rect.position + Vector2(from + Glyph.wide(pad, badge()) * 0.5, base - font_size * 0.35), badge(), 0.5 if disabled else 1.0)
		Ui.text(self, rect.position + Vector2(from + before, base), caption, letters, ink, "head")
	else: Ui.text(self, rect.position + Vector2(0, base), caption, letters, ink, "head", HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if sub != "": Ui.text(self, rect.position + Vector2(0, base + 31.0), sub, 24, Color(ink, 0.8), "body", HORIZONTAL_ALIGNMENT_CENTER, size.x)

func draw_tile(rect: Rect2) -> void:
	var fade := 0.34 if disabled else 1.0
	var ink := Ui.INK if active else Color(Ui.PAPER, fade)
	if active: Ui.shine(self, rect, tint, 0.45, 18)
	Ui.plate(self, rect, tint if active else (Color(Ui.PANEL, 0.92) if disabled else Ui.RAISED.lerp(Ui.RAISED.lightened(0.16), glow)), Color(0, 0, 0, 0) if active or disabled else edge(), false, 2.0)
	var middle := Vector2(rect.size.x * 0.5, rect.position.y + rect.size.y * 0.40)
	if icon_name != "": Ui.icon(self, icon_name, middle, 27, ink)
	else: draw_rect(Rect2(middle - Vector2.ONE * 24, Vector2.ONE * 48), Color(Ui.PAPER, 0.16), false, 2.0)
	hint(rect, ink)
	if number != "":
		var room := maxf(32.0, Ui.wide(number, 26, "head") + 14.0)
		draw_rect(Rect2(rect.position + Vector2(rect.size.x - room, 0), Vector2(room, 34)), Color(BattleView.LOUD.darkened(0.25) if loud else Ui.RED, fade))
		Ui.text(self, rect.position + Vector2(rect.size.x - room, 27), number, 26, Color(Ui.PAPER, fade), "head", HORIZONTAL_ALIGNMENT_CENTER, room)
	Ui.text(self, rect.position + Vector2(0, rect.size.y - 14), sub, fit(sub, 26, rect.size.x - 16, "head"), ink, "head", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)

func draw_meter(rect: Rect2) -> void:
	var full := filled >= parts
	var lit := active or (full and hot)
	if lit: Ui.shine(self, rect, tint, 0.55 if active else 0.25 + 0.15 * sin(Time.get_ticks_msec() * 0.006), 22)
	Ui.plate(self, rect, tint if active else (Color(Ui.PANEL, 0.96) if disabled else Ui.RAISED.lerp(Ui.RAISED.lightened(0.16), glow)), Color(0, 0, 0, 0) if active or disabled else edge(), false, 2.0)
	var ink := Ui.INK if active else Color(Ui.PAPER, 1.0 if full else 0.6)
	hint(rect, ink)
	if icon_name != "": Ui.icon(self, icon_name, rect.position + Vector2(64 if Pad.on and pad != "" else 52, rect.size.y * 0.5), 18 if Pad.on and pad != "" else 20, ink)
	Ui.text(self, rect.position + Vector2(88, 33), caption, fit(caption, 28, rect.size.x - 104 - 104, "head"), ink, "head")
	Ui.text(self, rect.position + Vector2(rect.size.x - 116, 32), sub, fit(sub, 24, 100.0), ink, "bold", HORIZONTAL_ALIGNMENT_RIGHT, 100)
	Ui.gauge(self, Rect2(rect.position + Vector2(88, 44), Vector2(rect.size.x - 104, 10)), filled, parts, Ui.INK if active else tint, Color(Ui.INK if active else Ui.PAPER, 0.2), 4.0)

## What else does the same: a key, or a button of the gamepad.
func hint(rect: Rect2, ink: Color) -> void:
	if Pad.on and pad != "": Glyph.draw(self, pad, rect.position + Vector2(5 + Glyph.wide(pad, 24) * 0.5, 17), 24 if look == "tile" else 22, 0.45 if disabled else 1.0)
	elif key_hint != "": Ui.text(self, rect.position + Vector2(12, 28), key_hint, 20, Color(ink, ink.a * 0.7), "bold")

## Whatever can be clicked has a lit edge, and more of it under the mouse.
func edge() -> Color: return Color(Ui.AQUA, 0.42 + 0.58 * glow)

## Buttons that belong together speak equally loud: all as big as the longest words among them allow.
static func level(chips: Array, wish: int) -> void:
	for chip in chips: wish = mini(wish, fit(chip.caption, wish, chip.size.x - 24.0 - chip.lead(), "head"))
	for chip in chips: chip.font_size = wish

static func fit(line: String, wish: int, room: float, voice_kind := "bold") -> int:
	while wish > 14 and Ui.wide(line, wish, voice_kind) > room: wish -= 1
	return wish
