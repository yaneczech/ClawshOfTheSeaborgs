class_name PadScreen
extends Control
## The gamepad that is plugged in: its outline and what every button does. Whatever is held lights up,
## so nothing here is chosen by a frame; only B and the menu button lead back.

signal closed
var app: Node
var done: Chip
## Where the buttons sit on the outlines in PadShape.
const SPOTS := [
	{"ls": Vector2(-215, -139), "dpad": Vector2(-110, 21), "rs": Vector2(108, 27), "face": Vector2(223, -139), "view": Vector2(-58, -140), "menu": Vector2(66, -139)},
	{"ls": Vector2(-140, 60), "dpad": Vector2(-276, -62), "rs": Vector2(140, 60), "face": Vector2(276, -62), "view": Vector2(-174, -146), "menu": Vector2(174, -146)}]
const REACH := [60.0, 65.0]    # from the middle of the four buttons to each of them
const CROSS := [124.0, 128.0]
const FACE := {"a": Vector2(0, 1), "b": Vector2(1, 0), "x": Vector2(-1, 0), "y": Vector2(0, -1)}
## What is written beside, from the top down; two buttons in one line do the same thing.
const LEFT := [["lt", "lb", "ls", "dpad"], ["lt", "lb", "dpad", "ls"]]
const RIGHT := ["rt", "rb", "y  x", "b", "a", "rs"]

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	done = SeaPage.main_chip(Words.PAUSE.done)
	done.pad = "b"
	done.pressed.connect(func(): closed.emit())
	add_child(done)

func _process(_delta: float) -> void:
	var area := Ui.frame(size)
	done.position = Vector2(area.end.x - done.size.x, size.y - Ui.FOOT)
	queue_redraw()

func middle() -> Vector2: return Vector2(size.x * 0.5, Ui.TOP + 408).round()

func spot(key: String) -> Vector2:
	if FACE.has(key): return middle() + SPOTS[Pad.brand].face + FACE[key] * REACH[Pad.brand]
	if key in ["lb", "lt", "rb", "rt"]:
		# The outer end: the line to the words starts there.
		var at := Vector2.ZERO
		for one in part(key):
			if absf(one.x) > absf(at.x): at = one
		return middle() + at
	return middle() + SPOTS[Pad.brand][key]

## The left bumper and trigger are drawn, the right ones are their mirror.
func part(key: String) -> PackedVector2Array:
	var line: PackedVector2Array = (PadShape.LB if key[1] == "b" else PadShape.LT)[Pad.brand]
	return line if key[0] == "l" else line * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)

func plate(line: PackedVector2Array, fill: Color, rim: Color, thick: float) -> void:
	draw_colored_polygon(line, fill)
	var ring := line.duplicate()
	ring.append(line[0])
	draw_polyline(ring, rim, thick, true)

func held(key: String) -> bool:
	var pad: Pad = app.pad
	match key:
		"dpad": return Pad.CROSS.keys().any(func(one): return pad.down.get(one, false))
		"ls": return pad.down.get("l3", false) or pad.stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y).length() > 0.3
		"rs": return pad.down.get("r3", false) or pad.stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y).length() > 0.3
	return pad.down.get(key, false)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Ui.INK)
	var area := Ui.frame(size)
	Ui.neon(self, Vector2(area.position.x - 4, 136), Words.PAUSE.pad, 96)
	Ui.text(self, Vector2(area.position.x, 132), title(), 26, Ui.MUTED, "body", HORIZONTAL_ALIGNMENT_RIGHT, area.size.x)
	Ui.text(self, Vector2(area.position.x, size.y - Ui.FOOT + 58), Words.PAUSE.pad_try, 26, Ui.MUTED)
	draw_set_transform(middle())
	# On one of them the bumpers look out from behind, on the other they lie on top.
	if Pad.brand == 1: plate(PadShape.BODY[1], Ui.PANEL, Color(Ui.PAPER, 0.8), 3.0)
	for key in ["lt", "rt", "lb", "rb"]: plate(part(key), Ui.GOLD if held(key) else Ui.RAISED, Color(Ui.PAPER, 0.6), 2.0)
	if Pad.brand == 0: plate(PadShape.BRIDGE[0], Ui.INK, Color(Ui.PAPER, 0.35), 2.0)
	if Pad.brand == 0: plate(PadShape.BODY[0], Ui.PANEL, Color(Ui.PAPER, 0.8), 3.0)
	draw_set_transform(Vector2.ZERO)
	if Pad.brand == 1:
		var touch := StyleBoxFlat.new()
		touch.bg_color = Color(Ui.RAISED, 0.8)
		touch.border_color = Color(Ui.PAPER, 0.35)
		touch.set_border_width_all(2)
		touch.corner_radius_bottom_left = 16
		touch.corner_radius_bottom_right = 16
		touch.draw(get_canvas_item(), Rect2(middle() + Vector2(-147, -212), Vector2(294, 181)))
	leaders(area)
	for key in ["ls", "rs"]: stick(key)
	for key in ["dpad", "a", "b", "x", "y", "view", "menu"]:
		var tall: float = {"dpad": CROSS[Pad.brand], "view": 42.0, "menu": 42.0}.get(key, 56.0)
		if Glyph.word(key) != "": tall = 22.0
		if held(key): draw_circle(spot(key), tall * 0.5 + 8, Ui.GOLD, true, -1.0, true)
		Glyph.draw(self, key, spot(key), tall)

