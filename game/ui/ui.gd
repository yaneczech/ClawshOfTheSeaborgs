class_name Ui
## The visual language: dark violet glass, right angles, stencilled capitals, light only where it says something.
## An aqua edge means "this can be clicked", a filled bright surface means "this one" or "do this now".
## Text and what lies under it never glow.
## Hexagons belong to the board alone. Panels have one cut, always at the lower right, at the angle of a cell.
## Amber, blue, violet and green are the players, red is what hurts. Everything sits on a grid of 8.

const INK := Color("080714")
const PAPER := Color("f1f3ff")
const SHELL := Color("1e1d45")      # quiet fill on a panel
const LINE := Color("4b4a94")       # hairline on a panel
const QUIET := Color("a6acdc")      # secondary text on a panel
const MUTED := Color("bcc4ec")      # secondary text on ink
const GOLD := Color("ffb01f")
const RED := Color("ff3038")
const SKY := Color("3fb4ff")        # the second player of a duel
const FACTIONS := [GOLD, SKY, Color("cf7cff"), Color("45f08f")]
const SIGNS := ["wreckers", "abyss", "jelly", "kelp"]      # the sign of each faction, also sprayed on its shells
## Which faction each team is (its sign and name) and which colour it wears; the rules know nothing about either.
static var flags := [0, 1, 2, 3]
static var tones := [0, 1, 2, 3]
static var SIDES := FACTIONS.duplicate()       # the colour and the sign of each team
static var MARKS := SIGNS.duplicate()
const AQUA := Color("2ff2dc")       # the edge of whatever can be clicked
const HOT := Color("ff3fb0")        # neon that means nothing, only behind titles
const GOOD := Color("9dffbd")       # done, healed, and the voice of the ship
const EDGE := 128.0                 # outer margin of every full screen
const TOP := 184.0                  # where the content of a full screen starts, under its title
const FOOT := 160.0                 # the last row: ways out on the left, the main button on the right
const MAIN := Vector2(400, 96)
const PANEL := Color("0f0e27")      # every surface
const RAISED := Color("28265c")     # a surface that can be clicked
const CUT := Vector2(28, 16)        # the angle of a cell

static func wear(order := [0, 1, 2, 3], colours := [0, 1, 2, 3]) -> void:
	flags = order.duplicate()
	tones = colours.duplicate()
	SIDES = tones.map(func(f): return FACTIONS[f])
	MARKS = flags.map(func(f): return SIGNS[f])

## Every faction or every colour once, whoever wears it.
static func fair_flags(order: Variant) -> bool:
	return order is Array and order.size() == 4 and order.all(func(f): return f is int) and range(4).all(func(f): return f in order)

## Where the mouse is over this control, or what the gamepad has chosen instead of it.
static func mouse(c: Control) -> Vector2: return c.get_global_transform().affine_inverse() * Pad.at if Pad.led() else c.get_local_mouse_position()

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

## The name of what the rest of the line is about: it is set in bold.
const LEAD := "\u0002"
static func about(name: String, value: String) -> String: return name + ": " + LEAD + value
static func lead(line: String) -> String: return line.replace(": ", ": " + LEAD) if line.count(": ") == 1 else line

## Such a line, wrapped as a whole.
static func led(value: String, width: float, size: int) -> TextParagraph:
	var parts := tie(value).split(LEAD, true, 1)
	var lines := TextParagraph.new()
	lines.width = width
	lines.add_string(parts[0], font("bold"), size)
	lines.add_string(parts[1], font(), size)
	return lines

static func tall(value: String, width: float, size := 22, kind := "body") -> float:
	if LEAD in value: return led(value, width, size).get_size().y
	return font(kind).get_multiline_string_size(tie(value), HORIZONTAL_ALIGNMENT_LEFT, width, size).y

## Wrapped text; returns the height it took.
static func block(c: CanvasItem, at: Vector2, value: String, width: float, size := 22, color := PAPER, kind := "body") -> float:
	if LEAD in value:
		var lines := led(value, width, size)
		lines.draw(c.get_canvas_item(), at - Vector2(0, lines.get_line_ascent(0)), color)
	else: c.draw_multiline_string(font(kind), at, tie(value), HORIZONTAL_ALIGNMENT_LEFT, width, size, -1, color)
	return tall(value, width, size, kind)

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

## A panel: a rectangle, or one with the lower right corner cut off.
static func sheet(rect: Rect2, notch := true) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	if not notch: return PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	return PackedVector2Array([a, Vector2(b.x, a.y), Vector2(b.x, b.y - CUT.y), Vector2(b.x - CUT.x, b.y), Vector2(a.x, b.y)])

