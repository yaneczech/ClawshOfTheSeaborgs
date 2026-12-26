extends SceneTree
## Draws the logo of the game as one vector picture, a comic word with a fault in its signal.
## Godot --headless --path . -s res://game/source/build_logo.gd      (writes assets/logo.svg, or TO=<file>)

const OUT := "res://game/assets/logo.svg"
const INK := "080714"
const PAPER := "ffffff"
const AQUA := "7fe9f2"
const HOT := "ff3fb0"
const DEEP := "a3167c"
const GOLD := "ffb01f"
const NEON := "19e6ff"
const NIGHT := "2b1466"
const BOX := Vector2(1400, 690)
const HUB := Vector2(690, 3045)     # the letters stand like a fan around this point
const FOOT := 2600.0                # and this far from it
const DEPTH := Vector2(24, 26)      # how far the letters stand out, to the lower right

## The first letter is a claw. M and L take a point, C two handles and a point.
const CLAW := "M 244 124 C 246 58 204 0 126 0 C 44 0 0 72 0 165 C 0 262 46 330 128 330 C 206 330 250 284 248 214 C 226 244 196 258 164 254 L 150 228 L 136 246 L 122 218 L 108 226 C 98 206 94 186 94 165 C 94 144 98 124 108 104 L 124 114 L 134 86 L 150 102 L 162 74 C 196 72 226 92 244 124"
const TIPS := ["M 244 124 C 245 88 232 52 202 28 C 200 46 202 62 206 82 C 222 92 234 106 244 124", "M 248 214 C 250 256 234 290 206 311 C 200 294 198 268 204 244 C 222 238 236 230 248 214"]
const JOINT := "M 2 128 C 32 112 66 116 95 144"
## The others: [outline, hole], all 400 tall, narrow, with strokes of one weight.
const LETTERS := {
	"L": [[0,0, 74,0, 74,326, 142,326, 142,400, 0,400], []],
	"A": [[54,0, 136,0, 190,400, 114,400, 106,326, 84,326, 76,400, 0,400], [95,110, 105,256, 85,256]],
	"W": [[0,0, 72,0, 86,250, 108,60, 162,60, 184,250, 198,0, 270,0, 236,400, 154,400, 135,220, 116,400, 34,400], []],
	"S": [[36,0, 160,0, 160,74, 86,74, 74,86, 74,150, 86,162, 130,162, 166,198, 166,364, 130,400, 6,400, 6,326, 80,326, 92,314, 92,250, 80,238, 36,238, 0,202, 0,36], []],
	"H": [[0,0, 72,0, 72,158, 104,158, 104,0, 176,0, 176,400, 104,400, 104,236, 72,236, 72,400, 0,400], []],
}
## letter, its left edge, how large, how turned (degrees) before the fan opens
const PLACES := [["L", 166.0, 1.00, 1.5], ["A", 318.0, 0.97, -1.5], ["W", 488.0, 0.98, 1.0], ["S", 768.0, 1.01, -2.0], ["H", 958.0, 1.04, 0.5]]
const WIDE := 1136.0
const LEAN := 0.17                  # the whole word leans forward
## Where the signal tears: [from, to, how far aside], in the heights of the letters.
const TEARS := [[88.0, 112.0, 22.0], [270.0, 290.0, -20.0]]

var parts: PackedStringArray = []
var torn := true                    # the claw is the one thing that holds together

