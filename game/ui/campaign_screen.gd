class_name CampaignScreen
extends SeaPage
## The way down on the left, the next office and the crew for it on the right.

signal go(id: String)
signal back
signal again
signal resume
const MAP := 552.0
const SHAFT := 72.0          # the lift
const STOREY := 80.0
const FACE := 104.0
const MOOD := {"reef": Color("4a6cff"), "vents": Color("ff6a2a"), "garden": Color("ff4fa8"), "wreck": Color("2fc8b0"), "mud": Color("e0a050")}      # the light of each floor
const PART := 80.0
var campaign: Campaign
var running := ""            # the mission that waits half done
var here := ""               # the mission on the right
var spots := []              # [Rect2, Callable, text], and how it turns
var hot := -1
var line := ""
var sure := false
var touched := []            # whom of the crew the mouse is on: [index, "kind" or a slot]
var taking := ""             # the module a click would take from the shelf
var lift := -1.0             # on which floor it is just now
var start := SeaPage.main_chip(Story.UI.go)
var leave := Chip.new(Story.UI.back, Vector2.ZERO, Vector2(120, 64), "link")
var anew := Chip.new(Story.UI.again, Vector2.ZERO, Vector2(200, 64), "link")
var afresh := Chip.new(Story.UI.afresh, Vector2.ZERO, Vector2(200, 64), "link")
var foe := Chip.new("", Vector2.ZERO, Vector2(400, 64), "dial")

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	main = start
	out = leave
	start.pressed.connect(func():
		campaign.save()
		if here == running: resume.emit()
		else: go.emit(here))
	afresh.pressed.connect(func(): campaign.save(); go.emit(here))
	leave.pressed.connect(func(): campaign.save(); back.emit())
	anew.pressed.connect(func():
		if sure: again.emit()
		sure = true
		anew.caption = Story.UI.sure)
	foe.font_size = 28
	foe.stepped.connect(func(way: int): campaign.level = Brain.turn(campaign.level, way); campaign.save())
	for chip in [start, leave, anew, afresh, foe]: add_child(chip)
	var open := campaign.open()
	here = running if running != "" else open[0] if not open.is_empty() else (campaign.done[-1] if not campaign.done.is_empty() else "gate")

func storey() -> float: return Campaign.MISSIONS[here].at.y

func ready_to_go() -> bool: return here in campaign.open()

func side() -> Rect2:
	var area := frame()
	return Rect2(area.position.x + MAP + 40, 64, area.size.x - MAP - 40, size.y - 64 - Ui.FOOT - 24)

func _process(delta: float) -> void:
	super(delta)
	lift = storey() if lift < 0.0 else lerpf(lift, storey(), 1.0 - exp(-delta * 7.0))
	var area := side()
	start.visible = ready_to_go()
	start.caption = Story.UI.on if here == running else Story.UI.go
	afresh.visible = here == running
	foe.caption = "%s: %s" % [Story.UI.level, Story.UI.levels[campaign.level]]
	foe.position = Vector2(area.position.x, size.y - Ui.FOOT + 16)
	anew.visible = not campaign.done.is_empty() or not campaign.fails.is_empty()
	foot([leave, anew])
	afresh.position = Vector2(start.position.x - 20 - afresh.size.x, foe.position.y)
	hot = -1
	for i in spots.size():
		if spots[i][0].has_point(Ui.mouse(self)): hot = i
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hot >= 0 and spots[hot][1].is_valid() else CURSOR_ARROW

func targets() -> Array:
	var list := []
	for spot in spots:
		if spot.size() > 3 and spot[3] is bool: continue
		var one := {"rect": spot[0], "act": func(): if spot[1].is_valid(): spot[1].call()}
		if spot.size() > 3: one.turn = spot[3]
		list.append(one)
	return list

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT): return
	for spot in spots:
		if spot[0].has_point(event.position) and spot[1].is_valid():
			spot[1].call()
			return

func _draw() -> void:
	sea()
	line = spots[hot][2] if hot >= 0 and hot < spots.size() else ""
	touched = spots[hot][4] if hot >= 0 and hot < spots.size() and spots[hot].size() > 4 else []
	spots = []
	Ui.neon(self, Vector2(frame().position.x - 4, 136), Story.UI.title, 96)
	draw_map()
	draw_brief()

# --- the map ------------------------------------------------------------------------------

## The office is cut open: one lift, nine floors, and on two of them a choice of doors.
func top() -> float: return roundf(size.y - Ui.FOOT - 20.0 - STOREY * 9.0)

