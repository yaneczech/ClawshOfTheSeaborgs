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
var giant_allowed := false
var scampi_allowed := false
var benched := {}              # the slot temporarily given to the giant
var fixed := false                 # introductory matches have a fixed crew and floor
var player_step := -1
var handed := -9999                # when the page went to the next player
var inputs := {}
var input_chip := Chip.new("", Vector2.ZERO, Vector2(440, 64), "dial")
var by_hand := {}                 # who chose their controls with the arrows; nothing changes those by itself
var passed := {}                  # controllers that go round the table
var moved := false                # the crews take other places than those drawn last; until then nothing on them can be pressed

func humans() -> Array: return range(crews.size()).filter(func(who): return drivers[who] == -1)
func local_steps() -> bool: return owners.is_empty() and humans().size() > 1

## At one computer the players and the floor come first, then every human has a step of their own.
func step_of(who: int) -> int: return humans().find(who) + (1 if fixed else 2)
func steps() -> int: return humans().size() + (0 if fixed else 1)

## Another arrangement or another player: what was drawn is not true any more. The frame stays where it was, see Pad.follow().
func rearranged() -> void:
	moved = true
	hot = -1
	spots = []
	pair = []
	traded = []

func ready_for_match() -> void:
	if not local_steps(): fight.emit(); return
	var people := humans()
	if player_step < 0: player_step = people[0]
	else:
		var next := people.find(player_step) + 1
		if next >= people.size(): fight.emit(); return
		player_step = people[next]
	handed = Time.get_ticks_msec()
	rearranged()
	if is_instance_valid(Pad.active): Pad.active.change_hands()

func back_step() -> void:
	if player_step < 0: back.emit(); return
	var people := humans()
	var before := people.find(player_step) - 1
	if before >= 0: player_step = people[before]
	elif fixed: back.emit()
	else: player_step = -1
	rearranged()
	if is_instance_valid(Pad.active): Pad.active.change_hands()

## Whether whoever is choosing now may use this. Pressing something on a controller chooses it, so that it is clear which one is which.
func takes(source: String, claim := false) -> bool:
	if source in ["", Pad.KEYBOARD]: return not Pad.reserved(inputs, player_step, source)
	var other = inputs.find_key(source)
	if other != null and other != player_step:
		if by_hand.has(other) or Pad.controllers().size() >= humans().size(): return not Pad.reserved(inputs, player_step, source)
		# Fewer controllers than people: nobody keeps this one for themselves.
		if claim:
			inputs.erase(other)
			passed[source] = true
	elif claim and not by_hand.has(player_step) and not passed.has(source): inputs[player_step] = source
	return true

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	main = go
	out = leave
	# The same button confirms for everybody: a double click must not skip the next player.
	go.pressed.connect(func(): if Time.get_ticks_msec() - handed > 700: ready_for_match())
	shuffle.pressed.connect(mix)
	leave.pressed.connect(back_step)
	for chip in [go, shuffle, leave, input_chip]: add_child(chip)
	input_chip.font_size = 27
	input_chip.stepped.connect(func(way):
		if player_step < 0: return
		inputs[player_step] = Pad.next_source(inputs, player_step, way)
		by_hand[player_step] = true)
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
			if not may(who) or not vacant(tones, tone, who, me): return
			give(tones, who, tone)
			changed.emit())
		add_child(row)
		dyes.append(row)
	if crews.size() != Defs.MODES[mode].most: mix()
	if fixed and local_steps(): player_step = humans()[0]
	if me > 0:
		go.disabled = true
		go.font_size = 36
		go.caption = Words.NET.wait

## Over the network everybody dresses only their own; the host also those nobody else holds.
func may(who: int) -> bool:
	if not owners.is_empty(): return owners[who] == me
	if local_steps(): return who == player_step if player_step >= 0 else drivers[who] >= 0
	return true

func mix() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var plan: Dictionary = Defs.MODES[mode]
	var old := crews if crews.size() == plan.most else []
	crews = []
	for who in plan.most: crews.append(old[who] if not old.is_empty() and not may(who) and not (owners.is_empty() and player_step < 0) else LevelGen.random_crew(rng, plan.crew, plan.get("spares", 0)))
	if me == 0: biome = Defs.BIOMES.keys()[rng.randi() % Defs.BIOMES.size()]
	changed.emit()

