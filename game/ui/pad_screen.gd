class_name PadScreen
extends Control
## The gamepad that is plugged in: its outline and what every button does. Whatever is held lights up,
## so nothing here is chosen by a frame; only B and the menu button lead back.

signal closed
var app: Node
var done: Chip
func sony() -> bool: return Pad.brand in [Pad.DS4, Pad.SENSE]

func layout() -> int:
	if Pad.brand == Pad.DECK: return 2
	return 1 if sony() else 0

## Where the buttons sit on the outlines in PadShape.
const SPOTS := [
	{"ls": Vector2(-215, -139), "dpad": Vector2(-110, 21), "rs": Vector2(108, 27), "face": Vector2(223, -139), "view": Vector2(-58, -140), "menu": Vector2(66, -139)},
	{"ls": Vector2(-140, 60), "dpad": Vector2(-276, -62), "rs": Vector2(140, 60), "face": Vector2(276, -62), "view": Vector2(-174, -146), "menu": Vector2(174, -146)},
	{"ls": Vector2(-303, -63), "dpad": Vector2(-415, -73), "rs": Vector2(303, -63), "face": Vector2(415, -73), "view": Vector2(-292, -145), "menu": Vector2(292, -145)}]
const REACH := [60.0, 65.0, 36.0]    # from the middle of the four buttons to each of them
const CROSS := [124.0, 128.0, 77.0]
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
	if FACE.has(key): return middle() + SPOTS[layout()].face + FACE[key] * REACH[layout()]
	if key in ["lb", "lt", "rb", "rt"]:
		# The outer end: the line to the words starts there.
		var at := Vector2.ZERO
		for one in part(key):
			if absf(one.x) > absf(at.x): at = one
		return middle() + at
	if Pad.brand == Pad.SENSE and key in ["view", "menu"]:
		return middle() + Vector2(-174 if key == "view" else 174, -180)
	return middle() + SPOTS[layout()][key]

## The left bumper and trigger are drawn, the right ones are their mirror.
func part(key: String) -> PackedVector2Array:
	if Pad.brand in [Pad.DECK, Pad.SENSE, Pad.SWITCH]:
		var deck := Pad.brand == Pad.DECK
		var side := -1 if key[0] == "l" else 1
		var y := (-238 if deck else -284) + (36 if key[1] == "b" else 0)
		return rounded(Rect2(side * (326 if deck else 248) - 62, y, 124, 33), 14)
	var line: PackedVector2Array = (PadShape.LB if key[1] == "b" else PadShape.LT)[layout()]
	return line if key[0] == "l" else line * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)

func plate(line: PackedVector2Array, fill: Color, rim: Color, thick: float) -> void:
	draw_colored_polygon(line, fill)
	var ring := line.duplicate()
	ring.append(line[0])
	draw_polyline(ring, rim, thick, true)

func held(key: String) -> bool:
	var pad: Pad = app.pad
	if Pad.steam.DIRECTIONS.has(key): return pad.down.get(Pad.steam.DIRECTIONS[key], false)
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
	if Pad.steam.native():
		draw_native(area)
		return
	if Pad.steam_emulated():
		Ui.text(self, Vector2(area.position.x, size.y - Ui.FOOT + 28), Words.PAUSE.steam_legacy,
			Chip.fit(Words.PAUSE.steam_legacy, 24, area.size.x - done.size.x - 24, "body"), Ui.GOLD)
	draw_set_transform(middle())
	shell()
	draw_set_transform(Vector2.ZERO)
	for key in ["dpad", "face"]:
		draw_circle(spot(key), REACH[layout()] + (27 if Pad.brand == Pad.DECK else 33), Color(Ui.SHELL, 0.8), true, -1, true)
		draw_circle(spot(key), REACH[layout()] + (27 if Pad.brand == Pad.DECK else 33), Color(Ui.QUIET, 0.28), false, 1.5, true)
	leaders(area)
	for key in ["ls", "rs"]: stick(key)
	for key in ["dpad", "a", "b", "x", "y", "view", "menu"]:
		var tall: float = {"dpad": CROSS[layout()], "view": 42.0, "menu": 42.0}.get(key, 44.0 if Pad.brand == Pad.DECK else 56.0)
		if Glyph.word(key) != "": tall = 22.0
		if key == "dpad" and sony():
			for button in Pad.CROSS:
				var dir: Vector2 = Pad.CROSS[button]
				var points := PackedVector2Array()
				for v in [Vector2(0,-8),Vector2(20,-27),Vector2(20,-58),Vector2(-20,-58),Vector2(-20,-27)]:
					points.append(spot(key) + v.rotated(Vector2.UP.angle_to(dir)))
				plate(points, Ui.GOLD if app.pad.down.get(button,false) else Ui.INK, Ui.PAPER, 2)
			continue
		if held(key): draw_circle(spot(key), tall * 0.5 + 8, Ui.GOLD, true, -1.0, true)
		Glyph.draw(self, key, spot(key), tall)