func place(id: String) -> Rect2:
	var at: Vector2 = Campaign.MISSIONS[id].at
	var room := Rect2(frame().position.x + SHAFT + 8, top() + at.y * STOREY + 4, MAP - SHAFT - 8, STOREY - 8)
	if at.x == 0.5: return room
	room.size.x = (room.size.x - 8) * 0.5
	if at.x > 0.5: room.position.x += room.size.x + 8
	return room

func draw_map() -> void:
	var open := campaign.open()
	var edge := frame().position.x
	draw_rect(Rect2(edge - 8, top() - 4, MAP + 16, STOREY * 9 + 8), Color(Ui.INK, 0.72))
	draw_rect(Rect2(edge - 8, top() - 10, MAP + 16, 6), Ui.LINE)
	# The shaft, the rope and the cabin.
	draw_rect(Rect2(edge, top(), SHAFT, STOREY * 9), Ui.PANEL)
	for x in [10.0, SHAFT - 12.0]: draw_rect(Rect2(edge + x, top(), 2, STOREY * 9), Ui.RAISED)
	var cabin := Rect2(edge + 6, top() + lift * STOREY + 8, SHAFT - 12, STOREY - 16)
	draw_rect(Rect2(edge + 10, top(), 2, cabin.position.y - top()), Ui.GOLD)
	Ui.shine(self, cabin, Ui.GOLD, 0.45, 18)
	draw_rect(cabin, Ui.GOLD)
	for floor_now in 9:
		var y := top() + (floor_now + 0.5) * STOREY
		Ui.text(self, Vector2(edge, y + 11), "−%d" % floor_now if floor_now > 0 else "0", 30, Ui.INK if absf(lift - floor_now) < 0.4 else Ui.QUIET, "head", HORIZONTAL_ALIGNMENT_CENTER, SHAFT)
	for id in Campaign.MISSIONS: draw_room(id, id in open)
	# Which door the page on the right is about.
	var spot := place(here)
	draw_rect(spot.grow(2), Ui.PAPER, false, 3.0)
	# Between two doors an arrow at the edge would point from the wrong one.
	if spot.end.x > edge + MAP - 40: Ui.arrow(self, Vector2(edge + MAP + 18, spot.get_center().y), 10.0, 1, Ui.PAPER)

func draw_room(id: String, can: bool) -> void:
	var spot := place(id)
	var won: bool = id in campaign.done
	var secret: bool = id == "self" and not won and not can
	var over := spot.has_point(Ui.mouse(self)) and not secret
	var mood: Color = MOOD[Campaign.MISSIONS[id].biome]
	var narrow := spot.size.x < MAP * 0.5
	# Nobody is there yet: dark. Whoever has been there left the light on.
	var light := 0.62 if won else (1.0 if can else (0.34 if over else 0.16))
	draw_polygon(PickScreen.whole(spot), PackedColorArray([mood.lerp(Ui.PANEL, 1.0 - 0.34 * light), mood.lerp(Ui.PANEL, 1.0 - 0.62 * light), mood.lerp(Ui.PANEL, 1.0 - 0.34 * light), mood.lerp(Ui.PANEL, 1.0 - 0.14 * light)]))
	if not secret and not narrow:
		var tall := spot.size.y
		draw_texture_rect(Portraits.of(Campaign.MISSIONS[id].biome), Rect2(spot.end.x - tall - 6, spot.position.y, tall, tall), false, Color(1, 1, 1, lerpf(0.25, 1.0, light)))
	if can: draw_rect(spot.grow(-1.5), Color(Ui.GOLD, 0.75 + 0.25 * sin(time * 3.0)), false, 3.0)
	elif not secret: draw_rect(spot.grow(-1), Color(Ui.AQUA, 0.8 if over else 0.2), false, 2.0)
	var lead := 18.0
	if won:
		var tick := spot.position + Vector2(28, spot.size.y * 0.5)
		draw_polyline(PackedVector2Array([tick + Vector2(-9, 0), tick + Vector2(-2, 8), tick + Vector2(11, -9)]), Ui.GOOD, 4.0, true)
		lead = 50.0
	var label: String = "?" if secret else Story.MISSIONS[id][0]
	var room := spot.size.x - lead - (12.0 if narrow else 96.0)
	var letters := Chip.fit(label, 26 if narrow else 32, room, "head")
	Ui.text(self, spot.position + Vector2(lead, spot.size.y * 0.5 + letters * 0.35), label, letters, Ui.PAPER if won or can or over else Ui.QUIET, "head")
	if not secret: spots.append([spot, func(): here = id; Sfx.play("select", 0.0, -8.0), ""])