## The next one who could sit there; the third and the fourth seat may stay empty.
func seat(who: int, way := 1) -> void:
	if me > 0 or player_step >= 0 or fixed or (not owners.is_empty() and not may(who)): return
	var lowest := -1 if who < 2 else -2
	drivers[who] = posmod(drivers[who] - lowest + way, 3 - lowest) + lowest
	if drivers[who] != -1:
		inputs.erase(who)
		by_hand.erase(who)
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

## A full crew without those that have not been earned here.
static func plain(crew: Array, giant := false, scampi := false) -> Array:
	var free := func(taken: Array) -> String: return Defs.BORGS.keys().filter(func(k): return taken.all(func(one): return one.kind != k))[0]
	if not scampi and crew.any(func(one): return one.kind == "scampi"):
		crew = crew.duplicate(true)
		for one in crew: if one.kind == "scampi":
			one.kind = free.call(crew)
			one.erase("skin")
	if giant: return crew
	var result := crew.filter(func(one): return one.kind != "giant")
	if result.size() == crew.size(): return crew
	while result.size() < Defs.crew_cost(crew):
		var kind: String = free.call(result)
		result.append({"kind": kind, "module": Defs.BORGS[kind].module})
	return result

## The next animal nobody else in the crew is; the next module of the appropriate slot.
func turn(who: int, index: int, what: String, way: int) -> void:
	if fixed or not may(who) or index >= crews[who].size():
		Sfx.play("deny", 0.0, -10.0)
		return
	var crew: Array = crews[who]
	var one: Dictionary = crew[index]
	var all: Array = Defs.BORGS.keys() if what == "kind" else Defs.MODULES.keys()
	var spare := int(what) if what.is_valid_int() else -1
	if what == "kind" and scampi_allowed: all.append("scampi")
	if what == "kind" and giant_allowed and Defs.MODES[mode].crew >= 2: all.append("giant")
	if one.kind == "giant" and what != "kind":
		all = all.filter(func(k): return Defs.slot(k) == ("claw" if what == "module" else "back"))
	var before: String = one[what] if spare < 0 else one.spares[spare]
	var at := all.find(before)
	while true:
		at = posmod(at + way, all.size())
		if what != "kind" or crew.all(func(c): return c.kind != all[at]): break
	var selected: String = all[at]
	var shape_changed := what == "kind" and (before == "giant" or selected == "giant")
	if shape_changed:
		if selected == "giant":
			var spare_index := index + 1 if index + 1 < crew.size() else index - 1
			var other: Dictionary = crew[spare_index]
			benched[who] = other.duplicate(true)
			benched[who].first = spare_index < index      # so that it comes back to its own side
			var claw: String = one.module if Defs.slot(one.module) == "claw" else (other.module if Defs.slot(other.module) == "claw" else "saw")
			var back: String = one.module if Defs.slot(one.module) == "back" else (other.module if Defs.slot(other.module) == "back" else "armor")
			crew[index] = {"kind": "giant", "module": claw, "spares": [back]}
			crew.remove_at(spare_index)
			if spare_index < index: index -= 1
		else:
			crew[index] = {"kind": selected, "module": one.module}
			var returned: Dictionary = benched.get(who, {})
			var ahead: bool = returned.get("first", false)
			returned.erase("first")
			if returned.is_empty() or crew.any(func(c): return c.kind == returned.kind):
				var free: String = Defs.BORGS.keys().filter(func(k): return crew.all(func(c): return c.kind != k))[0]
				returned = {"kind": free, "module": one.spares[0]}
			crew.insert(index if ahead else index + 1, returned)
			if ahead: index += 1
			benched.erase(who)
		# Old hit rectangles belong to a different arrangement; whoever leads the frame stays on the same animal.
		rearranged()
		if is_instance_valid(Pad.active) and Pad.active.focus.has("place"): Pad.active.focus.place = [who, index, "kind"]
	else:
		traded = [who, index, what, before]
		if what == "kind": one.erase("skin")      # it was made for somebody else
		if spare < 0: one[what] = selected
		else: one.spares[spare] = selected
	Sfx.play("select" if what == "kind" else "equip", 0.04, -8.0)
	changed.emit()