func _initialize() -> void:
	var letters := []           # [outline, hole], the claw last: it holds the L
	for one in PLACES:
		var shape: Array = LETTERS[one[0]].map(points)
		var wide := 0.0
		for p in shape[0]: wide = maxf(wide, p.x)
		var place := Transform2D(deg_to_rad(one[3]), Vector2.ONE * one[2], 0.0, Vector2(one[1] + wide * 0.5, 200)) * Transform2D(0, Vector2(-wide * 0.5, -200))
		letters.append(shape.map(func(s): return fan(place * s)))
	var hold := Transform2D(deg_to_rad(-3.0), Vector2(0.84, 1.30), 0.0, Vector2(104, 200)) * Transform2D(0, Vector2(-124, -165))
	torn = false
	letters.append([fan(hold * flat(CLAW)), PackedVector2Array()])
	panel()
	# One dark block under everything, then the sides, then the faces.
	for one in letters: shape_of(one, INK, INK, 34, Vector2.ZERO)
	for i in 14: for one in letters: shape_of(one, INK, INK, 26, DEPTH * (i + 1) / 14.0)
	# The other half of the picture arrives a little early: a cold edge at the upper left.
	for one in letters: shape_of(one, INK, INK, 26, Vector2(-15, -7))
	for one in letters: shape_of(one, NEON, NEON, 11, Vector2(-15, -7))
	for one in letters: shape_of(one, INK, INK, 24, Vector2.ZERO)
	for one in letters:
		# The claw lies over the L with its own edge.
		if one == letters[-1]:
			for i in 8: shape_of(one, INK, INK, 22, DEPTH * i / 8.0)
		for i in range(14, 0, -1): shape_of(one, DEEP if i > 6 else HOT, DEEP if i > 6 else HOT, 3, DEPTH * i / 14.0)
	for one in letters:
		if one == letters[-1]: shape_of(one, INK, INK, 24, Vector2.ZERO)
		shape_of(one, PAPER, INK, 11, Vector2.ZERO, true)
		raster(one)
		if one == letters[-1]:
			for tip in TIPS: parts.append('<path d="%s" fill="#%s"/>' % [line(fan(hold * flat(tip))), HOT])
			var seam := fan(hold * flat(JOINT), false)
			parts.append('<path d="%s" fill="none" stroke="#%s" stroke-width="9" stroke-linecap="round"/>' % [line(seam, false), INK])
			for ring in [[25, INK], [18, GOLD]]: circle(fan_at(hold * Vector2(50, 176)), ring[0], ring[1])
			# A screw, the one the whole campaign is about.
			parts.append('<path d="%s" fill="none" stroke="#%s" stroke-width="7"/>' % [line(fan(hold * PackedVector2Array([Vector2(37, 185), Vector2(63, 167)]), false), false), INK])
		shape_of(one, "", INK, 11, Vector2.ZERO)
	sparks()
	label()
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">\n%s\n</svg>\n' % [BOX.x * 1.5, BOX.y * 1.5, BOX.x, BOX.y, "\n".join(parts)]
	FileAccess.open(OS.get_environment("TO") if OS.has_environment("TO") else OUT, FileAccess.WRITE).store_string(svg)
	print("LOGO ", svg.length() / 1024, " kB")
	quit()

## Opens the fan: x runs along the arc, y = 400 is where the letters stand.
func fan_at(p: Vector2) -> Vector2:
	var x := p.x + (200.0 - p.y) * LEAN
	for tear in TEARS: if torn and p.y >= tear[0] and p.y < tear[1]: x += tear[2]
	return HUB + Vector2.from_angle(((x - WIDE * 0.5) * 0.955 - 14.0) / FOOT - PI / 2) * (FOOT + 400.0 - p.y)

func fan(shape: PackedVector2Array, closed := true) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in shape.size() if closed else shape.size() - 1:
		var from := shape[i]
		var to := shape[(i + 1) % shape.size()]
		var bits := maxi(1, int(from.distance_to(to) / 30.0))
		var stops := []
		for k in bits: stops.append(k / float(bits))
		if absf(to.y - from.y) > 0.01:       # a clean step on both sides of every tear
			for tear in TEARS:
				for k in 2:
					var cut: float = (tear[k] - from.y) / (to.y - from.y)
					if cut > 0.001 and cut < 0.999: stops.append_array([cut - 0.0004, cut + 0.0004])
		stops.sort()
		for k in stops: result.append(fan_at(from.lerp(to, k)))
	if not closed: result.append(fan_at(shape[-1]))
	return result

