class_name PickScreen
extends SeaPage
## Which game: above the three that teach it step by step, below the wilder ones. The better choice for now is marked.

signal chosen(card: int)
signal back
const GAP := 24.0
const LABEL := 44.0          # the name of a row
const WORDS := 158.0
var advised := 0
var hot := -1
var alone := true           # false when friends are connected; then nobody has to be chosen here
var flags := [0, 1, 2, 3]    # the faction of the first player and of the others
var tones := [0, 1, 2, 3]    # and their colours
var rival := -1              # who the second player is, see Words.DRIVERS
var leave := Chip.new(Words.PICK.back, Vector2.ZERO, Vector2(120, 64), "link")
var driver := Chip.new("", Vector2.ZERO, Vector2(320, 56), "dial")
var signs: Array[Chip] = []  # what both sides wear: the sign and the colour of each
var dyes: Array[Dyes] = []

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	out = leave
	leave.pressed.connect(func(): back.emit())
	driver.font_size = 28
	driver.stepped.connect(func(way: int): rival = posmod(rival + 1 + way, 4) - 1)
	add_child(leave)
	add_child(driver)
	for who in 2:
		var chip := Chip.new("", Vector2.ZERO, Vector2(264, 56), "dial")
		chip.font_size = 28
		chip.stepped.connect(func(way: int):
			var next := posmod(flags[who] + way, 4)
			if next == flags[1 - who]: next = posmod(next + way, 4)
			take(flags, who, next))
		add_child(chip)
		signs.append(chip)
		var row := Dyes.new()
		row.may = func(tone): return tone != tones[1 - who]
		row.chosen.connect(func(tone: int): take(tones, who, tone))
		add_child(row)
		dyes.append(row)

## Only what the other side does not wear; nobody's choice ever changes under their hands.
func take(what: Array, who: int, one: int) -> void:
	if one == what[1 - who]: return
	what[what.find(one)] = what[who]
	what[who] = one
	Ui.wear(flags, tones)

func spot(index: int) -> Rect2:
	var area := frame()
	var many := 3 if index < 3 else 4
	var wide := floorf((area.size.x - (many - 1) * GAP) / many)
	var tall := minf(400.0, (area.size.y - GAP) * 0.5 - LABEL)
	return Rect2(area.position + Vector2((index if index < 3 else index - 3) * (wide + GAP), LABEL + (0.0 if index < 3 else tall + GAP + LABEL)), Vector2(wide, tall))

func _process(delta: float) -> void:
	super(delta)
	foot([leave])
	driver.visible = alone
	driver.caption = Words.DRIVERS[rival + 2]
	for who in 2:
		dyes[who].visible = alone
		dyes[who].mine = tones[who]
		dyes[who].position = Vector2(frame().end.x - dyes[who].size.x, 60 + who * 64)
		signs[who].visible = alone
		signs[who].caption = Words.SIDES[flags[who]]
		signs[who].position = Vector2(dyes[who].position.x - 24 - signs[who].size.x, 48 + who * 64)
	driver.position = signs[1].position - Vector2(driver.size.x + 16, 0)
	hot = -1
	for i in Defs.CARDS.size():
		if spot(i).has_point(Ui.mouse(self)): hot = i
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hot >= 0 else CURSOR_ARROW

func targets() -> Array: return range(Defs.CARDS.size()).map(func(i): return {"rect": spot(i), "act": take_card.bind(i), "best": i == advised})

func take_card(index: int) -> void:
	Sfx.play("click")
	chosen.emit(index)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in Defs.CARDS.size():
			if spot(i).has_point(event.position):
				take_card(i)
				return

func _draw() -> void:
	sea()
	heading(Words.PICK.title)
	if alone: Ui.text(self, driver.position + Vector2(-324, 38), Words.PICK.against, 28, Ui.MUTED, "head", HORIZONTAL_ALIGNMENT_RIGHT, 300)
	if alone: Ui.text(self, signs[0].position + Vector2(-324, 38), Words.PICK.side, 28, Ui.MUTED, "head", HORIZONTAL_ALIGNMENT_RIGHT, 300)
	for i in [0, 3]: Ui.text(self, spot(i).position - Vector2(0, 14), Words.PICK.learn if i == 0 else Words.PICK.wild, 28, Ui.MUTED, "head")
	for i in Defs.CARDS.size():
		var rect := spot(i)
		var band := card(rect, hot == i, Words.GAMES[i][0], Words.GAMES[i][1], WORDS)
		picture(i, band, 1.08 if hot == i else 1.0)
		var fact: String = Words.PICK.facts[i]
		var wide := Ui.wide(fact, 24, "head") + 24.0
		draw_rect(Rect2(band.end - Vector2(wide, 36), Vector2(wide, 36)), Color(Ui.PANEL, 0.92))
		Ui.text(self, band.end - Vector2(wide - 12, 10), fact, 24, Ui.PAPER, "head")
		# Against whom, right on the card one is about to take.
		if alone and hot == i:
			var foes: String = Words.PICK.versus[rival + 1] if i != 4 else Words.PICK.crowd
			var line := Rect2(band.position + Vector2(0, 6), Vector2(rect.size.x, 40))
			draw_rect(line, Color(Ui.GOLD, 0.94))
			Ui.text(self, line.position + Vector2(16, 29), foes, Chip.fit(foes, 26, rect.size.x - 32, "head"), Ui.INK, "head")
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6 if hot == i else 3)), Ui.GOLD if hot == i else Color(Ui.AQUA, 0.55))
		if i != advised: continue
		var tip: String = Words.PICK.tip if i == 0 else Words.PICK.tip_next
		# On the edge of the card, so that it covers no picture.
		var room := Ui.wide(tip, 24, "head") + 32
		# The frame of whoever chooses without a mouse goes around the card, so the label steps over it.
		var up := 12.0 if Pad.paging and hot == i else 0.0
		draw_rect(Rect2(rect.end.x - room, rect.position.y - 40 - up, room, 40), Ui.GOLD)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6)), Ui.GOLD)
		Ui.text(self, Vector2(rect.end.x - room + 16, rect.position.y - 11 - up), tip, 24, Ui.INK, "head")

