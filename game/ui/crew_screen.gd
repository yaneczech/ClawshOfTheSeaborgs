class_name CrewScreen
extends SeaPage
## Everything a match needs: who plays, with whom, with what and where. Whatever is there can be played at once.

signal fight
signal back
signal changed              # something was turned over; friends have to see it
const ARROW := 48.0
const FACE := 160.0
const PART := 96.0
const ROW := 104.0            # floors
var mode := "match"
var crews := []
var drivers := [-1, -1]      # for each seat -2 nobody, -1 a person, 0 to 2 the computer
var biome := "reef"
var flags := [0, 1, 2, 3]    # the faction of each seat
var tones := [0, 1, 2, 3]    # and its colour
var owners := []             # over the network: whose computer each seat belongs to, 0 is the host
var me := 0
var spots := []              # [Rect2, Callable, text] of everything that can be clicked, and how it turns; false for an arrow
var hot := -1
var line := ""
var pair := []               # the animal and the module under the mouse: who and which
var traded := []             # what has just been changed: [who, index, what, what it was]
var seats: Array[Chip] = []
var dyes: Array[Dyes] = []
var go := SeaPage.main_chip(Words.CREW.fight)
var shuffle := Chip.new(Words.CREW.shuffle, Vector2.ZERO, Vector2(120, 64), "link")
var leave := Chip.new(Words.CREW.back, Vector2.ZERO, Vector2(120, 64), "link")

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	main = go
	out = leave
	go.pressed.connect(func(): fight.emit())
	shuffle.pressed.connect(mix)
	leave.pressed.connect(func(): back.emit())
	for chip in [go, shuffle, leave]: add_child(chip)
	for who in Defs.MODES[mode].most:
		if who >= drivers.size(): drivers.append(-1 if who < 2 else -2)
		var chip := Chip.new("", Vector2.ZERO, Vector2(312, 52), "dial")
		chip.font_size = 26
		chip.tint = Ui.SIDES[who]
		chip.stepped.connect(func(way: int): seat(who, way))
		add_child(chip)
		seats.append(chip)
		var row := Dyes.new(4 if Defs.MODES[mode].most == 2 else 2)
		row.may = func(tone): return may(who) and vacant(tones, tone, who, me)
		row.chosen.connect(func(tone: int):
			give(tones, who, tone)
			changed.emit())
		add_child(row)
		dyes.append(row)
	if crews.size() != Defs.MODES[mode].most: mix()
	if me > 0:
		go.disabled = true
		go.font_size = 36
		go.caption = Words.NET.wait

## Over the network everybody dresses only their own; the host also those nobody else holds.
func may(who: int) -> bool: return owners.is_empty() or owners[who] == me

func mix() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var plan: Dictionary = Defs.MODES[mode]
	var old := crews if crews.size() == plan.most else []
	crews = []
	for who in plan.most: crews.append(old[who] if not old.is_empty() and not may(who) else LevelGen.random_crew(rng, plan.crew, plan.get("spares", 0)))
	if me == 0: biome = Defs.BIOMES.keys()[rng.randi() % Defs.BIOMES.size()]
	changed.emit()

## The next one who could sit there; the third and the fourth seat may stay empty.
func seat(who: int, way := 1) -> void:
	if me > 0 or not may(who): return
	var lowest := -1 if who < 2 else -2
	drivers[who] = posmod(drivers[who] - lowest + way, 3 - lowest) + lowest
	changed.emit()

## Only the seats somebody sits on: [crews, drivers].
func table() -> Array:
	var taken := range(crews.size()).filter(func(who): return drivers[who] > -2)
	return [taken.map(func(who): return crews[who]), taken.map(func(who): return drivers[who])]

## Whether a faction or a colour is free for this seat. Nobody loses what they wear because somebody else wants it;
## only at a full table a computer steps aside, or there would be nothing to choose from. `by` is the network guest who asks.
func vacant(what: Array, one: int, seat_no: int, by: int) -> bool:
	var who := what.find(one)
	if who == seat_no: return false
	if who >= crews.size() or drivers[who] == -2: return true
	var full := crews.size() == 4 and not -2 in drivers.slice(0, 4)
	return full and drivers[who] >= 0 and (owners.is_empty() or owners[who] == by)

## The next free faction.
func dye(who: int, way := 1) -> void:
	if not may(who): return
	var next: int = flags[who]
	for i in 4:
		next = posmod(next + way, 4)
		if vacant(flags, next, who, me): break
	if next == flags[who]:
		Sfx.play("deny", 0.0, -10.0)
		return
	give(flags, who, next)
	Sfx.play("select", 0.04, -8.0)
	changed.emit()