func title() -> String:
	var there := Input.get_connected_joypads()
	return Input.get_joy_name(there[0]) if not there.is_empty() else Words.PAUSE.pad_none

## The cap goes where the thumb pushes it.
func stick(key: String) -> void:
	var at := spot(key)
	var lean: Vector2 = app.pad.stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y) if key == "ls" else app.pad.stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	draw_circle(at, 56, Ui.INK, true, -1.0, true)
	draw_circle(at, 56, Color(Ui.PAPER, 0.42), false, 2.0, true)
	var cap := at + lean.limit_length(1.0) * 16.0
	if held(key): draw_circle(cap, 44, Ui.GOLD, true, -1.0, true)
	draw_circle(cap, 38, Ui.RAISED, true, -1.0, true)
	draw_circle(cap, 38, Color(Ui.PAPER, 0.8), false, 2.0, true)
	Glyph.letter(self, Glyph.NAMES[key][0], cap, 30, Ui.PAPER)

## Lines from the buttons to the words.
func leaders(area: Rect2) -> void:
	for side: int in [-1, 1]:
		var keys: Array = LEFT[Pad.brand] if side < 0 else RIGHT
		# Each stands level with its button, unless it would sit on the one above.
		var above := -INF
		for entry in keys:
			var pair: PackedStringArray = entry.split("  ")
			var from := spot(pair[0])
			var y := maxf(from.y, above + 84.0)
			above = y
			var lit := Array(pair).any(held)
			var ink := Ui.GOLD if lit else Color(Ui.PAPER, 0.45)
			var edge := middle().x + side * 530.0
			var bend := edge - side * (absf(y - from.y) + 8.0)
			var path := PackedVector2Array([from, Vector2(bend, from.y), Vector2(edge - side * 8.0, y), Vector2(edge, y)])
			draw_polyline(path, ink, 2.0, true)
			if pair.size() > 1: draw_line(from, spot(pair[1]), ink, 2.0, true)
			var x := edge + side * 16.0
			for key in pair:
				var wide := Glyph.wide(key, 34)
				Glyph.draw(self, key, Vector2(x + side * wide * 0.5, y), 34)
				x += side * (wide + 8.0)
			words(entry, Vector2(x + side * 6.0, y), side, (area.end.x - x if side > 0 else x - area.position.x) - 6.0, lit)
	for key in ["view", "menu"]:
		var side := -1 if key == "view" else 1
		var from := spot(key)
		var top := middle().y - 336.0
		var lit := held(key)
		draw_line(from, Vector2(from.x, top), Ui.GOLD if lit else Color(Ui.PAPER, 0.45), 2.0, true)
		Glyph.draw(self, key, Vector2(from.x, top - 18), 34)
		words(key, Vector2(from.x + side * (Glyph.wide(key, 34) * 0.5 + 9.0), top - 18), side, 300.0, lit)

## What it does in a match, and below what it does on the pages.
func words(key: String, at: Vector2, side: int, room: float, lit: bool) -> void:
	var said: Array = Words.PAD_MAP[key] if key != "view" else [Words.PAD_MAP.view[0], Words.PAUSE.ends[1 if Pad.twice else 0]]
	var two: bool = said[1] != ""
	for i in 2 if two else 1:
		var big := Chip.fit(said[i], [28, 24][i], room, "body")
		var x := at.x if side > 0 else at.x - Ui.wide(said[i], big)
		Ui.text(self, Vector2(x, at.y + (10 if not two else [0, 30][i])), said[i], big, (Ui.GOLD if lit else Ui.PAPER) if i == 0 else Ui.MUTED)