## What each game is about, over the whole upper part of its card.
func picture(index: int, band: Rect2, zoom: float) -> void:
	match index:
		0: fighters(band, ["lobster", "crab"], [0, 1], zoom)
		1: heap(band, Defs.BASIC, zoom)
		2: fighters(band, ["crab", "shrimp", "fiddler", "hermit", "boxer"], [0, 1, 0, 1, 0], zoom)
		3:
			fighters(band, ["boxer", "hermit"], [0, 1], zoom)
			Ui.stamp(self, band.get_center(), "punch", 48, Ui.INK, Ui.GOLD)
		4:
			fighters(band, ["crab", "lobster", "shrimp", "boxer"], [0, 1, 2, 3], zoom)
			# The water boils from below.
			for i in 6: draw_rect(Rect2(band.position.x, band.end.y - 6 - i * 7, band.size.x, 6 + i * 7), Color(Ui.RED, 0.10))
		5: heap(band, ["saw", "rocket", "harpoon"], zoom)
		6:
			var middle := band.get_center()
			for side in [-1, 1]: cut_out("lobster" if side < 0 else "shrimp", whole(band), middle + Vector2(side * band.size.x * 0.36, band.size.y * 0.12), band.size.y * 0.95, 0 if side < 0 else 1, 0.38)
			var points := PackedVector2Array()
			for k in 7: points.append(middle + Vector2(0, band.size.y * 0.16) + Vector2.from_angle(k * PI / 3) * Vector2(band.size.y * 0.86, band.size.y * 0.30))
			draw_colored_polygon(points.slice(0, 6), Color(Ui.GOLD, 0.24))
			draw_polyline(points, Ui.GOLD, 4.0, true)
			cut_out("crab", whole(band), middle - Vector2(0, band.size.y * 0.04), band.size.y * 1.12 * zoom, 0)

static func whole(band: Rect2) -> PackedVector2Array: return PackedVector2Array([band.position, Vector2(band.end.x, band.position.y), band.end, Vector2(band.position.x, band.end.y)])

## Everybody in a strip of their own colour, cut slantwise.
func fighters(band: Rect2, kinds: Array, sides: Array, zoom: float) -> void:
	var step := band.size.x / kinds.size()
	var lean := band.size.y * 0.16
	for k in kinds.size():
		var from := band.position.x + k * step
		var left := lean if k > 0 else 0.0
		var right := lean if k < kinds.size() - 1 else 0.0
		var shape := PackedVector2Array([Vector2(from + left, band.position.y), Vector2(from + step + right, band.position.y), Vector2(from + step - right, band.end.y), Vector2(from - left, band.end.y)])
		var tone: Color = Ui.SIDES[sides[k]]
		draw_polygon(shape, PackedColorArray([tone.lerp(Ui.INK, 0.62), tone.lerp(Ui.INK, 0.62), tone.lerp(Ui.INK, 0.86), tone.lerp(Ui.INK, 0.86)]))
		cut_out(kinds[k], shape, Vector2(from + step * 0.5, band.get_center().y), maxf(band.size.y * 1.22, step * 1.02) * zoom, sides[k])
		if k > 0: draw_line(shape[0], shape[3], Ui.PANEL, 5.0, true)

## A portrait of any size that does not leave the shape.
func cut_out(kind: String, shape: PackedVector2Array, middle: Vector2, side: float, player: int, fade := 1.0) -> void:
	var face := Portraits.of(kind, Ui.tones[player], Ui.flags[player], player % 2 == 1)
	if face == null: return
	for part in Geometry2D.intersect_polygons(shape, whole(Rect2(middle - Vector2.ONE * side * 0.5, Vector2.ONE * side))):
		var uv := PackedVector2Array()
		for point in part:
			var at := (point - middle) / side + Vector2(0.5, 0.5)
			uv.append(Vector2(1.0 - at.x, at.y) if player % 2 == 1 else at)
		draw_polygon(part, PackedColorArray([Color(1, 1, 1, fade)]), uv, face)

## Modules thrown over one another.
func heap(band: Rect2, kinds: Array, zoom: float) -> void:
	draw_rect(band, Ui.RAISED)
	draw_texture_rect(Ui.glare(), Rect2(band.get_center() - Vector2(band.size.x * 0.5, band.size.y * 0.5), band.size), false, Color(Ui.HOT, 0.20))
	var step := band.size.x / (kinds.size() + 0.3)
	var side := minf(band.size.y * 0.94, step * 1.22) * zoom
	for k in kinds.size():
		var face := Portraits.of(kinds[k])
		if face == null: continue
		draw_set_transform(Vector2(band.position.x + step * (k + 0.65), band.get_center().y + (-1 if k % 2 == 0 else 1) * band.size.y * 0.05), [-0.16, 0.12, -0.08][k % 3])
		draw_texture_rect(face, Rect2(-Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
	draw_set_transform(Vector2.ZERO)