func give(what: Array, who: int, one: int) -> void:
	what[what.find(one)] = what[who]
	what[who] = one

## The next animal nobody else in the crew is; the next module of all.
func turn(who: int, index: int, what: String, way: int) -> void:
	if not may(who):
		Sfx.play("deny", 0.0, -10.0)
		return
	var one: Dictionary = crews[who][index]
	var all: Array = Defs.BORGS.keys() if what == "kind" else Defs.MODULES.keys()
	var spare := int(what) if what.is_valid_int() else -1
	var at := all.find(one[what] if spare < 0 else one.spares[spare])
	while true:
		at = posmod(at + way, all.size())
		if what == "module" or (what == "kind" and crews[who].all(func(c): return c.kind != all[at])): break
		if spare >= 0: break
	traded = [who, index, what, one[what] if spare < 0 else one.spares[spare]]
	if spare < 0: one[what] = all[at]
	else: one.spares[spare] = all[at]
	Sfx.play("select" if what == "kind" else "equip", 0.04, -8.0)
	changed.emit()

func _process(delta: float) -> void:
	super(delta)
	foot([leave, shuffle])
	if Ui.flags != flags or Ui.tones != tones: Ui.wear(flags, tones)
	for who in seats.size():
		seats[who].tint = Ui.SIDES[who]
		seats[who].caption = Words.DRIVERS[drivers[who] + 2]
		if not owners.is_empty():
			if drivers[who] == -1 and owners[who] == me: seats[who].caption = Words.NET.you
			elif drivers[who] == -1: seats[who].caption = Words.NET.boss if owners[who] == 0 else Words.NET.friend % owners[who]
			# Friends keep their seats; only the host may put somebody on the others.
			seats[who].look = "dial" if me == 0 and owners[who] == 0 and who > 0 else "quiet"
			seats[who].disabled = seats[who].look == "quiet"
		var narrow := crews.size() > 2
		seats[who].position = page_rect(who).position + (Vector2(page_rect(who).size.x - seats[who].size.x - 20, 22) if not narrow else Vector2(24, 80))
		if narrow: seats[who].size.x = page_rect(who).size.x - 48
		dyes[who].mine = tones[who]
		dyes[who].position = Vector2(page_rect(who).end.x - 24 - dyes[who].size.x, page_rect(who).position.y + 14) if narrow else Vector2(seats[who].position.x - 24 - dyes[who].size.x, page_rect(who).position.y + 32)
	hot = -1
	for i in spots.size():
		if spots[i][0].has_point(Ui.mouse(self)): hot = i
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hot >= 0 and spots[hot][1].is_valid() else CURSOR_ARROW

## The arrows are left out: beside a picture the bumpers do the same.
func targets() -> Array:
	var list := []
	for spot in spots:
		if spot.size() > 3 and spot[3] is bool: continue
		var one := {"rect": spot[0], "act": func(): if spot[1].is_valid(): spot[1].call()}
		if spot.size() > 3: one.turn = spot[3]
		list.append(one)
	return list

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for spot in spots:
			if spot[0].has_point(event.position) and spot[1].is_valid():
				spot[1].call()
				return

func row() -> float: return size.y - Ui.FOOT - 40 - ROW

func page_rect(who: int) -> Rect2:
	var many := maxi(2, crews.size())
	var gap := 32.0 if many == 2 else 20.0
	var area := frame()
	var wide := floorf((area.size.x - (many - 1) * gap) / many)
	return Rect2(area.position.x + who * (wide + gap), area.position.y - 8, wide, 520)

