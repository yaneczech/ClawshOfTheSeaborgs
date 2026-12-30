class_name Glyph
## The buttons of a gamepad, drawn small and without their colours: amber, blue, violet and green already mean the players.
## All controller prompts share the current profile, Pad.brand.

const TALL := 26.0
const INK := Color("080714")
const PAPER := Color("f1f3ff")
const NAMES := {"lb": ["LB", "L1"], "rb": ["RB", "R1"], "lt": ["LT", "L2"], "rt": ["RT", "R2"], "ls": ["L", "L"], "rs": ["R", "R"]}

static func face_label(kind: String) -> String:
	if Pad.brand == Pad.SWITCH: return {"a":"B", "b":"A", "x":"Y", "y":"X"}[kind]
	return kind.to_upper()

static func shoulder(kind: String) -> String:
	if Pad.brand == Pad.SWITCH: return {"lb":"L", "rb":"R", "lt":"ZL", "rt":"ZR"}[kind]
	return NAMES[kind][1 if Pad.brand in [Pad.DS4, Pad.SENSE, Pad.DECK] else 0]

## Names for instructions in running text. The same physical keys drive the drawn glyphs.
static func label(kind: String) -> String:
	if Pad.steam.native(): return Pad.steam.label(kind, Words.PAUSE.steam_unbound)
	if kind in ["lb", "rb", "lt", "rt"]: return shoulder(kind)
	if kind in ["a", "b", "x", "y"]:
		if Pad.brand in [Pad.DS4, Pad.SENSE]:
			# The bundled running-text font has no geometric symbols.
			if Words.language == "cs":
				return {"a": "Křížek", "b": "Kolečko", "x": "Čtverec", "y": "Trojúhelník"}[kind]
			return {"a": "Cross", "b": "Circle", "x": "Square", "y": "Triangle"}[kind]
		return face_label(kind)
	if kind in ["menu", "view"]:
		if word(kind) != "": return word(kind)
		if Pad.brand == Pad.SWITCH: return "+" if kind == "menu" else "−"
		if Pad.brand == Pad.SENSE: return "Options" if kind == "menu" else "Create"
		return "Menu" if kind == "menu" else "View"
	return NAMES[kind][0]

static func wide(kind: String, tall := TALL) -> float:
	if Pad.steam.native():
		var count := Pad.steam.glyphs(kind).size()
		if count > 0: return tall * minf(float(count), 2.0)
		return minf(tall * 2.0, maxf(tall, Ui.wide(label(kind), roundi(tall * 0.6), "head") + 8.0))
	if kind in ["lb", "rb", "lt", "rt"]: return roundf(tall * 1.4)
	if word(kind) != "": return roundf(Ui.wide(word(kind), roundi(tall * 0.6), "head") + tall * 0.6)
	return tall

## Older gamepads have words on the two little buttons instead of signs.
static func word(kind: String) -> String:
	if Pad.words.is_empty() or kind not in ["view", "menu"]: return ""
	return Pad.words[0 if kind == "view" else 1]

## `at` is the middle.
static func draw(c: CanvasItem, kind: String, at: Vector2, tall := TALL, fade := 1.0) -> void:
	if Pad.steam.native():
		draw_steam(c, kind, at, tall, fade)
		return
	var r := tall * 0.5
	var back := Color(INK, 0.92 * fade)
	var rim := Color(PAPER, 0.42 * fade)
	var ink := Color(PAPER, fade)
	var thin := maxf(1.5, tall * 0.06)
	var line := maxf(2.0, tall * 0.095)
	at = at.round()
	match kind:
		"lb", "rb", "lt", "rt":
			var half := Vector2(wide(kind, tall) * 0.5, r * 0.86)
			var shape := StyleBoxFlat.new()
			shape.bg_color = back
			shape.border_color = rim
			shape.set_border_width_all(roundi(thin))
			shape.set_corner_radius_all(roundi(r * 0.28))
			# A bumper is flat, a trigger has a round back.
			if kind in ["lt", "rt"]:
				shape.corner_radius_top_left = roundi(r * (0.95 if kind == "lt" else 0.4))
				shape.corner_radius_top_right = roundi(r * (0.95 if kind == "rt" else 0.4))
			shape.draw(c.get_canvas_item(), Rect2(at - half, half * 2.0))
			letter(c, shoulder(kind), at, tall * 0.68, ink)
			return
		"dpad":
			var arm := r * 0.34
			var cross := PackedVector2Array()
			for turn in 4:
				for corner in [Vector2(-arm, -r), Vector2(arm, -r), Vector2(arm, -arm)]: cross.append(at + corner.rotated(turn * PI * 0.5))
			c.draw_colored_polygon(cross, back)
			cross.append(cross[0])
			c.draw_polyline(cross, Color(PAPER, 0.8 * fade), thin, true)
			return
	if word(kind) != "":
		var pill := StyleBoxFlat.new()
		pill.bg_color = back
		pill.border_color = rim
		pill.set_border_width_all(roundi(thin))
		pill.set_corner_radius_all(roundi(r * 0.8))
		var box := Vector2(wide(kind, tall), tall * 0.86)
		pill.draw(c.get_canvas_item(), Rect2(at - box * 0.5, box))
		letter(c, word(kind), at, tall * 0.6, ink)
		return
	c.draw_circle(at, r, back, true, -1.0, true)
	c.draw_circle(at, r - thin * 0.5, rim, false, thin, true)
	if Pad.brand == Pad.SWITCH and kind in ["menu", "view"]:
		c.draw_line(at - Vector2.RIGHT * r * 0.53, at + Vector2.RIGHT * r * 0.53, ink, line, true)
		if kind == "menu": c.draw_line(at - Vector2.DOWN * r * 0.53, at + Vector2.DOWN * r * 0.53, ink, line, true)
		return
	match kind:
		"ls", "rs":
			c.draw_circle(at, r * 0.68, Color(PAPER, 0.8 * fade), false, thin, true)
			letter(c, NAMES[kind][0], at, tall * 0.56, ink)
		"menu":
			for y in [-0.30, 0.0, 0.30]: c.draw_line(at + Vector2(-0.42, y) * r, at + Vector2(0.42, y) * r, ink, line * 0.8, true)
		"view":
			if Pad.brand != Pad.SENSE:
				# Two windows, one over the other.
				var side := Vector2.ONE * r * 0.62
				c.draw_rect(Rect2(at - side * 0.78, side), ink, false, line * 0.7)
				c.draw_rect(Rect2(at - side * 0.22, side), back, true)
				c.draw_rect(Rect2(at - side * 0.22, side), ink, false, line * 0.7)
			else:
				for way in [-0.6, 0.0, 0.6]: c.draw_line(at + Vector2(0, r * 0.42) + Vector2(0, -r * 0.42).rotated(way), at + Vector2(0, r * 0.42) + Vector2(0, -r * 0.95).rotated(way), ink, line * 0.8, true)
		_:
			if Pad.brand not in [Pad.DS4, Pad.SENSE]:
				letter(c, face_label(kind), at, tall * 0.76, ink)
				return
			var s := r * 0.46
			match kind:
				"a":
					for way in [-1, 1]: c.draw_line(at + Vector2(-s, -s * way), at + Vector2(s, s * way), ink, line, true)
				"b": c.draw_circle(at, s * 1.12, ink, false, line, true)
				"x": c.draw_rect(Rect2(at - Vector2.ONE * s * 0.95, Vector2.ONE * s * 1.9), ink, false, line)
				"y":
					var tip := PackedVector2Array([at + Vector2(0, -s * 1.2), at + Vector2(s * 1.12, s * 0.76), at + Vector2(-s * 1.12, s * 0.76), at + Vector2(0, -s * 1.2), at + Vector2(s * 1.12, s * 0.76)])
					c.draw_polyline(tip, ink, line, true)

