class_name PickScreen
extends SeaPage
## Which game: above the three that teach it step by step, below the wilder ones. The better choice for now is marked.

signal chosen(card: int)
signal back
const GAP := 24.0
const LABEL := 44.0          # the name of a row
const WORDS := 144.0
var advised := 0
var hot := -1
var alone := true           # false when friends are connected; then nobody has to be chosen here
var flags := [0, 1, 2, 3]    # the faction of the first player and of the others
var rival := -1              # who the second player is, see Words.DRIVERS
var leave := Chip.new(Words.PICK.back, Vector2.ZERO, Vector2(120, 64), "link")
var driver := Chip.new("", Vector2.ZERO, Vector2(340, 56), "dial")
var flag := Chip.new("", Vector2.ZERO, Vector2(300, 56), "dial")

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	out = leave
	leave.pressed.connect(func(): back.emit())
	driver.font_size = 28
	driver.stepped.connect(func(way: int): rival = posmod(rival + 1 + way, 4) - 1)
	add_child(leave)
	add_child(driver)
	flag.font_size = 28
	flag.stepped.connect(func(way: int):
		var next := posmod(flags[0] + way, 4)
		flags[flags.find(next)] = flags[0]
		flags[0] = next
		Ui.wear(flags))
	add_child(flag)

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
	driver.position = Vector2(frame().end.x - driver.size.x, 88)
	flag.visible = alone
	flag.caption = Words.SIDES[flags[0]]
	flag.position = Vector2(driver.position.x - Ui.wide(Words.PICK.against, 28, "head") - 72 - flag.size.x, 88)
	hot = -1
	for i in Defs.CARDS.size():
		if spot(i).has_point(get_local_mouse_position()): hot = i
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hot >= 0 else CURSOR_ARROW

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in Defs.CARDS.size():
			if spot(i).has_point(event.position):
				Sfx.play("click")
				chosen.emit(i)
				return

func _draw() -> void:
	sea()
	heading(Words.PICK.title)
	if alone: Ui.text(self, driver.position + Vector2(-324, 38), Words.PICK.against, 28, Ui.MUTED, "head", HORIZONTAL_ALIGNMENT_RIGHT, 300)
	if alone: Ui.text(self, flag.position + Vector2(-324, 38), Words.PICK.side, 28, Ui.MUTED, "head", HORIZONTAL_ALIGNMENT_RIGHT, 300)
	for i in [0, 3]: Ui.text(self, spot(i).position - Vector2(0, 14), Words.PICK.learn if i == 0 else Words.PICK.wild, 28, Ui.MUTED, "head")
	for i in Defs.CARDS.size():
		var rect := spot(i)
		var band := card(rect, hot == i, Words.GAMES[i][0], Words.GAMES[i][1], WORDS)
		picture(i, band.get_center(), band.size.y - 32.0, band.size.x - 48.0)
		if i != advised: continue
		var tip: String = Words.PICK.tip if i == 0 else Words.PICK.tip_next
		# On the edge of the card, so that it covers no picture.
		var room := Ui.wide(tip, 24, "head") + 32
		draw_rect(Rect2(rect.end.x - room, rect.position.y - 40, room, 40), Ui.GOLD)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6)), Ui.GOLD)
		Ui.text(self, Vector2(rect.end.x - room + 16, rect.position.y - 11), tip, 24, Ui.INK, "head")

## What each game is about, in a strip `tall` points high and `wide` points wide around the middle.
func picture(index: int, middle: Vector2, tall: float, wide: float) -> void:
	var animals := func(kinds: Array, sides: Array):
		var side := minf(tall, (wide - (kinds.size() - 1) * 8.0) / kinds.size())
		for k in kinds.size(): specimen(kinds[k], middle + Vector2((k - (kinds.size() - 1) * 0.5) * (side + 8.0), 0), side, sides[k])
	var parts := func(kinds: Array):
		var side := minf(tall * 0.8, (wide - (kinds.size() - 1) * 8.0) / kinds.size())
		for k in kinds.size(): Ui.slot(self, kinds[k], Rect2((middle + Vector2((k - (kinds.size() - 1) * 0.5) * (side + 8.0), 0) - Vector2.ONE * side * 0.5).round(), Vector2.ONE * side))
	match index:
		0: animals.call(["lobster", "crab"], [0, 1])
		1: parts.call(Defs.BASIC)
		2: animals.call(Defs.BORGS.keys(), [0, 1, 0, 1, 0])
		3:
			animals.call(["boxer", "hermit"], [0, 1])
			Ui.stamp(self, middle, "punch", 44)
		4: animals.call(["crab", "lobster", "shrimp", "boxer"], [0, 1, 2, 3])
		5: parts.call(["saw", "rocket", "harpoon"])
		6:
			var points := PackedVector2Array()
			for k in 7: points.append(middle + Vector2.from_angle(PI / 6 + k * PI / 3) * Vector2(tall * 0.72, tall * 0.5))
			draw_colored_polygon(points.slice(0, 6), Color(Ui.GOLD, 0.16))
			draw_polyline(points, Ui.GOLD, 4.0, true)
			specimen("crab", middle, tall * 0.56, 0)
