class_name Glyph
## The buttons of a gamepad, drawn small and without their colours: amber, blue, violet and green already mean the players.
## The letters are those of Xbox, or the shapes of PlayStation; see Pad.brand.

const TALL := 26.0
const INK := Color("080714")
const PAPER := Color("f1f3ff")
const NAMES := {"lb": ["LB", "L1"], "rb": ["RB", "R1"], "lt": ["LT", "L2"], "rt": ["RT", "R2"], "ls": ["L", "L"], "rs": ["R", "R"]}

static func wide(kind: String, tall := TALL) -> float:
	if kind in ["lb", "rb", "lt", "rt"]: return roundf(tall * 1.4)
	if word(kind) != "": return roundf(Ui.wide(word(kind), roundi(tall * 0.6), "head") + tall * 0.6)
	return tall

## Older gamepads have words on the two little buttons instead of signs.
static func word(kind: String) -> String:
	if Pad.brand == 0 or Pad.words.is_empty() or kind not in ["view", "menu"]: return ""
	return Pad.words[0 if kind == "view" else 1]

## `at` is the middle.
static func draw(c: CanvasItem, kind: String, at: Vector2, tall := TALL, fade := 1.0) -> void:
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
			letter(c, NAMES[kind][Pad.brand], at, tall * 0.68, ink)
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
	match kind:
		"ls", "rs":
			c.draw_circle(at, r * 0.68, Color(PAPER, 0.8 * fade), false, thin, true)
			letter(c, NAMES[kind][0], at, tall * 0.56, ink)
		"menu":
			for y in [-0.30, 0.0, 0.30]: c.draw_line(at + Vector2(-0.42, y) * r, at + Vector2(0.42, y) * r, ink, line * 0.8, true)
		"view":
			if Pad.brand == 0:
				# Two windows, one over the other.
				var side := Vector2.ONE * r * 0.62
				c.draw_rect(Rect2(at - side * 0.78, side), ink, false, line * 0.7)
				c.draw_rect(Rect2(at - side * 0.22, side), back, true)
				c.draw_rect(Rect2(at - side * 0.22, side), ink, false, line * 0.7)
			else:
				for way in [-0.6, 0.0, 0.6]: c.draw_line(at + Vector2(0, r * 0.42) + Vector2(0, -r * 0.42).rotated(way), at + Vector2(0, r * 0.42) + Vector2(0, -r * 0.95).rotated(way), ink, line * 0.8, true)
		_:
			if Pad.brand == 0:
				letter(c, kind.to_upper(), at, tall * 0.76, ink)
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

static func letter(c: CanvasItem, value: String, at: Vector2, size: float, ink: Color) -> void:
	var points := roundi(size)
	Ui.text(c, at + Vector2(-Ui.wide(value, points, "head") * 0.5 + 0.5, size * 0.355), value, points, ink, "head")
