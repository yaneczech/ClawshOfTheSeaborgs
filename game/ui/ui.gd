class_name Ui
## The visual language: gunmetal with cut corners, stencilled capitals, hexagons.
## Amber and blue are the players, red is what hurts. Everything else is dark steel.

const INK := Color("0a1215")
const PAPER := Color("dfe7e2")
const SHELL := Color("1b282d")      # quiet fill on a panel
const LINE := Color("3c4d52")       # hairline on a panel
const QUIET := Color("93a7a8")      # secondary text on a panel
const MUTED := Color("a9c0bd")      # secondary text on ink
const GOLD := Color("f2a316")
const RED := Color("ff3d1f")
const SKY := Color("4aa3ea")        # the second player of a duel
const SIDES := [GOLD, SKY]
const EDGE := 128.0                 # outer margin of every full screen

static var fonts := {}
static var loose: RegEx
static var haze: GradientTexture2D

## body and bold for reading, head and title for the sign-plate voice of the game,
## name is title for sizes where letters set tight would touch, such as names of animals,
## latin only for species names, as an atlas would set them.
static func font(kind := "body") -> Font:
	if fonts.is_empty():
		# Both families travel with the game (SIL OFL), so every platform looks the same.
		for entry in [["body", "Sansation-Regular", 0, 5], ["bold", "Sansation-Bold", 0, 5], ["head", "SairaCondensed-ExtraBold", 1, 0],
				["title", "SairaCondensed-Black", 0, 0], ["name", "SairaCondensed-Black", 1, 0], ["latin", "Sansation-Italic", 0, 5]]:
			var face: FontFile = load("res://game/assets/fonts/%s.ttf" % entry[1])
			face.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
			face.hinting = TextServer.HINTING_NONE
			face.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
			var cut := FontVariation.new()
			cut.base_font = face
			cut.spacing_glyph = entry[2]
			cut.spacing_bottom = entry[3]      # Sansation is set tight; paragraphs need air
			# Stylistic set 2: a plain k instead of the one that reads like a small R.
			if entry[1].begins_with("Sansation"): cut.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("ss02"): 1}
			fonts[entry[0]] = cut
	return fonts[kind]

static func text(c: CanvasItem, at: Vector2, value: String, size := 22, color := PAPER, kind := "body", align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	c.draw_string(font(kind), at, set_as(value, kind), align, width, size, color)

## Czech typesetting: one-letter words and numbers stay with the word that follows.
static func tie(value: String) -> String:
	if loose == null: loose = RegEx.create_from_string("(?<![\\p{L}\\d])(\\p{L}|\\d+) (?=[\\p{L}\\d])")
	return loose.sub(value, "$1\u00a0", true)

## Wrapped text; returns the height it took.
static func block(c: CanvasItem, at: Vector2, value: String, width: float, size := 22, color := PAPER, kind := "body") -> float:
	value = tie(value)
	c.draw_multiline_string(font(kind), at, value, HORIZONTAL_ALIGNMENT_LEFT, width, size, -1, color)
	return font(kind).get_multiline_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, width, size).y

## Everything short is stencilled in capitals.
static func set_as(value: String, kind: String) -> String: return value.to_upper() if kind in ["head", "title", "name"] else value

static func wide(value: String, size: int, kind := "body") -> float:
	value = set_as(value, kind)
	return font(kind).get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