func _draw() -> void:
	sea()
	var lit: Array = spots[hot] if hot >= 0 and hot < spots.size() else []
	line = lit[2] if not lit.is_empty() else ""
	var place: Array = lit[4] if lit.size() > 4 else []
	pair = place.slice(0, 2)
	if traded.slice(0, 3) != place: traded = []
	spots = []
	var title: String = Words.CREW.title if Defs.MODES[mode].crew > 1 else Words.CREW.solo
	heading(title, Words.GAMES[Defs.CARDS.rfind(mode)][0])
	for who in crews.size():
		if Defs.MODES[mode].crew > 1: draw_crew(who)
		else: draw_loner(who)
	draw_floors()
	# Two lines explain whatever the mouse is on: the animal and its module together, or what has just been given away.
	var about := [line if line != "" else Words.by(Words.CREW.hint if owners.is_empty() else Words.NET.hint), ""]
	if not pair.is_empty():
		var one: Dictionary = crews[pair[0]][pair[1]]
		if place[2] in ["kind", "module"]: about = [about_of("kind", one.kind), about_of("module", one.module)]
		if not traded.is_empty():
			about = [about_of(place[2], one.kind if place[2] == "kind" else (one.module if place[2] == "module" else one.spares[int(place[2])])), Words.CREW.before % about_of(place[2], traded[3])]
	for i in 2:
		if about[i] == "": continue
		Ui.text(self, Vector2(page_rect(0).position.x, row() - 52 + i * 34), about[i], Chip.fit(about[i], 26, page_rect(crews.size() - 1).end.x - page_rect(0).position.x, "body"), Ui.MUTED if line == "" or (i == 1 and not traded.is_empty()) else Ui.PAPER)

static func about_of(what: String, kind: String) -> String: return about(kind) if what == "kind" else "%s: %s" % [Words.NAMES[kind], Words.MODULES[kind]]

## A picture between two arrows. The picture itself goes on to the next one.
func chooser(at: Vector2, r: float, who: int, index: int, what: String, text: String) -> void:
	var whole := Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2.0)
	var lit := whole.has_point(Ui.mouse(self))
	for way in [-1, 1]:
		var tip := at + Vector2(way * (r + 28.0), 0)
		var rect := Rect2(tip - Vector2.ONE * ARROW * 0.5, Vector2.ONE * ARROW)
		var on := rect.has_point(Ui.mouse(self))
		if may(who): knob(tip, way, on, lit)
		spots.append([rect, turn.bind(who, index, what, way), text, false, [who, index, what]])
	spots.append([whole, turn.bind(who, index, what, 1), text, func(way: int): turn(who, index, what, way), [who, index, what]])

## One arrow, or the bumper that does the same for what the gamepad has chosen.
func knob(at: Vector2, way: int, on: bool, lit: bool) -> void:
	if not (lit and Pad.knob(self, at, way)): Ui.arrow(self, at, 12.0, way, Ui.GOLD if on else Ui.QUIET)

func panel(who: int) -> Rect2:
	var rect := page_rect(who)
	# The crew one is working on is lighter and has a thicker head.
	var busy := rect.has_point(Ui.mouse(self)) and may(who)
	page(rect, false)
	if busy: draw_rect(rect, Color(Ui.SIDES[who], 0.07))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 12 if busy else 6)), Ui.SIDES[who])
	var label: String = Words.SIDES[Ui.flags[who]]
	Ui.icon(self, Ui.MARKS[who], rect.position + Vector2(76, 48), 18, Ui.SIDES[who])
	Ui.text(self, rect.position + Vector2(104, 61), label, 38, Ui.SIDES[who], "head")
	# The arrows stay where they are however long the name is.
	var room := 0.0
	for one in Words.SIDES: room = maxf(room, Ui.wide(one, 38, "head"))
	var whole := Rect2(rect.position + Vector2(56, 24), Vector2(room + 48, ARROW))
	var lit := whole.has_point(Ui.mouse(self))
	for way in [-1, 1]:
		var tip := rect.position + Vector2(36.0 if way < 0 else 124.0 + room, 48)
		var spot := Rect2(tip - Vector2.ONE * ARROW * 0.5, Vector2.ONE * ARROW)
		if may(who): knob(tip, way, spot.has_point(Ui.mouse(self)), lit)
		spots.append([spot, dye.bind(who, way), Words.CREW.side, false])
	spots.append([whole, dye.bind(who, 1), Words.CREW.side, func(way: int): dye(who, way)])
	return rect

static func about(kind: String) -> String:
	var text := "%s: %s" % [Words.NAMES[kind], Words.ATTACKS[Defs.BORGS[kind].attack][1]]
	return text + " " + Words.TRAITS[kind] if Words.TRAITS.has(kind) else text

