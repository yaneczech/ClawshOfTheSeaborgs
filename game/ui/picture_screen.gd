class_name PictureScreen
extends Control
## Window and graphics. The scene stays visible beside it, so that every change is seen at once.

signal closed
signal changed
const LABEL := 340.0
const DIAL := Vector2(380, 48)
const ROW := 54.0
const WIDE := LABEL + 380.0
const ROWS := ["window", "vsync", "fps", "", "preset", "scale", "edges", "shadows", "ao", "glow", "blur", "fans"]
var chips := {}
var frames := 60.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	for key in ROWS:
		if key == "": continue
		var chip := Chip.new("", Vector2.ZERO, DIAL, "switch" if key != "preset" and not Words.PICTURE[key] is Array else "dial")
		chip.font_size = 26
		chip.stepped.connect(func(way: int): turn(key, way))
		add_child(chip)
		chips[key] = chip
	var done := SeaPage.main_chip(Words.PAUSE.done)
	done.pad = "b"
	done.pressed.connect(func(): closed.emit())
	add_child(done)
	chips.done = done
	var reset := Chip.new(Words.PICTURE.reset, Vector2.ZERO, Vector2(200, 56), "link")
	reset.font_size = 26
	reset.pressed.connect(func():
		Picture.now.merge(Picture.defaults(), true)
		changed.emit()
		name_all())
	add_child(reset)
	chips.reset = reset
	arrange()
	resized.connect(arrange)
	name_all()

func turn(key: String, way: int) -> void:
	if key == "preset":
		var at := Picture.preset()
		# From a mixture of one's own the first step leads to the usual one.
		Picture.now.merge(Picture.PRESETS[2 if at < 0 else posmod(at + way, Picture.PRESETS.size())], true)
	else:
		Picture.now[key] = posmod(Picture.now[key] + way, Picture.many(key))
		if key == "window" and Picture.now.window == 1 and not Picture.borders(): Picture.now.window = 2 if way > 0 else 0
	changed.emit()
	name_all()

func name_all() -> void:
	for key in ROWS:
		if key == "": continue
		var chip: Chip = chips[key]
		if key == "preset": chip.caption = Words.PICTURE.preset[Picture.preset()] if Picture.preset() >= 0 else Words.PICTURE.own
		elif chip.look == "dial": chip.caption = Words.PICTURE[key][Picture.now[key]]
		else:
			chip.active = Picture.now[key] > 0
			chip.caption = Words.PICTURE.on if chip.active else Words.PICTURE.off

func row(index: int) -> float: return Ui.TOP + index * ROW - (ROW * 0.5 if index > 3 else 0.0)

func arrange() -> void:
	var left := Ui.frame(size).position.x
	for index in ROWS.size():
		if ROWS[index] != "": chips[ROWS[index]].position = Vector2(left + LABEL, row(index))
	chips.reset.position = Vector2(left + WIDE - chips.reset.size.x, 92)
	chips.done.position = Vector2(left + WIDE - Ui.MAIN.x, size.y - Ui.FOOT)
	queue_redraw()

func _process(delta: float) -> void:
	frames = lerpf(frames, Engine.time_scale / maxf(delta, 0.0001), 0.05)
	queue_redraw()

func _draw() -> void:
	var left := Ui.frame(size).position.x
	draw_rect(Rect2(0, 0, left + WIDE + 112, size.y), Ui.INK)      # wide enough to cover the logo of the menu
	Ui.neon(self, Vector2(left - 4, 136), Words.PICTURE.title, 96)
	for index in ROWS.size():
		if ROWS[index] == "": Ui.rule(self, Vector2(left, row(index) + 12), WIDE, Color(Ui.PAPER, 0.18))
		else: Ui.text(self, Vector2(left, row(index) + 33), Words.PICTURE.names[ROWS[index]], 26, Ui.GOLD if ROWS[index] == "preset" else Ui.PAPER)
	Ui.text(self, Vector2(left, size.y - Ui.FOOT + 44), str(roundi(frames)), 44, Ui.PAPER, "head")
	Ui.text(self, Vector2(left, size.y - Ui.FOOT + 78), Words.PICTURE.speed, 24, Ui.MUTED)