# --- the office and the crew --------------------------------------------------------------

const HEAD := 120.0          # the sign over the page
const TASK := 52.0           # and what to do there, right under it

func draw_brief() -> void:
	var area := side()
	page(area)
	var plan: Dictionary = Campaign.MISSIONS[here]
	var from := area.position + Vector2(40, 0)
	var wide := area.size.x - 80
	# The sign: where it is and what the floor is like there.
	var sign := Rect2(area.position, Vector2(area.size.x, HEAD))
	var mood: Color = MOOD[plan.biome]
	draw_polygon(PickScreen.whole(sign), PackedColorArray([mood.lerp(Ui.PANEL, 0.80), mood.lerp(Ui.PANEL, 0.35), mood.lerp(Ui.PANEL, 0.62), mood.lerp(Ui.PANEL, 0.92)]))
	draw_texture_rect(Portraits.of(plan.biome), Rect2(sign.end - Vector2(HEAD + 28, HEAD - 4), Vector2.ONE * (HEAD - 8)), false)
	var story: String = Story.UI.tier % int(plan.at.y) if plan.at.y > 0 else Story.UI.ground
	var ground: String = Words.BIOMES[plan.biome][0]
	Ui.text(self, from + Vector2(0, 36), "%s  /  %s" % [story, ground], 26, Ui.MUTED, "head")
	Ui.text(self, from + Vector2(-3, 102), Story.MISSIONS[here][0], Chip.fit(Story.MISSIONS[here][0], 70, wide - HEAD, "title"), Ui.PAPER, "title")
	spots.append([sign, Callable(), "%s: %s" % Words.BIOMES[plan.biome]])
	var task := Rect2(area.position + Vector2(0, HEAD), Vector2(area.size.x, TASK))
	draw_rect(task, Ui.GOLD.lerp(Ui.INK, 0.82))
	draw_rect(Rect2(task.position, Vector2(8, TASK)), Ui.GOLD)
	var goal := Story.goal(here)
	Ui.text(self, from + Vector2(0, HEAD + 36), goal, Chip.fit(goal, 28, wide, "bold"), Ui.GOLD, "bold")
	var y := HEAD + TASK + 40.0
	y += Ui.block(self, from + Vector2(0, y), Story.MISSIONS[here][1], wide, 26, Ui.MUTED) - 6
	y = draw_foes(from, y, wide, plan.foes)
	y = draw_crew(from, y + 16, wide, plan.crew if ready_to_go() else 3)
	draw_shelf(from + Vector2(0, y + 14), wide)
	# A strip of its own for the explanations, so that they never look like a part of the list.
	var strip := area.end.y - 58
	draw_rect(Rect2(from.x, strip, wide, 2), Ui.LINE)
	var about := line
	if about == "":
		about = Words.by(Story.UI.hint) if not campaign.stock().is_empty() else (Words.by(Story.UI.hint_kind) if campaign.roster.size() > 1 else "") + Story.UI.bare
		if campaign.ended != "": about = Story.UI.over
		elif running not in ["", here] and ready_to_go(): about = Story.UI.replaces % Story.MISSIONS[running][0]
		elif campaign.level == 3 and (foe.is_hovered() or Pad.chosen == foe): about = Story.UI.mercy_kids
		elif int(campaign.fails.get(here, 0)) > 1 and here != running and ready_to_go(): about = Story.UI.mercy_kids if campaign.level == 3 else Story.UI.mercy
	Ui.text(self, Vector2(from.x, strip + 38), about, Chip.fit(about, 26, wide - 24, "body"), Ui.PAPER if line != "" else Ui.MUTED)

## The name of a part of the page with a line to its end; both sides have their own colour.
func part_of(at: Vector2, value: String, wide: float, ink: Color) -> void:
	Ui.text(self, at + Vector2(0, 24), value, 28, ink, "head")
	var used := Ui.wide(value, 28, "head") + 20
	draw_rect(Rect2(at + Vector2(used, 14), Vector2(wide - used, 2)), Color(ink, 0.35))