func _process(delta: float) -> void:
	super(delta)
	shuffle.visible = player_step < 0 and not fixed
	input_chip.visible = player_step >= 0
	if player_step >= 0:
		input_chip.caption = Pad.source_name(inputs.get(player_step, ""))
		go.caption = Words.CREW.fight if player_step == humans().back() else next_up(humans()[humans().find(player_step) + 1])
	elif local_steps(): go.caption = next_up(humans()[0])
	elif me == 0: go.caption = Words.CREW.fight
	foot([leave, shuffle, input_chip])
	if Ui.flags != flags or Ui.tones != tones: Ui.wear(flags, tones)
	for who in seats.size():
		seats[who].tint = Ui.SIDES[who]
		seats[who].caption = Words.DRIVERS[drivers[who] + 2]
		if owners.is_empty():
			seats[who].disabled = fixed or player_step >= 0
			seats[who].look = "quiet" if seats[who].disabled else "dial"
			dyes[who].visible = may(who)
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

func next_up(who: int) -> String: return Words.PAUSE.input_next % (who + 1)

## The arrows are left out: beside a picture the bumpers do the same.
func targets() -> Array:
	var list := []
	for spot in spots:
		if spot.size() > 3 and spot[3] is bool: continue
		if not spot[1].is_valid(): continue
		# The press that handed the page over must not change anything on it.
		var one := {"rect": spot[0], "act": func(): if spot[1].is_valid() and not moved and Time.get_ticks_msec() - handed > 700: spot[1].call()}
		if spot.size() > 3: one.turn = func(way: int): if not moved: spot[3].call(way)
		if spot.size() > 4:
			one.place = spot[4]
			one.best = spot[4] == [player_step, 0, "kind"]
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
	var lobby := local_steps() and player_step < 0
	heading(Words.PAUSE.input_ready if fixed else (Words.CREW.lobby if lobby else title), "" if local_steps() else Words.GAMES[Defs.CARDS.rfind(mode)][0])
	if local_steps():
		var now: String = Words.PAUSE.input_step % ([1, steps()] if lobby else [step_of(player_step), steps()])
		if not lobby: now = Words.PAUSE.input_player % (player_step + 1) + " · " + now
		Ui.text(self, Vector2(frame().position.x, 132), now, 44, Ui.GOLD if lobby else Ui.SIDES[player_step], "head", HORIZONTAL_ALIGNMENT_RIGHT, frame().size.x)
	for who in crews.size():
		if Defs.MODES[mode].crew > 1: draw_crew(who)
		else: draw_loner(who)
		if local_steps() and not may(who) and drivers[who] > -2: put_off(who)
	if not fixed:
		if player_step < 0 and me == 0: draw_floors()
		else: draw_floor()
	moved = false
	if player_step >= 0:
		Ui.text(self, input_chip.position + Vector2(0, -10), Words.PAUSE.input_device, 25, Ui.MUTED, "head")
	# Two lines explain whatever the mouse is on: the animal and its module together, or what has just been given away.
	var about := [line if line != "" else ((Words.PAUSE.input_fixed if fixed else Words.PAUSE.input_confirm) if player_step >= 0 else (Words.PAUSE.input_lobby if local_steps() else Words.by(Words.CREW.hint if owners.is_empty() else Words.NET.hint))), ""]
	if not pair.is_empty() and pair[0] < crews.size() and pair[1] < crews[pair[0]].size():
		var one: Dictionary = crews[pair[0]][pair[1]]
		if place[2] == "kind" and one.kind == "giant": about = [Words.ATTACKS[Defs.GIANT.attack][1], Words.TRAITS.giant]
		elif place[2] in ["kind", "module"]: about = [about_of("kind", one.kind), about_of("module", one.module)]
		elif place[2].is_valid_int() and one.has("spares") and int(place[2]) < one.spares.size(): about = [about_of("kind", one.kind), about_of("module", one.spares[int(place[2])])]
		if not traded.is_empty():
			about = [about_of(place[2], one.kind if place[2] == "kind" else (one.module if place[2] == "module" else one.spares[int(place[2])])), Words.CREW.before % about_of(place[2], traded[3])]
	if pair.is_empty() and line == "" and not lobby and giant_allowed and Defs.MODES[mode].crew >= 2: about[1] = Words.CREW.giant_hint
	for i in 2:
		if about[i] == "": continue
		Ui.text(self, Vector2(page_rect(0).position.x, row() - 52 + i * 34), about[i], Chip.fit(about[i], 26, page_rect(crews.size() - 1).end.x - page_rect(0).position.x, "body"), Ui.MUTED if line == "" or (i == 1 and not traded.is_empty()) else Ui.PAPER)

