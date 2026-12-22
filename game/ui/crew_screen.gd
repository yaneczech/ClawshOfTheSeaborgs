class_name CrewScreen
extends SeaPage
## The free game: both players put a crew together and agree on the floor. Whatever is there can be played at once.

signal fight
signal back
const ARROW := 46.0
var crews := []
var biome := "reef"
var spots := []              # [Rect2, Callable, text] of everything that can be clicked
var hot := -1
var line := ""
var go := Chip.new(Words.CREW.fight, Vector2.ZERO, Vector2(380, 110), "solid")
var shuffle := Chip.new(Words.CREW.shuffle, Vector2.ZERO, Vector2(120, 64), "link")
var leave := Chip.new(Words.CREW.back, Vector2.ZERO, Vector2(120, 64), "link")

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	go.hot = true
	go.font_size = 54
	go.pressed.connect(func(): fight.emit())
	shuffle.pressed.connect(mix)
	leave.pressed.connect(func(): back.emit())
	for chip in [go, shuffle, leave]: add_child(chip)
	if crews.is_empty(): mix()

func mix() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	crews = [LevelGen.random_crew(rng), LevelGen.random_crew(rng)]
	biome = Defs.BIOMES.keys()[rng.randi() % Defs.BIOMES.size()]

## The next animal nobody else in the crew is; the next module of all.
func turn(who: int, index: int, what: String, way: int) -> void:
	var one: Dictionary = crews[who][index]
	var all: Array = Defs.BORGS.keys() if what == "kind" else Defs.MODULES.keys()
	var at := all.find(one[what])
	while true:
		at = posmod(at + way, all.size())
		if what == "module" or crews[who].all(func(c): return c.kind != all[at]): break
	one[what] = all[at]
	Sfx.play("snap" if what == "module" else "select", 0.04, -8.0)

func _process(delta: float) -> void:
	super(delta)
	var wide := page_rect(1).end.x
	go.position = Vector2(wide - go.size.x, size.y - 250)
	leave.position = Vector2(page_rect(0).position.x, size.y - 98)
	shuffle.position = Vector2(leave.position.x + 130, leave.position.y)
	hot = -1
	for i in spots.size():
		if spots[i][0].has_point(get_local_mouse_position()): hot = i
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hot >= 0 and spots[hot][1].is_valid() else CURSOR_ARROW

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for spot in spots:
			if spot[0].has_point(event.position) and spot[1].is_valid():
				spot[1].call()
				return

func page_rect(who: int) -> Rect2:
	var wide := minf(840.0, (size.x - 2 * Ui.EDGE - 40) * 0.5)
	return Rect2(size.x * 0.5 + (who - 1) * (wide + 40) + 20, 160, wide, minf(630.0, size.y - 440))

func _draw() -> void:
	sea()
	var lit: Array = spots[hot] if hot >= 0 and hot < spots.size() else []
	line = lit[2] if not lit.is_empty() else ""
	spots = []
	Ui.text(self, Vector2(page_rect(0).position.x - 4, 118), Words.CREW.title, 96, Ui.PAPER, "title")
	for who in 2: draw_crew(who)
	draw_floors()

## A picture between two arrows. The picture itself goes on to the next one.
func chooser(at: Vector2, r: float, who: int, index: int, what: String, text: String) -> void:
	for way in [-1, 1]:
		var tip := at + Vector2(way * (r + 22.0), 0)
		var rect := Rect2(tip - Vector2.ONE * ARROW * 0.5, Vector2.ONE * ARROW)
		var on := rect.has_point(get_local_mouse_position())
		Ui.head(self, tip, 18.0, Vector2(way * 0.4, 0), 0.0 if way > 0 else PI, Ui.GOLD if on else Ui.PAPER, 1.0)
		spots.append([rect, turn.bind(who, index, what, way), text])
	spots.append([Rect2(at - Vector2.ONE * r * 0.86, Vector2.ONE * r * 1.72), turn.bind(who, index, what, 1), text])

func draw_crew(who: int) -> void:
	var rect := page_rect(who)
	page(rect)
	Ui.text(self, rect.position + Vector2(32, 62), Words.SIDES[who], 50, Ui.SIDES[who], "head")
	var column := (rect.size.x - 40) / 3.0
	for index in 3:
		var one: Dictionary = crews[who][index]
		var x := rect.position.x + 20 + column * (index + 0.5)
		var y := rect.position.y + 178
		specimen(one.kind, Vector2(x, y), 88, who)
		var attack: String = Defs.BORGS[one.kind].attack
		var about := "%s: %s" % [Words.NAMES[one.kind], Words.ATTACKS[attack][1]]
		if Words.TRAITS.has(one.kind): about += " " + Words.TRAITS[one.kind]
		chooser(Vector2(x, y), 88, who, index, "kind", about)
		Ui.text(self, Vector2(x - column * 0.5, y + 132), Words.NAMES[one.kind], 34, Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, column)
		y += 212
		Ui.cell(self, Vector2(x, y), 54, Color("4d6266"), Color(Ui.PAPER, 0.5), 2.5)
		var face := Portraits.of(one.module)
		if face != null: draw_texture_rect(face, Rect2(Vector2(x, y) - Vector2.ONE * 42, Vector2.ONE * 84), false)
		chooser(Vector2(x, y), 54, who, index, "module", "%s: %s" % [Words.NAMES[one.module], Words.MODULES[one.module]])
		Ui.text(self, Vector2(x - column * 0.5, y + 88), Words.SHORT[one.module], 26, Ui.MUTED, "bold", HORIZONTAL_ALIGNMENT_CENTER, column)
	# One place for explanations, on the page they belong to.
	var here := line != "" and rect.has_point(get_local_mouse_position())
	Ui.rule(self, Vector2(rect.position.x + 32, rect.end.y - 104), rect.size.x - 64)
	Ui.block(self, Vector2(rect.position.x + 32, rect.end.y - 62), line if here else Words.CREW.hint, rect.size.x - 64, 25, Ui.PAPER if here else Ui.QUIET)

func draw_floors() -> void:
	var from := page_rect(0).position.x
	var room := page_rect(1).end.x - go.size.x - 40 - from
	var wide := (room - 48) / 4.0
	for i in 4:
		var kind: String = Defs.BIOMES.keys()[i]
		var rect := Rect2(from + i * (wide + 16), size.y - 250, wide, 110)
		var on := kind == biome
		var over := rect.has_point(get_local_mouse_position())
		Ui.plate(self, rect, Color("2b3d43") if on or over else Color("121c20"), Ui.GOLD if on else Color(Ui.PAPER, 0.28), 14)
		var face := Portraits.of(kind)
		if face != null: draw_texture_rect(face, Rect2(rect.position + Vector2(10, 9), Vector2(92, 92)), false)
		var label: String = Words.BIOMES[kind][0]
		Ui.text(self, rect.position + Vector2(112, 67), label, Chip.fit(label, 34, wide - 124, "head"), Ui.GOLD if on else Ui.PAPER, "head")
		spots.append([rect, func(): biome = kind; Sfx.play("select", 0.0, -8.0), Words.BIOMES[kind][1]])
	Ui.text(self, Vector2(from + 330, size.y - 57), Words.BIOMES[biome][1], 26, Ui.MUTED)