# Centre the visible outline, including the side bearings of the condensed font.
static var letter_centres := {}
const BIG := 800

static func letter_centre(value: String, points: int) -> Vector2:
	value = Ui.set_as(value, "head")
	var key := [value, points]
	if letter_centres.has(key): return letter_centres[key]
	var text := TextLine.new()
	text.add_string(value, Ui.font("head"), points)
	var server := TextServerManager.get_primary_interface()
	var bounds := Rect2()
	var found := false
	var along := 0.0
	for glyph in server.shaped_text_get_glyphs(text.get_rid()):
		var outline := server.font_get_glyph_contours(glyph.font_rid, glyph.font_size, glyph.index) if glyph.font_rid.is_valid() else {}
		for repeat in glyph.repeat:
			for point in outline.get("points", []):
				var at: Vector2 = Vector2(point.x, point.y) + glyph.offset + Vector2(along, 0)
				bounds = bounds.expand(at) if found else Rect2(at, Vector2.ZERO)
				found = true
			along += glyph.advance
	var centre := bounds.get_center() if found else Vector2(Ui.wide(value, points, "head") * 0.5, -points * 0.35)
	# The outline of small text has its height rounded, so that comes from a big one.
	if points != BIG: centre.y = letter_centre(value, BIG).y * points / BIG
	letter_centres[key] = centre
	return centre

static func letter(c: CanvasItem, value: String, at: Vector2, size: float, ink: Color) -> void:
	var points := roundi(size)
	# Text snaps to whole units of the canvas, which are more than a pixel on a big screen. A transform does not.
	c.draw_set_transform(at - letter_centre(value, points))
	Ui.text(c, Vector2.ZERO, value, points, ink, "head")
	c.draw_set_transform(Vector2.ZERO)

## Steam supplies glyphs from the actual physical origins assigned to an action.
## Multiple bindings are shown together, within the space reserved by wide().
static func draw_steam(c: CanvasItem, kind: String, at: Vector2, tall: float, fade: float) -> void:
	var icons: Array = Pad.steam.glyphs(kind)
	var room := wide(kind, tall)
	if icons.is_empty():
		var caption := label(kind)
		var pill := StyleBoxFlat.new()
		pill.bg_color = Color(INK, 0.9 * fade)
		pill.border_color = Color(PAPER, 0.45 * fade)
		pill.set_corner_radius_all(roundi(tall * 0.25))
		pill.set_border_width_all(1)
		pill.draw(c.get_canvas_item(), Rect2(at - Vector2(room, tall) * 0.5, Vector2(room, tall)))
		var font_size := roundi(tall * 0.6)
		while font_size > 9 and Ui.wide(caption, font_size, "head") > room - 4.0: font_size -= 1
		letter(c, caption, at, font_size, Color(PAPER, fade))
		return
	var count := icons.size()
	var columns := mini(count, 2)
	var rows := ceili(float(count) / columns)
	var cell := minf(room / columns, tall / rows)
	for i in count:
		var texture: Texture2D = icons[i]
		var edge := texture.get_size()
		if edge.x <= 0 or edge.y <= 0: continue
		var scaled := edge * minf(cell / edge.x, cell / edge.y)
		var row := floori(float(i) / columns)
		var row_columns := mini(columns, count - row * columns)
		var center := at + Vector2((i % columns + 0.5 - row_columns * 0.5) * cell, (row + 0.5 - rows * 0.5) * cell)
		c.draw_texture_rect(texture, Rect2(center - scaled * 0.5, scaled), false, Color(PAPER, fade))