static func about_of(what: String, kind: String) -> String: return about(kind) if what == "kind" else "%s: %s" % [Words.NAMES[kind], Words.MODULES[kind]]

## A picture between two arrows. The picture itself goes on to the next one.
func chooser(at: Vector2, r: float, who: int, index: int, what: String, text: String) -> void:
	if fixed or not may(who): return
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

## Whose crew is at this place of the page, -1 for the sea floors and the buttons.
func whose(at: Vector2) -> int:
	for who in crews.size():
		if page_rect(who).has_point(at): return who
	return -1

func panel(who: int) -> Rect2:
	var rect := page_rect(who)
	# The crew one is working on is lighter and has a thicker head.
	var busy := (rect.has_point(Ui.mouse(self)) and may(who)) or who == player_step
	page(rect, false)
	if busy: draw_rect(rect, Color(Ui.SIDES[who], 0.07))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 12 if busy else 6)), Ui.SIDES[who])
	var label: String = Words.SIDES[Ui.flags[who]]
	Ui.icon(self, Ui.MARKS[who], rect.position + Vector2(76, 48), 18, Ui.SIDES[who])
	Ui.text(self, rect.position + Vector2(104, 61), label, 38, Ui.SIDES[who], "head")
	# The arrows stay where they are however long the name is.
	var room := 0.0
	for one in Words.SIDES: room = maxf(room, Ui.wide(one, 38, "head"))
	if not may(who): return rect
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
	var text := "%s: %s" % [Words.NAMES[kind], Words.ATTACKS[Defs.borg(kind).attack][1]]
	return text + " " + Words.TRAITS[kind] if Words.TRAITS.has(kind) else text

func draw_crew(who: int) -> void:
	var rect := panel(who)
	var column := (rect.size.x - 32) / 3.0
	var used := 0
	for index in crews[who].size():
		var one: Dictionary = crews[who][index]
		var giant: bool = one.kind == "giant"
		var cost := Defs.crew_slots(one.kind)
		var width := column * cost
		var x := roundf(rect.position.x + 16 + column * used + width * 0.5)
		used += cost
		var y := rect.position.y + 112 + FACE * 0.5
		# Who and with what is one choice, so both light up together.
		if pair == [who, index]:
			var whole := Rect2(x - width * 0.5 + 4, rect.position.y + 96, width - 8, 412)
			draw_rect(whole, Color(Ui.RAISED, 0.8))
			draw_rect(whole, Ui.SIDES[who], false, 3.0)
		var face_size := FACE * 1.18 if giant else FACE
		specimen(one.kind, Vector2(x, y), face_size, who)
		chooser(Vector2(x, y), face_size * 0.5, who, index, "kind", about(one.kind))
		var label: String = Words.NAMES[one.kind] + (" · " + Words.CREW.giant_cost if giant else "")
		Ui.text(self, Vector2(x - width * 0.5, y + FACE * 0.5 + 40), label, Chip.fit(label, 32, width - 12, "head"), Ui.GOLD if giant else Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, width)
		y += FACE * 0.5 + 80 + PART * 0.5
		var equipment: Array = [one.module] + (one.spares if giant else [])
		for part in equipment.size():
			var kind: String = equipment[part]
			var center: float = x + (part - (equipment.size() - 1) * 0.5) * column
			Ui.slot(self, kind, Rect2(Vector2(center, y) - Vector2.ONE * PART * 0.5, Vector2.ONE * PART))
			chooser(Vector2(center, y), PART * 0.5, who, index, "module" if part == 0 else "0", "%s: %s" % [Words.NAMES[kind], Words.MODULES[kind]])
			Ui.text(self, Vector2(center - column * 0.5, y + PART * 0.5 + 38), Words.SHORT[kind], 28, Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, column)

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