## Whom to expect: who it is and what it carries, in words too.
func draw_foes(from: Vector2, y: float, wide: float, foes: Array) -> float:
	const TALL := 72.0
	part_of(from + Vector2(0, y), Story.UI.foes, wide, Ui.SKY)
	y += 38
	if foes.is_empty(): Ui.text(self, from + Vector2(0, y + 44), Story.UI.same, 28, Ui.PAPER, "head")
	var many := maxi(3, foes.size())
	var gap := 16.0 if many == 3 else 8.0
	var column := floorf((wide - (many - 1) * gap) / many)
	var face := TALL if many < 5 else 56.0
	for i in foes.size():
		var one: Dictionary = foes[i]
		var card := Rect2(from + Vector2(i * (column + gap), y), Vector2(column, TALL))
		draw_rect(card, Ui.SKY.lerp(Ui.INK, 0.84))
		Ui.badge(self, "giant" if one.get("boss", false) else one.kind, Rect2(card.position + Vector2(0, (TALL - face) * 0.5), Vector2.ONE * face), 1)
		var named: String = Words.BATTLE.boss if one.get("boss", false) else Words.NAMES[one.kind]
		var spares: Array = one.get("spares", [])
		var armed: String = Words.SHORT[one.module] + (" +%d" % spares.size() if not spares.is_empty() else "")
		var pictured := column > 280
		var room := column - face - 20 - (56.0 if pictured else 0.0)
		Ui.text(self, card.position + Vector2(face + 12, 31), named, Chip.fit(named, 28, room, "head"), Ui.PAPER, "head")
		Ui.text(self, card.position + Vector2(face + 12, 59), armed, Chip.fit(armed, 24, room), Ui.MUTED)
		if pictured: Ui.slot(self, one.module, Rect2(card.end - Vector2(60, 60), Vector2(48, 48)))
		spots.append([card, Callable(), "%s: %s" % [named, ", ".join(([one.module] + spares).map(func(m): return Words.SHORT[m].to_lower()))]])
	return y + TALL

## Everybody on a card of their own; whoever is not needed for this mission stays in the shade.
func draw_crew(from: Vector2, y: float, wide: float, needed: int) -> float:
	part_of(from + Vector2(0, y), Story.UI.crew, wide, Ui.GOLD)
	# Right where it is changed, not at the bottom of the page.
	if here == running:
		var note: String = Story.UI.later
		var room := Ui.wide(note, 24, "bold") + 32
		draw_rect(Rect2(from + Vector2(wide - room, y - 8), Vector2(room, 38)), Ui.GOLD)
		Ui.text(self, from + Vector2(wide - room + 16, y + 19), note, 24, Ui.INK, "bold")
	# A click may move two things at once: both of them light up.
	var both := []
	taking = ""
	if touched.size() == 2:
		if touched[1] == "kind" and campaign.partner(touched[0]) >= 0: both = [touched[0], campaign.partner(touched[0])]
		elif touched[1] != "kind": taking = campaign.next_part(touched[0], touched[1])
	y += 38
	var many := maxi(2, campaign.fit.filter(func(one): return one.kind != "").size())
	var column := floorf((wide - (many - 1) * 16.0) / many)
	var slots := ["claw", "back"] + (["pocket"] if "pocket" in campaign.perks else [])
	const TALL := FACE + PART + 68.0
	for index in many:
		var one: Dictionary = campaign.fit[index]
		var card := Rect2(from + Vector2(index * (column + 16.0), y), Vector2(column, TALL))
		draw_rect(card, Color(Ui.SHELL, 0.75))
		if index in both: draw_rect(card.grow(1), Ui.GOLD, false, 3.0)
		if one.kind == "": continue
		var at := card.position + Vector2(14, 14)
		var fade := 1.0 if index < needed else 0.35
		var face := Rect2(at, Vector2.ONE * FACE)
		Ui.badge(self, one.kind, face, 0, fade)
		var turns := campaign.roster.size() > 1
		if turns: frame_it(face, fade)
		var attack: Array = Words.ATTACKS[Defs.BORGS[one.kind].attack]
		var room := card.end.x - face.end.x - 32
		Ui.text(self, at + Vector2(FACE + 16, 32), Words.NAMES[one.kind], Chip.fit(Words.NAMES[one.kind], 34, room, "head"), Color(Ui.PAPER, fade), "head")
		Ui.text(self, at + Vector2(FACE + 16, 64), attack[0], 26, Color(Ui.GOLD, fade), "bold")
		# Only two of them: there is room to say what the attack does, beside the modules.
		var past := slots.size() * (PART + 16)
		if column - past > 260:
			var fits := settle(attack[1], column - past - 28, TALL - 22)
			Ui.block(self, at + Vector2(past, fits.x), attack[1], column - past - 28, int(fits.y), Color(Ui.MUTED, fade))
		if turns: spots.append([face, campaign.turn_kind.bind(index, 1), about_kind(index), func(way: int): campaign.turn_kind(index, way), [index, "kind"]])
		for i in slots.size():
			var kind: String = one[slots[i]]
			var part := Rect2(at + Vector2(i * (PART + 16), FACE + 12), Vector2.ONE * PART)
			Ui.slot(self, kind, part, fade)
			frame_it(part, fade)
			var label: String = Words.SHORT[kind] if kind != "" else [Story.UI.claw, Story.UI.backs, Story.UI.pocket][i]
			Ui.text(self, part.position + Vector2(-6, PART + 28), label, Chip.fit(label, 24, PART + 12, "head"), Color(Ui.PAPER if kind != "" else Ui.QUIET, fade), "head", HORIZONTAL_ALIGNMENT_CENTER, PART + 12)
			spots.append([part, swap_part.bind(index, slots[i]), about_part(index, slots[i]), func(way: int): swap_part(index, slots[i], way), [index, slots[i]]])
	return y + TALL