func points(list: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(0, list.size(), 2): result.append(Vector2(list[i], list[i + 1]))
	return result

## A path with curves as many short lines.
func flat(path: String) -> PackedVector2Array:
	var bits := path.split(" ")
	var result := PackedVector2Array()
	var at := 0
	while at < bits.size():
		var read := func(k: int) -> Vector2: return Vector2(float(bits[at + 1 + k * 2]), float(bits[at + 2 + k * 2]))
		if bits[at] == "C":
			var from := result[-1]
			for i in 14: result.append(from.bezier_interpolate(read.call(0), read.call(1), read.call(2), (i + 1) / 14.0))
			at += 7
		else:
			result.append(read.call(0))
			at += 3
	return result

func line(shape: PackedVector2Array, closed := true) -> String:
	var bits: PackedStringArray = []
	for p in shape: bits.append("%.1f %.1f" % [p.x, p.y])
	return "M" + "L".join(bits) + ("Z" if closed else "")

func shape_of(one: Array, fill: String, edge: String, thick: float, move: Vector2, _face := false) -> void:
	var d := line(Transform2D(0, move) * one[0])
	if not (one[1] as PackedVector2Array).is_empty(): d += line(Transform2D(0, move) * one[1])
	parts.append('<path d="%s" fill="%s" fill-rule="evenodd" stroke="#%s" stroke-width="%.1f" stroke-linejoin="round"/>' % [d, "none" if fill == "" else "#" + fill, edge, thick])

func circle(at: Vector2, r: float, color: String) -> void: parts.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#%s"/>' % [at.x, at.y, r, color])

## Printed dots growing towards the bottom, cut off at the edge of the letter.
func raster(one: Array) -> void:
	const STEP := 13.0
	for row in 100:
		var y := row * STEP * 0.5
		for column in 112:
			var at := Vector2(column * STEP + (STEP * 0.5 if row % 2 else 0.0), y)
			var high := at.distance_to(HUB) - FOOT       # over the foot of the letters
			if high > 200.0 or high < -60.0: continue
			var r := clampf(1.0 - high / 200.0, 0.0, 1.0) * 6.4 + 0.8
			var dot := PackedVector2Array()
			for k in 12: dot.append(at + Vector2.from_angle(k * TAU / 12) * r)
			for piece in Geometry2D.intersect_polygons(dot, one[0]):
				if not (one[1] as PackedVector2Array).is_empty() and Geometry2D.is_point_in_polygon(at, one[1]): continue
				parts.append('<path d="%s" fill="#%s"/>' % [line(piece), AQUA])

func path_of(shape: PackedVector2Array, color: String, thick: float, seen := 1.0, closed := false) -> void:
	parts.append('<path d="%s" fill="none" stroke="#%s" stroke-width="%.1f" stroke-opacity="%.2f" stroke-linejoin="miter"/>' % [line(shape, closed), color, thick, seen])

## Behind the word: a splinter of night flying to the right, with the grid of the sea bed in it.
func panel() -> void:
	var edge := points([10,318, 150,262, 96,214, 262,176, 236,112, 420,104, 470,34, 640,66, 800,10, 930,62, 1160,20, 1120,104, 1378,92, 1262,190, 1372,226, 1270,318, 1340,392, 1206,430, 1268,520, 1080,540, 1010,640, 800,612, 640,684, 520,618, 250,650, 300,560, 84,566, 190,464, 40,436, 132,372])
	parts.append('<path d="%s" fill="#%s" stroke="#%s" stroke-width="26" stroke-opacity="0.22" stroke-linejoin="miter"/>' % [line(edge), NIGHT, HOT])
	parts.append('<path d="%s" fill="#%s"/>' % [line(edge), "170b3d"])
	var rows := []
	for i in 9: rows.append(PackedVector2Array([Vector2(0, 330 + 9.0 * pow(i, 1.72)), Vector2(1400, 330 + 9.0 * pow(i, 1.72))]))
	for i in range(-16, 17): rows.append(PackedVector2Array([Vector2(700 + i * 34, 330), Vector2(700 + i * 150, 690)]))
	for row in rows:
		for piece in Geometry2D.intersect_polyline_with_polygon(row, edge): path_of(piece, NEON, 3, 0.45)
	for i in 15:                             # speed lines of a comic, all one way
		var y := 40.0 + i * 20.0
		var from := 60.0 + fmod(i * 317.0, 520.0)
		for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(from, y), Vector2(from + 420 + fmod(i * 211.0, 500.0), y - 34)]), edge): path_of(piece, HOT, 3 + i % 3 * 2, 0.5)
	path_of(edge, HOT, 7, 1.0, true)