## Centred text for use over the 3D scene; the soft edge keeps it legible anywhere.
static func floating(c: CanvasItem, at: Vector2, value: String, size: int, color: Color, kind := "head") -> void:
	value = set_as(value, kind)
	var p := at - Vector2(wide(value, size, kind) * 0.5, 0)
	for i in 3:
		c.draw_string_outline(font(kind), p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4 + i * 4, Color(INK, color.a * 0.22))
	c.draw_string(font(kind), p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

## A piece of sheet metal. Small cuts go to two opposite corners, large ones to all four.
static func sheet(rect: Rect2, cut: float) -> PackedVector2Array:
	var all := cut > 16.0
	var k := minf(cut * (0.62 if all else 1.2), minf(rect.size.x, rect.size.y) * (0.36 if all else 0.5))
	var a := rect.position
	var b := rect.end
	var points := PackedVector2Array([a + Vector2(k, 0)])
	points.append_array([Vector2(b.x - k, a.y), Vector2(b.x, a.y + k)] if all else [Vector2(b.x, a.y)])
	points.append_array([Vector2(b.x, b.y - k), Vector2(b.x - k, b.y)])
	points.append_array([Vector2(a.x + k, b.y), Vector2(a.x, b.y - k)] if all else [Vector2(a.x, b.y)])
	points.append(Vector2(a.x, a.y + k))
	return points

static func trace(c: CanvasItem, points: PackedVector2Array, color: Color, thick: float) -> void:
	var line := points.duplicate()
	line.append(points[0])
	line.append(points[1])
	c.draw_polyline(line, color, thick, true)

static func fill(c: CanvasItem, rect: Rect2, color: Color, radius := 14.0, border := 0.0, edge := INK) -> void:
	var points := sheet(rect, radius)
	c.draw_colored_polygon(points, color)
	if border > 0.0: trace(c, points, edge, border)
	elif color.a > 0.99: trace(c, points, color, 1.0)

## Panel: lit from above, a hard edge, one bright corner.
static func plate(c: CanvasItem, rect: Rect2, color: Color, line: Color, radius := 12.0) -> void:
	c.draw_colored_polygon(sheet(Rect2(rect.position + Vector2(0, 5), rect.size), radius), Color(0, 0, 0, 0.35 * color.a))
	var points := sheet(rect, radius)
	var tones := PackedColorArray()
	for p in points:
		var t := (p.y - rect.position.y) / rect.size.y
		tones.append(Color(color.lightened(0.10).lerp(color.darkened(0.18), t), color.a))
	c.draw_polygon(points, tones)
	trace(c, points, line, 1.5)
	var k := points[0].x - rect.position.x
	c.draw_polyline(PackedVector2Array([rect.position + Vector2(0, k + 14), rect.position + Vector2(0, k), rect.position + Vector2(k, 0), rect.position + Vector2(k + 14, 0)]), Color(line, minf(1.0, line.a * 2.6)), 3.0, true)

static func hexagon(at: Vector2, r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 6: points.append(at + Vector2.from_angle(PI / 6 + i * PI / 3) * r)
	return points

## A cell of the board as a frame for whoever stands on it.
static func cell(c: CanvasItem, at: Vector2, r: float, inside: Color, edge: Color, thick := 3.0) -> void:
	var points := hexagon(at, r)
	var tones := PackedColorArray()
	for p in points: tones.append(Color(inside.lightened(0.16).lerp(inside.darkened(0.35), (p.y - at.y) / r * 0.5 + 0.5), inside.a))
	c.draw_polygon(points, tones)
	trace(c, points, edge, thick)

static func badge(c: CanvasItem, kind: String, at: Vector2, r: float, side := 0, fade := 1.0) -> void:
	cell(c, at, r, Color(SIDES[side].darkened(0.62), fade), Color(SIDES[side], fade), maxf(2.5, r * 0.05))
	var face := Portraits.of(kind, side)
	if face != null: c.draw_texture_rect(face, Rect2(at - Vector2.ONE * r * 0.98, Vector2.ONE * r * 1.96), false, Color(1, 1, 1, fade))

static func rule(c: CanvasItem, from: Vector2, length: float, color := LINE, thick := 2.0) -> void:
	c.draw_rect(Rect2(from, Vector2(length, thick)), color)

## Health and progress: a row of short bars.
static func pips(c: CanvasItem, at: Vector2, value: int, total: int, on: Color, off: Color, w := 16.0, h := 5.0, gap := 4.0) -> void:
	for i in total:
		fill(c, Rect2(at + Vector2(i * (w + gap), 0), Vector2(w, h)), on if i < value else off, h * 0.5)

## A soft dark pool behind text that sits directly on the scene.
static func shade(c: CanvasItem, center: Vector2, reach: Vector2, strength := 0.7) -> void:
	if haze == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.72), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0)])
		haze = GradientTexture2D.new()
		haze.gradient = ramp
		haze.fill = GradientTexture2D.FILL_RADIAL
		haze.fill_from = Vector2(0.5, 0.5)
		haze.fill_to = Vector2(1.0, 0.5)
		haze.width = 256
		haze.height = 256
	c.draw_texture_rect(haze, Rect2(center - reach, reach * 2.0), false, Color(0.005, 0.02, 0.028, strength))