## Where a description starts and how big it is, so that it stays on its card: first it moves up, then it shrinks.
static func settle(value: String, wide: float, bottom: float) -> Vector2:
	var start := FACE + 18.0
	var letters := 24
	while letters > 18 and start - letters + Ui.tall(value, wide, letters) > bottom:
		if start > 96.0: start = maxf(96.0, start - 10.0)
		else: letters -= 1
	return Vector2(start, letters)

func about_kind(index: int) -> String:
	var other := campaign.partner(index)
	var line_of := CrewScreen.about(campaign.fit[index].kind)
	return line_of if other < 0 else Story.UI.trade % Words.NAMES[campaign.fit[other].kind] + " " + line_of

## What it is, and what a click does with it: nobody is promised a spare that is not there.
func about_part(index: int, slot: String) -> String:
	var now: String = campaign.fit[index][slot]
	var next := campaign.next_part(index, slot)
	if now == "" and next == "": return Story.UI.bare
	var what: String = Story.UI.put % Words.SHORT[next] if now == "" else (Story.UI.off if next == "" else Story.UI.change % Words.SHORT[next])
	return what if now == "" else "%s: %s %s" % [Words.SHORT[now], Words.MODULES[now], what]

## What lies on the shelf, and on the right what holds for the whole crew.
func draw_shelf(from: Vector2, wide: float) -> void:
	const SIDE := 52.0
	Ui.text(self, from + Vector2(0, 36), Story.UI.stock, 28, Ui.QUIET, "head")
	var stock := campaign.stock()
	var x := Ui.wide(Story.UI.stock, 28, "head") + 20
	if stock.is_empty(): Ui.text(self, from + Vector2(x, 36), Story.UI.none, Chip.fit(Story.UI.none, 26, wide - x - (0.0 if campaign.perks.is_empty() else campaign.perks.size() * 60.0 + 160.0), "body"), Ui.QUIET)
	for kind in stock:
		var rect := Rect2(from + Vector2(x, 0), Vector2.ONE * SIDE)
		Ui.slot(self, kind, rect)
		if kind == taking: draw_rect(rect.grow(3), Ui.GOLD, false, 3.0)
		if stock[kind] > 1: Ui.text(self, rect.position + Vector2(SIDE + 6, 36), "×%d" % stock[kind], 26, Ui.PAPER, "head")
		spots.append([rect, Callable(), "%s: %s" % [Words.NAMES[kind], Words.MODULES[kind]]])
		x += SIDE + (12 if stock[kind] == 1 else 52)
	if campaign.perks.is_empty(): return
	x = wide - campaign.perks.size() * (SIDE + 8) + 8
	Ui.text(self, from + Vector2(x - 20 - Ui.wide(Story.UI.perks, 28, "head"), 36), Story.UI.perks, 28, Ui.QUIET, "head")
	for perk in campaign.perks:
		var spot := Rect2(from + Vector2(x, 0), Vector2.ONE * SIDE)
		Ui.stamp(self, spot.get_center(), Story.PERK_ICONS[perk], SIDE, Ui.GOLD, Ui.SHELL)
		spots.append([spot, Callable(), "%s: %s" % Story.PERKS[perk]])
		x += SIDE + 8

## The edge of whatever a click changes.
func frame_it(rect: Rect2, fade: float) -> void:
	var on := rect.has_point(Ui.mouse(self))
	draw_rect(rect.grow(1), Ui.GOLD if on else Color(Ui.AQUA, 0.5 * fade), false, 3.0 if on else 2.0)

func swap_part(index: int, slot: String, way := 1) -> void:
	campaign.turn_part(index, slot, way)
	Sfx.play("snap", 0.04, -8.0)