## Pieces of the picture that did not make it back in time.
func sparks() -> void:
	torn = true
	for one in [[1160, 90, 40, 12, NEON], [1176, 116, 22, 8, HOT], [1172, 254, 26, 9, HOT], [1178, 272, 54, 14, NEON]]:
		var at := Vector2(one[0], one[1])
		var bit := fan(PackedVector2Array([at, at + Vector2(one[2], 0), at + Vector2(one[2], one[3]), at + Vector2(0, one[3])]))
		parts.append('<path d="%s" fill="#%s" stroke="#%s" stroke-width="5"/>' % [line(bit), one[4], INK])

## The rest of the name on a bent strip, set in the title face of the game.
func label() -> void:
	torn = false
	var tilt := Transform2D(0, Vector2(WIDE * 0.5 + 8, 484))
	var strip := fan(tilt * PackedVector2Array([Vector2(-436, -56), Vector2(424, -56), Vector2(456, -24), Vector2(456, 58), Vector2(-406, 58), Vector2(-436, 28)]))
	parts.append('<path d="%s" fill="#%s" stroke="#%s" stroke-width="12" stroke-linejoin="round"/>' % [line(Transform2D(0, Vector2(12, 14)) * strip), INK, INK])
	parts.append('<path d="%s" fill="#%s" stroke="#%s" stroke-width="10" stroke-linejoin="round"/>' % [line(Transform2D(0, Vector2(-13, 11)) * strip), HOT, INK])
	parts.append('<path d="%s" fill="#%s" stroke="#%s" stroke-width="10" stroke-linejoin="round"/>' % [line(strip), GOLD, INK])
	var face: FontFile = load("res://game/assets/fonts/SairaCondensed-Black.ttf")
	var rid: RID = face.get_rids()[0]
	var server := TextServerManager.get_primary_interface()
	var size := 118
	var words := "OF THE SEABORGS"
	var along := 0.0
	var glyphs := []
	for i in words.length():
		var index := server.font_get_glyph_index(rid, size, words.unicode_at(i), 0)
		glyphs.append([index, along])
		along += server.font_get_glyph_advance(rid, size, index).x + 2.0
	for glyph in glyphs:
		var data := server.font_get_glyph_contours(rid, size, glyph[0])
		if data.is_empty() or data.points.is_empty(): continue
		var place := tilt * Transform2D(0, Vector2(glyph[1] - along * 0.5 + 8, 41)) 
		var d := ""
		var from := 0
		for end in data.contours:
			d += conic(data.points.slice(from, end + 1), place)
			from = end + 1
		parts.append('<path d="%s" fill="#%s"/>' % [d, INK])

## TrueType curves: between two handles in a row lies a point that is not written down.
func conic(list: PackedVector3Array, place: Transform2D) -> String:
	var many := list.size()
	var at := func(i: int) -> Vector2: return Vector2(list[i % many].x, list[i % many].y)
	var on := func(i: int) -> bool: return list[i % many].z == TextServer.CONTOUR_CURVE_TAG_ON
	var start := 0
	while start < many and not on.call(start): start += 1
	var write := func(p: Vector2) -> String:
		var q := fan_at(place * p)
		return "%.2f %.2f " % [q.x, q.y]
	var d: String = "M" + write.call(at.call(start))
	var i := start + 1
	while i <= start + many:
		if on.call(i):
			d += "L" + write.call(at.call(i))
			i += 1
		else:
			var stop: Vector2 = at.call(i + 1) if on.call(i + 1) else (at.call(i) + at.call(i + 1)) * 0.5
			d += "Q" + write.call(at.call(i)) + write.call(stop)
			i += 2 if on.call(i + 1) else 1
	return d + "Z"