func draw_crew(who: int) -> void:
	var rect := panel(who)
	var column := (rect.size.x - 32) / 3.0
	for index in 3:
		var one: Dictionary = crews[who][index]
		var x := roundf(rect.position.x + 16 + column * (index + 0.5))
		var y := rect.position.y + 112 + FACE * 0.5
		# Who and with what is one choice, so both light up together.
		if pair == [who, index]:
			var whole := Rect2(x - column * 0.5 + 4, rect.position.y + 96, column - 8, 412)
			draw_rect(whole, Color(Ui.RAISED, 0.8))
			draw_rect(whole, Ui.SIDES[who], false, 3.0)
		specimen(one.kind, Vector2(x, y), FACE, who)
		chooser(Vector2(x, y), FACE * 0.5, who, index, "kind", about(one.kind))
		Ui.text(self, Vector2(x - column * 0.5, y + FACE * 0.5 + 40), Words.NAMES[one.kind], 32, Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, column)
		y += FACE * 0.5 + 80 + PART * 0.5
		Ui.slot(self, one.module, Rect2(Vector2(x, y) - Vector2.ONE * PART * 0.5, Vector2.ONE * PART))
		chooser(Vector2(x, y), PART * 0.5, who, index, "module", "%s: %s" % [Words.NAMES[one.module], Words.MODULES[one.module]])
		Ui.text(self, Vector2(x - column * 0.5, y + PART * 0.5 + 38), Words.SHORT[one.module], 28, Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, column)

## One animal with all it can carry: what fits goes on, the rest waits in the pocket.
func draw_loner(who: int) -> void:
	var rect := panel(who)
	var narrow := crews.size() > 2
	if drivers[who] < -1:
		Ui.block(self, rect.position + Vector2(32, 184), (Words.CREW.empty if me == 0 else ""), rect.size.x - 64, 26, Ui.QUIET)
		return
	var one: Dictionary = crews[who][0]
	var face := 104.0 if narrow else 280.0
	var at := rect.position + (Vector2(rect.size.x * 0.5, 144 + face * 0.5) if narrow else Vector2(224, 128 + face * 0.5))
	specimen(one.kind, at, face, who)
	chooser(at, face * 0.5, who, 0, "kind", about(one.kind))
	Ui.text(self, at + Vector2(-200, face * 0.5 + (36 if narrow else 56)), Words.NAMES[one.kind], 30 if narrow else 46, Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, 400)
	var full := {}
	var many: int = 1 + one.spares.size()
	var tall := 68.0 if narrow else 100.0
	var from := rect.position + (Vector2(84, 300) if narrow else Vector2(rect.size.x * 0.5 + 72, 120))
	for i in many:
		var kind: String = one.module if i == 0 else one.spares[i - 1]
		var slot: String = Defs.MODULES[kind].slot
		var r := tall * 0.5 - 5.0
		var spot := from + Vector2(r, i * tall + r)
		Ui.slot(self, kind, Rect2(spot - Vector2.ONE * r, Vector2.ONE * r * 2))
		chooser(spot, r, who, 0, "module" if i == 0 else str(i - 1), "%s: %s" % [Words.NAMES[kind], Words.MODULES[kind]])
		var x := spot.x + r + 60
		Ui.text(self, Vector2(x, spot.y), Words.SHORT[kind], 26 if narrow else 30, Ui.PAPER, "head")
		Ui.text(self, Vector2(x, spot.y + 26), Words.CREW.pocket if full.has(slot) else Words.CREW.worn, 24, Ui.QUIET if full.has(slot) else Ui.SIDES[who])
		full[slot] = true

func pick_floor(kind: String) -> void:
	if me > 0: return
	biome = kind
	Sfx.play("select", 0.0, -8.0)
	changed.emit()

func draw_floors() -> void:
	var from := page_rect(0).position.x
	var room := page_rect(crews.size() - 1).end.x - from
	var wide := floorf((room - 48) / 4.0)
	for i in 4:
		var kind: String = Defs.BIOMES.keys()[i]
		var rect := Rect2(from + i * (wide + 16), row(), wide, ROW)
		var on := kind == biome
		var over := rect.has_point(Ui.mouse(self))
		Ui.plate(self, rect, Ui.RAISED if on or over else Color(Ui.RAISED, 0.45), Color(0, 0, 0, 0), false)
		var face := Portraits.of(kind)
		if face != null: draw_texture_rect(face, Rect2(rect.position + Vector2(12, 8), Vector2(88, 88)), false)
		var label: String = Words.BIOMES[kind][0]
		Ui.text(self, rect.position + Vector2(120, 64), label, Chip.fit(label, 34, wide - 132, "head"), Ui.PAPER if on or over else Ui.QUIET, "head")
		if on: draw_rect(Rect2(rect.position, Vector2(wide, 6)), Ui.GOLD)
		spots.append([rect, pick_floor.bind(kind), "%s: %s" % Words.BIOMES[kind]])