## A crew that is not chosen now: seen, but out of the way. Whoever is still to come reads when.
func put_off(who: int) -> void:
	var rect := page_rect(who)
	var from := 146.0 if crews.size() > 2 else 84.0
	draw_rect(Rect2(rect.position + Vector2(3, from), rect.size - Vector2(6, from + 24)), Color(Ui.PANEL, 0.62))
	if drivers[who] != -1 or (player_step >= 0 and step_of(who) < step_of(player_step)): return
	# A strip in the place of the names, so that no picture is cut.
	var narrow := crews.size() > 2
	var strip := Rect2(rect.position + Vector2(3, 254 if narrow else 278), Vector2(rect.size.x - 6, 104 if narrow else 66))
	draw_rect(strip, Ui.RAISED)
	var words: Array = [Words.CREW.later % (who + 1), Words.PAUSE.input_step % [step_of(who), steps()]]
	if not narrow: words = [" · ".join(words)]
	for i in words.size(): Ui.text(self, strip.position + Vector2(16, 44 + i * 38), words[i], Chip.fit(words[i], 30, strip.size.x - 32, "head"), Ui.PAPER if i == 0 else Ui.SIDES[who], "head", HORIZONTAL_ALIGNMENT_CENTER, strip.size.x - 32)

func pick_floor(kind: String) -> void:
	if me > 0 or player_step >= 0 or fixed: return
	biome = kind
	Sfx.play("select", 0.0, -8.0)
	changed.emit()

## Only told, not offered: it has been picked in the first step, or the host picks it.
func draw_floor() -> void:
	var at := Vector2(page_rect(0).position.x, row())
	var face := Portraits.of(biome)
	if face != null: draw_texture_rect(face, Rect2(at + Vector2(0, 8), Vector2(88, 88)), false)
	Ui.text(self, at + Vector2(108, 48), Words.CREW.floor % Words.BIOMES[biome][0], 34, Ui.PAPER, "head")
	var why: String = Words.NET.floor if me > 0 else Words.CREW.floor_step
	Ui.text(self, at + Vector2(108, 82), why, Chip.fit(why, 26, page_rect(crews.size() - 1).end.x - at.x - 108, "body"), Ui.MUTED)

func draw_floors() -> void:
	var from := page_rect(0).position.x
	var room := page_rect(crews.size() - 1).end.x - from
	var many := Defs.BIOMES.size()
	var wide := floorf((room - 16 * (many - 1)) / many)
	var letters: int = Words.BIOMES.values().map(func(f): return Chip.fit(f[0], 34, wide - 132, "head")).min()      # all the same, by the longest
	for i in many:
		var kind: String = Defs.BIOMES.keys()[i]
		var rect := Rect2(from + i * (wide + 16), row(), wide, ROW)
		var on := kind == biome
		var over := rect.has_point(Ui.mouse(self))
		Ui.plate(self, rect, Ui.RAISED if on or over else Color(Ui.RAISED, 0.45), Color(0, 0, 0, 0), false)
		var face := Portraits.of(kind)
		if face != null: draw_texture_rect(face, Rect2(rect.position + Vector2(12, 8), Vector2(88, 88)), false)
		var label: String = Words.BIOMES[kind][0]
		Ui.text(self, rect.position + Vector2(120, 64), label, letters, Ui.PAPER if on or over else Ui.QUIET, "head")
		if on: draw_rect(Rect2(rect.position, Vector2(wide, 6)), Ui.GOLD)
		spots.append([rect, pick_floor.bind(kind), "%s: %s" % Words.BIOMES[kind]])