# --- icons: one stroke width, round ends, no decoration ----------------------

static func stroke(c: CanvasItem, at: Vector2, r: float, points: Array, color: Color) -> void:
	var w := maxf(r * 0.17, 1.6)
	var line := PackedVector2Array()
	for p in points: line.append(at + p * r)
	c.draw_polyline(line, color, w, true)
	c.draw_circle(line[0], w * 0.5, color, true, -1.0, true)
	c.draw_circle(line[-1], w * 0.5, color, true, -1.0, true)

static func curve(c: CanvasItem, at: Vector2, r: float, middle: Vector2, radius: float, from: float, to: float, color: Color) -> void:
	var points := []
	for i in 25: points.append(middle + Vector2.from_angle(lerpf(from, to, i / 24.0)) * radius)
	stroke(c, at, r, points, color)

static func head(c: CanvasItem, at: Vector2, r: float, tip: Vector2, angle: float, color: Color, reach := 0.36) -> void:
	stroke(c, at, r, [tip + Vector2.from_angle(angle + 2.42) * reach, tip, tip + Vector2.from_angle(angle - 2.42) * reach], color)

## A bent arrow. The head follows the chord of the last stretch of the bend it covers;
## along the tangent at the very end it looks twisted off the line.
static func bend(c: CanvasItem, at: Vector2, r: float, middle: Vector2, radius: float, from: float, to: float, color: Color, reach := 0.36) -> void:
	curve(c, at, r, middle, radius, from, to, color)
	var way := signf(to - from)
	head(c, at, r, middle + Vector2.from_angle(to) * radius, to + way * (PI * 0.5 - reach / radius * 0.5), color, reach)

static func dot(c: CanvasItem, at: Vector2, r: float, middle: Vector2, radius: float, color: Color) -> void:
	c.draw_circle(at + middle * r, radius * r, color, true, -1.0, true)