func rounded(rect: Rect2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 4:
		var center := Vector2(rect.end.x - radius if i in [0, 3] else rect.position.x + radius,
			rect.end.y - radius if i < 2 else rect.position.y + radius)
		for j in 9: points.append(center + Vector2.RIGHT.rotated((i + j / 8.0) * PI / 2) * radius)
	return points

# Trace the right grip with cubic curves and mirror it around the centre.
func housing(curves: Array) -> PackedVector2Array:
	var points := PackedVector2Array([curves[0]])
	for i in range(1, curves.size(), 3):
		var start := points[-1]
		for step in range(1, 25):
			points.append(start.bezier_interpolate(curves[i], curves[i+1], curves[i+2], step / 24.0))
	for i in range(points.size()-2, 0, -1): points.append(points[i] * Vector2(-1, 1))
	return points

func shell() -> void:
	var rim := Color(Ui.PAPER, 0.8)
	var seam := Color(Ui.QUIET, 0.55)
	if Pad.brand == Pad.DS4: plate(PadShape.BODY[1], Ui.PANEL, rim, 3)
	for key in ["lt", "rt", "lb", "rb"]: plate(part(key), Ui.GOLD if held(key) else Ui.RAISED, seam, 2)
	match Pad.brand:
		Pad.DECK:
			plate(rounded(Rect2(-478,-164,956,354), 60), Ui.SHELL, rim, 3)
			plate(rounded(Rect2(-250,-153,500,332), 12), Ui.PANEL, seam, 2)
			plate(rounded(Rect2(-233,-132,466,291), 6), Ui.INK, Ui.LINE, 2)
			for side in [-1,1]:
				plate(rounded(Rect2(side * 358 - 56, 22, 112, 112), 18), Ui.PANEL, seam, 2)
		Pad.SENSE:
			plate(housing([Vector2(0,-210), Vector2(220,-210),Vector2(320,-254),Vector2(373,-116),
				Vector2(436,48),Vector2(488,330),Vector2(380,271),
				Vector2(286,220),Vector2(304,112),Vector2(0,128)]), Ui.RAISED, rim, 3)
			plate(housing([Vector2(0,-190),Vector2(220,-190),Vector2(144,-42),Vector2(284,86),
				Vector2(340,148),Vector2(355,240),Vector2(380,271),
				Vector2(286,220),Vector2(304,112),Vector2(0,128)]), Ui.PANEL, seam, 2)
		Pad.SWITCH:
			plate(housing([Vector2(0,-212),Vector2(220,-212),Vector2(320,-252),Vector2(364,-68),
				Vector2(398,74),Vector2(490,258),Vector2(355,261),
				Vector2(228,260),Vector2(310,102),Vector2(0,102)]), Ui.PANEL, rim, 3)
			for side in [-1,1]: draw_line(Vector2(side*232,70),Vector2(side*398,49),seam,3,true)
			plate(rounded(Rect2(-92,-74,28,28), 5), Ui.INK, seam, 2)
			draw_circle(Vector2(80,-60), 17, Ui.INK, true, -1, true)
			draw_circle(Vector2(80,-60), 15, seam, false, 2, true)
		Pad.XBOX, Pad.GENERIC:
			plate(PadShape.BRIDGE[0], Ui.INK, seam, 2)
			plate(PadShape.BODY[0], Ui.PANEL, rim, 3)
	if sony():
		var sense := Pad.brand == Pad.SENSE
		plate(rounded(Rect2(-143,-204,286,155), 34 if sense else 16), Ui.SHELL, Ui.SKY if sense else seam, 2)
		for row in 3:
			for col in range(-4,5): draw_circle(Vector2(col*10, -32+row*8), 2.5, Ui.QUIET)
		if sense: plate(rounded(Rect2(-18,60,36,10), 5), Ui.RAISED, seam, 1)
	if Pad.brand not in [Pad.DECK, Pad.SWITCH]:
		var home := Vector2(0, 20 if sony() else -204)
		draw_circle(home, 19, Ui.INK, true, -1, true)
		draw_circle(home, 17, seam, false, 2, true)
		if Pad.brand == Pad.XBOX and not Input.get_connected_joypads().is_empty():
			var device := Pad.current_device()
			var title := Input.get_joy_name(device).to_lower()
			var product := int(Input.get_joy_info(device).get("product_id", 0))
			if "series" in title or product in [0x0b12, 0x0b13]:
				plate(rounded(Rect2(-13,-89,26,34), 10), Ui.INK, seam, 2)

func title() -> String:
	if Pad.steam.native(): return Words.PAUSE.steam_native
	var there := Input.get_connected_joypads()
	var model: String = Words.PAUSE.marks[Pad.brand + 1]
	if there.is_empty(): return model + " · " + Words.PAUSE.pad_none
	return model + " · " + Input.get_joy_name(Pad.current_device())

## The cap goes where the thumb pushes it.
func stick(key: String) -> void:
	var at := spot(key)
	var scale := 0.79 if Pad.brand == Pad.DECK else 1.0
	var lean: Vector2 = app.pad.stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y) if key == "ls" else app.pad.stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	draw_circle(at, 56 * scale, Ui.INK, true, -1.0, true)
	draw_circle(at, 56 * scale, Color(Ui.PAPER, 0.42), false, 2.0, true)
	var cap := at + lean.limit_length(1.0) * 16.0
	if held(key): draw_circle(cap, 44 * scale, Ui.GOLD, true, -1.0, true)
	draw_circle(cap, 38 * scale, Ui.RAISED, true, -1.0, true)
	draw_circle(cap, 38 * scale, Color(Ui.PAPER, 0.8), false, 2.0, true)
	Glyph.letter(self, Glyph.NAMES[key][0], cap, 30, Ui.PAPER)