static func plate(c: CanvasItem, rect: Rect2, color := Color(PANEL, 0.92), edge := Color(0, 0, 0, 0), notch := true, thick := 3.0) -> void:
	if notch:
		c.draw_colored_polygon(sheet(rect), color)
		# Smooths the slanted side, the only one that needs it.
		c.draw_line(rect.end - Vector2(0, CUT.y), rect.end - Vector2(CUT.x, 0), color, 1.0, true)
	else: c.draw_rect(rect, color)
	if edge.a <= 0.0: return
	var line := sheet(rect.grow(-thick * 0.5), notch)
	line.append(line[0])
	line.append(line[1])
	c.draw_polyline(line, edge, thick, notch)

static var aura := StyleBoxFlat.new()

## Light falling out from behind a surface. Draw it first.
static func shine(c: CanvasItem, rect: Rect2, color: Color, strength := 0.5, reach := 22) -> void:
	if strength <= 0.01: return
	aura.bg_color = Color(color, 0)
	aura.shadow_color = Color(color, strength)
	aura.shadow_size = reach
	aura.draw(c.get_canvas_item(), rect.grow(-4))

const LOGO := preload("res://game/assets/logo.svg")

## The name of the game as a drawing (source/build_logo.gd); at is its upper left corner.
static func logo(c: CanvasItem, at: Vector2, wide: float) -> void:
	c.draw_texture_rect(LOGO, Rect2(at, Vector2(wide, wide * LOGO.get_height() / LOGO.get_width())), false)

