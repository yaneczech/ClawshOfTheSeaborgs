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
var number := ""             # damage, in the corner of a tile
var key_hint := ""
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
	if look == "link": size.x = roundf(maxf(Ui.wide(caption, font_size, "head"), Ui.wide(sub, 24) if sub != "" else 0.0) + 56.0)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse: way = -1 if look == "dial" and event.position.x < size.y else 1

func _process(delta: float) -> void:
	glow = move_toward(glow, 1.0 if is_hovered() and not disabled else 0.0, delta * 8.0)
	queue_redraw()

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
			var on: bool = glow > 0.0 and way == side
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
	match look:
		"solid":
			ink = Ui.INK if hot or glow >= 0.5 else fore
			if disabled: ink = Color(fore, 0.55)
			elif hot: Ui.shine(self, rect, tint, 0.38 + 0.22 * glow, 26)
			Ui.plate(self, rect, Color(Ui.PANEL, 0.92) if disabled else (tint.lerp(tint.lightened(0.3), glow) if hot else Ui.RAISED.lerp(tint, glow)), Color(0, 0, 0, 0) if hot or disabled else edge(), true, 2.0)
		"quiet":
			Ui.plate(self, rect, Color(Ui.PANEL, 0.92) if disabled else Ui.RAISED.lerp(tint, glow), Color(0, 0, 0, 0) if disabled else edge(), false, 2.0)
			if glow >= 0.5: ink = Ui.INK
			if disabled: ink = Color(fore, 0.75 if icon_name == "" else 0.3)
		"link":
			Ui.plate(self, rect, Color(Ui.PANEL, 0.78).lerp(tint, glow), Color(Ui.LINE, 0.5) if disabled else edge(), false, 2.0)
			ink = Color(fore, 0.4) if disabled else (Ui.INK if glow >= 0.5 else fore)
	if icon_name != "" and caption == "":
		Ui.icon(self, icon_name, rect.get_center(), size.y * 0.24, Color(ink, 0.3 if disabled else 1.0))
		return
	# Two lines are set as one block: the same air above and below, less between them.
	var base := size.y * 0.5 + font_size * 0.35 - (0.0 if sub == "" else 16.0)
	Ui.text(self, rect.position + Vector2(0, base), caption, fit(caption, font_size, size.x - 24.0, "head"), ink, "head", HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if sub != "": Ui.text(self, rect.position + Vector2(0, base + 31.0), sub, 24, Color(ink, 0.8), "body", HORIZONTAL_ALIGNMENT_CENTER, size.x)

func draw_tile(rect: Rect2) -> void:
	var fade := 0.34 if disabled else 1.0
	var ink := Ui.INK if active else Color(Ui.PAPER, fade)
	if active: Ui.shine(self, rect, tint, 0.45, 18)
	Ui.plate(self, rect, tint if active else (Color(Ui.PANEL, 0.92) if disabled else Ui.RAISED.lerp(Ui.RAISED.lightened(0.16), glow)), Color(0, 0, 0, 0) if active or disabled else edge(), false, 2.0)
	var middle := Vector2(rect.size.x * 0.5, rect.position.y + rect.size.y * 0.40)
	if icon_name != "": Ui.icon(self, icon_name, middle, 27, ink)
	else: draw_rect(Rect2(middle - Vector2.ONE * 24, Vector2.ONE * 48), Color(Ui.PAPER, 0.16), false, 2.0)
	if key_hint != "": Ui.text(self, rect.position + Vector2(12, 28), key_hint, 20, Color(ink, ink.a * 0.7), "bold")
	if number != "":
		var room := maxf(32.0, Ui.wide(number, 26, "head") + 14.0)
		draw_rect(Rect2(rect.position + Vector2(rect.size.x - room, 0), Vector2(room, 34)), Color(Ui.RED, fade))
		Ui.text(self, rect.position + Vector2(rect.size.x - room, 27), number, 26, Color(Ui.PAPER, fade), "head", HORIZONTAL_ALIGNMENT_CENTER, room)
	Ui.text(self, rect.position + Vector2(0, rect.size.y - 14), sub, fit(sub, 26, rect.size.x - 16, "head"), ink, "head", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)

func draw_meter(rect: Rect2) -> void:
	var full := filled >= parts
	var lit := active or (full and hot)
	if lit: Ui.shine(self, rect, tint, 0.55 if active else 0.25 + 0.15 * sin(Time.get_ticks_msec() * 0.006), 22)
	Ui.plate(self, rect, tint if active else (Color(Ui.PANEL, 0.96) if disabled else Ui.RAISED.lerp(Ui.RAISED.lightened(0.16), glow)), Color(0, 0, 0, 0) if active or disabled else edge(), false, 2.0)
	var ink := Ui.INK if active else Color(Ui.PAPER, 1.0 if full else 0.6)
	if key_hint != "": Ui.text(self, rect.position + Vector2(12, 28), key_hint, 20, Color(ink, ink.a * 0.7), "bold")
	if icon_name != "": Ui.icon(self, icon_name, rect.position + Vector2(52, rect.size.y * 0.5), 20, ink)
	Ui.text(self, rect.position + Vector2(88, 33), caption, fit(caption, 28, rect.size.x - 104 - 104, "head"), ink, "head")
	Ui.text(self, rect.position + Vector2(rect.size.x - 116, 32), sub, fit(sub, 24, 100.0), ink, "bold", HORIZONTAL_ALIGNMENT_RIGHT, 100)
	Ui.gauge(self, Rect2(rect.position + Vector2(88, 44), Vector2(rect.size.x - 104, 10)), filled, parts, Ui.INK if active else tint, Color(Ui.INK if active else Ui.PAPER, 0.2), 4.0)

## Whatever can be clicked has a lit edge, and more of it under the mouse.
func edge() -> Color: return Color(Ui.AQUA, 0.42 + 0.58 * glow)

static func fit(line: String, wish: int, room: float, voice_kind := "bold") -> int:
	while wish > 14 and Ui.wide(line, wish, voice_kind) > room: wish -= 1
	return wish