## Lines from the buttons to the words.
func leaders(area: Rect2) -> void:
	for side: int in [-1, 1]:
		var keys: Array = LEFT[1 if sony() or Pad.brand == Pad.DECK else 0] if side < 0 else RIGHT
		# Each stands level with its button, unless it would sit on the one above.
		var above := -INF
		for entry in keys:
			var pair: PackedStringArray = entry.split("  ")
			var from := spot(pair[0])
			if Pad.brand == Pad.DECK and pair[0] in ["ls", "rs"]: from += Vector2(0, 40)
			var y := maxf(from.y, above + 84.0)
			above = y
			var lit := Array(pair).any(held)
			var ink := Ui.GOLD if lit else Color(Ui.PAPER, 0.45)
			var edge := middle().x + side * (520.0 if Pad.brand == Pad.DECK else 492.0)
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

## A custom Steam binding can point anywhere on a controller. Show real
## action origins in a list, without misleading lines to fixed positions.
func draw_native(area: Rect2) -> void:
	var entries := [
		["ls", Words.PAD_MAP.ls[0]], ["l3", Words.PAD_MAP.ls[1]], ["up", Words.PAUSE.steam_up], ["down", Words.PAUSE.steam_down],
		["left", Words.PAUSE.steam_left], ["right", Words.PAUSE.steam_right],
		["lb", Words.PAD_MAP.lb[0]], ["rb", Words.PAD_MAP.rb[0]], ["lt", Words.PAD_MAP.lt[0]],
		["rs", Words.PAD_MAP.rs[0]], ["r3", Words.PAUSE.steam_reset],
		["a", Words.PAD_MAP.a[0]], ["b", Words.PAD_MAP.b[0]], ["x", Words.PAUSE.steam_first],
		["y", Words.PAUSE.steam_second], ["rt", Words.PAD_MAP.rt[0]],
		["view", Words.PAD_MAP.view[0] + " · " + Words.PAUSE.ends[1 if Pad.twice else 0]],
		["menu", Words.PAD_MAP.menu[0]]
	]
	var rows := ceili(entries.size() / 2.0)
	var row_height := minf(68.0, (size.y - Ui.TOP - Ui.FOOT - 24) / rows)
	var column_width := (area.size.x - 32) / 2.0
	for i in entries.size():
		var key: String = entries[i][0]
		var at := area.position + Vector2((column_width + 32) * floorf(float(i) / rows), (i % rows) * row_height)
		var rect := Rect2(at, Vector2(column_width, row_height - 6))
		var lit := held(key)
		Ui.plate(self, rect, Ui.SHELL, Ui.GOLD if lit else Ui.LINE, false, 2)
		var tall := minf(44.0, row_height - 12)
		var wide := Glyph.wide(key, tall)
		Glyph.draw(self, key, at + Vector2(16 + wide * 0.5, rect.size.y * 0.5), tall)
		var text: String = entries[i][1]
		var x := 32 + wide
		var room := column_width - x - 12
		Ui.text(self, at + Vector2(x, rect.size.y * 0.5 - 1), text, Chip.fit(text, 28, room, "body"), Ui.GOLD if lit else Ui.PAPER)
		var physical := Glyph.label(key)
		Ui.text(self, at + Vector2(x, rect.size.y * 0.5 + 22), physical, Chip.fit(physical, 20, room, "body"), Ui.MUTED)