## Big letters as a neon sign: the light is around them, the letters themselves stay clean.
static func neon(c: CanvasItem, at: Vector2, value: String, size: int, color := PAPER, light := HOT) -> void:
	value = set_as(value, "title")
	for i in 12:       # many faint rings, so that no edge shows between them
		c.draw_string_outline(font("title"), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(size * lerpf(0.40, 0.03, i / 11.0)), Color(light, lerpf(0.008, 0.045, i / 11.0) * color.a))
	c.draw_string(font("title"), at + Vector2(size * 0.035, size * 0.02), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(light, 0.75 * color.a))
	c.draw_string(font("title"), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

## A sign over the battlefield; returns where it ended up.
static func tag(c: CanvasItem, middle: Vector2, value: String, size := 24, back := PANEL, ink := PAPER, mark := "") -> Rect2:
	var room := wide(value, size, "head")
	var tall := size + 14.0
	var lead := tall if mark != "" else 12.0
	var rect := Rect2((middle - Vector2(room + lead + 12.0, tall) * 0.5).round(), Vector2(room + lead + 12.0, tall).round())
	c.draw_rect(rect, back)
	if mark != "": icon(c, mark, rect.position + Vector2(tall * 0.5, tall * 0.5), size * 0.36, ink)
	text(c, rect.position + Vector2(lead, tall * 0.5 + size * 0.36), value, size, ink, "head")
	return rect

## A single mark on a square.
static func stamp(c: CanvasItem, middle: Vector2, mark: String, side := 40.0, ink := PAPER, back := PANEL) -> void:
	c.draw_rect(Rect2((middle - Vector2.ONE * side * 0.5).round(), Vector2.ONE * side), back)
	icon(c, mark, middle.round(), side * 0.32, ink)

## The one frame of all full screens: between the title and the last row.
static func frame(size: Vector2) -> Rect2:
	var room := minf(1760.0, size.x - 2 * EDGE)
	return Rect2(roundf((size.x - room) * 0.5), TOP, room, size.y - TOP - FOOT - 32.0)

## A key of the keyboard; returns its width.
static func key(c: CanvasItem, at: Vector2, label: String, size := 24) -> float:
	var room := maxf(36.0, wide(label, size, "head") + 20.0)
	c.draw_rect(Rect2(at, Vector2(room, 36)), RAISED)
	c.draw_rect(Rect2(at + Vector2(0, 33), Vector2(room, 3)), LINE)
	text(c, at + Vector2(0, 26), label, size, PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, room)
	return room

## Whoever it is, in a square of the player's colour. `free`: claws reach out of it, but not under its lower edge.
static func badge(c: CanvasItem, kind: String, rect: Rect2, side := 0, fade := 1.0, free := false) -> void:
	c.draw_rect(rect, Color(SIDES[side].lerp(INK, 0.80), fade))
	c.draw_texture_rect(glare(), rect, false, Color(SIDES[side].lerp(HOT, 0.25), 0.42 * fade))
	if free: whole(c, kind, rect, side, fade, rect.end.y)
	else: face(c, kind, rect, side, fade)

## The portrait alone. Whoever sits on the right looks to the left.
static func face(c: CanvasItem, kind: String, rect: Rect2, side := 0, fade := 1.0) -> void:
	var left := side % 2 == 1
	var shot := Portraits.of(kind, tones[side], flags[side], left)
	if left and kind != "giant" and Portraits.FACES.has(kind): rect.size.x = -rect.size.x      # mirrored
	if shot != null: c.draw_texture_rect(shot, rect, false, Color(1, 1, 1, fade))

## The same with everything that the square cuts off: claws and feelers reach out of `rect`, but never under `floor`, where the words are.
static func whole(c: CanvasItem, kind: String, rect: Rect2, side := 0, fade := 1.0, floor := INF) -> void:
	var left := side % 2 == 1
	var name := Portraits.label([kind, tones[side], flags[side], left and kind == "giant"])
	if Portraits.wholes.has(name): reach_out(c, Portraits.wholes[name], rect, left and kind != "giant", fade, floor)
	else: face(c, kind, rect, side, fade)

static func reach_out(c: CanvasItem, picture: Array, rect: Rect2, mirrored := false, fade := 1.0, floor := INF) -> void:
	var shot: Texture2D = picture[0]
	var part: Rect2 = picture[1]
	if mirrored: part.position.x = 1.0 - part.end.x
	var to := Rect2(rect.position + part.position * rect.size, part.size * rect.size)
	var seen := clampf((floor - to.position.y) / to.size.y, 0.0, 1.0)
	to.size.y *= seen
	if mirrored: to.size.x = -to.size.x
	c.draw_texture_rect_region(shot, to, Rect2(Vector2.ZERO, shot.get_size() * Vector2(1, seen)), Color(1, 1, 1, fade))

## A module, or the empty place for one.
static func slot(c: CanvasItem, kind: String, rect: Rect2, fade := 1.0) -> void:
	if kind == "":
		c.draw_rect(rect.grow(-1), Color(PAPER, 0.16 * fade), false, 2.0)
		return
	c.draw_rect(rect, Color(Color("4a4a8c"), fade))
	var face := Portraits.of(kind)
	if face != null: c.draw_texture_rect(face, rect.grow(-rect.size.x * 0.06), false, Color(1, 1, 1, fade))

static func rule(c: CanvasItem, from: Vector2, length: float, color := LINE, thick := 2.0) -> void:
	c.draw_rect(Rect2(from, Vector2(length, thick)), color)

## Health and progress: a row of short bars. `lost` of the lit ones are about to go.
static func pips(c: CanvasItem, at: Vector2, value: int, total: int, on: Color, off: Color, w := 16.0, h := 5.0, gap := 4.0, lost := 0, flash := PAPER) -> void:
	for i in total:
		c.draw_rect(Rect2(at + Vector2(i * (w + gap), 0), Vector2(w, h)), off if i >= value else (flash if i >= value - lost else on))

## The same, stretched over a given width with every joint on a whole point.
static func gauge(c: CanvasItem, rect: Rect2, value: int, total: int, on: Color, off: Color, gap := 4.0, lost := 0, flash := PAPER) -> void:
	for i in total:
		var from := roundf(i * (rect.size.x + gap) / total)
		var to := roundf((i + 1) * (rect.size.x + gap) / total) - gap
		c.draw_rect(Rect2(rect.position + Vector2(from, 0), Vector2(to - from, rect.size.y)), off if i >= value else (flash if i >= value - lost else on))

## A round light with a soft edge.
static func glare() -> GradientTexture2D:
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
	return haze

## A soft dark pool behind text that sits directly on the scene.
static func shade(c: CanvasItem, center: Vector2, reach: Vector2, strength := 0.7) -> void:
	c.draw_texture_rect(glare(), Rect2(center - reach, reach * 2.0), false, Color(0.012, 0.008, 0.035, strength))

# --- icons: solid white shapes in assets/icons, tinted here -------------------

static var icons := {}

static func icon(c: CanvasItem, kind: String, at: Vector2, r: float, color: Color) -> void:
	if not icons.has(kind): icons[kind] = load("res://game/assets/icons/%s.svg" % kind)
	var half := roundf(r * 1.25)
	c.draw_texture_rect(icons[kind], Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0), false, color)

## A small arrow for turning over.
static func arrow(c: CanvasItem, at: Vector2, r: float, way: int, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(way * r, 0), at + Vector2(-way * r * 0.6, -r), at + Vector2(-way * r * 0.6, r)]), color)