static func icon(c: CanvasItem, kind: String, at: Vector2, r: float, color: Color) -> void:
	# Strokes overlap at the joints, so a faint icon is mixed, never see-through.
	if color.a < 1.0:
		var under := INK if color.get_luminance() > 0.4 else PAPER
		color = Color(under.lerp(Color(color, 1.0), color.a), 1.0)
	match kind:
		"shove":      # a sideways push
			dot(c, at, r, Vector2(-0.52, 0.34), 0.26, color)
			stroke(c, at, r, [Vector2(-0.14, 0.12), Vector2(0.78, -0.42)], color)
			head(c, at, r, Vector2(0.82, -0.44), -0.53, color, 0.42)
			stroke(c, at, r, [Vector2(-0.06, 0.66), Vector2(0.62, 0.66)], color)
		"blast":      # pressure rings
			dot(c, at, r, Vector2(-0.72, 0), 0.20, color)
			for radius in [0.52, 0.96, 1.42]: curve(c, at, r, Vector2(-0.72, 0), radius, -0.62, 0.62, color)
		"snip":       # an open claw
			curve(c, at, r, Vector2(0.02, 0.10), 0.72, PI * 0.42, PI * 1.72, color)
			curve(c, at, r, Vector2(0.20, 0.14), 0.40, PI * 0.42, PI * 1.60, color)
			stroke(c, at, r, [Vector2(0.44, -0.50), Vector2(0.88, -0.20), Vector2(0.34, -0.24)], color)
			stroke(c, at, r, [Vector2(0.20, 0.80), Vector2(0.88, 0.32), Vector2(0.26, 0.52)], color)
		"swap":
			stroke(c, at, r, [Vector2(-0.8, -0.32), Vector2(0.8, -0.32)], color)
			head(c, at, r, Vector2(0.82, -0.32), 0, color, 0.34)
			stroke(c, at, r, [Vector2(-0.8, 0.32), Vector2(0.8, 0.32)], color)
			head(c, at, r, Vector2(-0.82, 0.32), PI, color, 0.34)
		"roll":       # a drum on its way
			curve(c, at, r, Vector2(0.18, 0), 0.62, 0.0, TAU, color)
			curve(c, at, r, Vector2(0.18, 0), 0.30, -2.4, 0.9, color)
			for y in [-0.42, 0.0, 0.42]: stroke(c, at, r, [Vector2(-0.95, y), Vector2(-0.62 if y != 0.0 else -0.70, y)], color)
		"punch":      # one, two
			for x in [-0.34, 0.42]:
				dot(c, at, r, Vector2(x, 0), 0.24, color)
				for a in [-0.9, 0.0, 0.9]: stroke(c, at, r, [Vector2(x, 0) + Vector2.from_angle(a - 0.0) * 0.40, Vector2(x, 0) + Vector2.from_angle(a) * 0.58], color)
		"soap":
			curve(c, at, r, Vector2.ZERO, 0.80, 0.0, TAU, color)
			curve(c, at, r, Vector2.ZERO, 0.46, PI * 1.05, PI * 1.45, color)
		"stuck":      # an anchor
			stroke(c, at, r, [Vector2(0, -0.45), Vector2(0, 0.80)], color)
			curve(c, at, r, Vector2(0, -0.66), 0.20, 0.0, TAU, color)
			curve(c, at, r, Vector2(0, 0.08), 0.72, 0.15, PI - 0.15, color)
			stroke(c, at, r, [Vector2(-0.36, -0.18), Vector2(0.36, -0.18)], color)
		"brace":
			stroke(c, at, r, [Vector2(0, -0.84), Vector2(0.66, -0.56), Vector2(0.62, 0.1), Vector2(0.36, 0.56), Vector2(0, 0.84), Vector2(-0.36, 0.56), Vector2(-0.62, 0.1), Vector2(-0.66, -0.56), Vector2(0, -0.84)], color)
		"undo": bend(c, at, r, Vector2(0.06, 0.1), 0.62, PI * 0.62, -PI * 0.86, color, 0.42)
		"charger":
			var bolt := PackedVector2Array()
			for p in [Vector2(0.18, -0.95), Vector2(-0.58, 0.16), Vector2(-0.08, 0.16), Vector2(-0.22, 0.95), Vector2(0.58, -0.20), Vector2(0.08, -0.20)]: bolt.append(at + p * r)
			c.draw_colored_polygon(bolt, color)
			bolt.append(bolt[0])
			c.draw_polyline(bolt, color, 1.5, true)
		"out":
			stroke(c, at, r, [Vector2(-0.6, -0.6), Vector2(0.6, 0.6)], color)
			stroke(c, at, r, [Vector2(0.6, -0.6), Vector2(-0.6, 0.6)], color)
		"fall":
			stroke(c, at, r, [Vector2(0, -0.86), Vector2(0, 0.62)], color)
			head(c, at, r, Vector2(0, 0.70), PI * 0.5, color, 0.5)
		"empty":
			for i in 8: curve(c, at, r, Vector2.ZERO, 0.78, i * PI / 4, i * PI / 4 + 0.42, color)
