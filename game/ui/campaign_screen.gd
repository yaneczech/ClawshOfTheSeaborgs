class_name CampaignScreen
extends SeaPage
## The way down on the left, the next office and the crew for it on the right.

signal go(id: String)
signal back
signal again
const MAP := 536.0
const SIGN := Vector2(232, 56)
const FACE := 152.0
const PART := 80.0
var campaign: Campaign
var here := ""               # the mission on the right
var spots := []              # [Rect2, Callable, text]
var hot := -1
var line := ""
var sure := false
var start := SeaPage.main_chip(Story.UI.go)
var leave := Chip.new(Story.UI.back, Vector2.ZERO, Vector2(120, 64), "link")
var anew := Chip.new(Story.UI.again, Vector2.ZERO, Vector2(200, 64), "link")
var foe := Chip.new("", Vector2.ZERO, Vector2(400, 64), "dial")

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	main = start
	out = leave
	start.pressed.connect(func(): campaign.save(); go.emit(here))
	leave.pressed.connect(func(): campaign.save(); back.emit())
	anew.pressed.connect(func():
		if sure: again.emit()
		sure = true
		anew.caption = Story.UI.sure)
	foe.font_size = 28
	foe.stepped.connect(func(way: int): campaign.level = posmod(campaign.level + way, 3); campaign.save())
	for chip in [start, leave, anew, foe]: add_child(chip)
	var open := campaign.open()
	here = open[0] if not open.is_empty() else (campaign.done[-1] if not campaign.done.is_empty() else "gate")

func ready_to_go() -> bool: return here in campaign.open()

func side() -> Rect2:
	var area := frame()
	return Rect2(area.position.x + MAP + 40, 64, area.size.x - MAP - 40, size.y - 64 - Ui.FOOT - 24)

func _process(delta: float) -> void:
	super(delta)
	var area := side()
	start.visible = ready_to_go()
	foe.caption = "%s: %s" % [Story.UI.level, Story.UI.levels[campaign.level]]
	foe.position = Vector2(area.position.x, size.y - Ui.FOOT + 16)
	anew.visible = not campaign.done.is_empty() or not campaign.fails.is_empty()
	foot([leave, anew])
	hot = -1
	for i in spots.size():
		if spots[i][0].has_point(get_local_mouse_position()): hot = i
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hot >= 0 and spots[hot][1].is_valid() else CURSOR_ARROW

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT): return
	for spot in spots:
		if spot[0].has_point(event.position) and spot[1].is_valid():
			spot[1].call()
			return

func _draw() -> void:
	sea()
	line = spots[hot][2] if hot >= 0 and hot < spots.size() else ""
	spots = []
	Ui.neon(self, Vector2(frame().position.x - 4, 136), Story.UI.title, 96)
	draw_map()
	draw_brief()

# --- the map ------------------------------------------------------------------------------

## The missions are signs of the floors of one building; two on a floor are a choice.
func place(id: String) -> Rect2:
	var at: Vector2 = Campaign.MISSIONS[id].at
	var from := frame().position.x + 56.0
	var middle := from + (MAP - 56.0) * (0.5 if at.x == 0.5 else (0.0 if at.x < 0.5 else 1.0))
	if at.x != 0.5: middle += SIGN.x * (0.5 if at.x < 0.5 else -0.5)
	return Rect2((Vector2(middle, 220 + at.y * (size.y - 220 - 220) / 8.0) - SIGN * 0.5).round(), SIGN)

func draw_map() -> void:
	var open := campaign.open()
	var edge := frame().position.x
	for floor_now in 9:
		var y := 220 + floor_now * (size.y - 220 - 220) / 8.0
		Ui.text(self, Vector2(edge, y + 9), "−%d" % floor_now if floor_now > 0 else "0", 26, Ui.QUIET, "head")
	for id in Campaign.MISSIONS:
		for next in Campaign.MISSIONS[id].next:
			var walked: bool = id in campaign.done and (next in campaign.done or next in open)
			draw_line(place(id).get_center(), place(next).get_center(), Ui.GOLD if walked else Color(Ui.PAPER, 0.16), 5.0 if walked else 3.0, true)
	for id in Campaign.MISSIONS:
		var spot := place(id)
		var won: bool = id in campaign.done
		var can: bool = id in open
		var secret: bool = id == "self" and not won and not can
		var over := spot.has_point(get_local_mouse_position()) and not secret
		if can: Ui.shine(self, spot, Ui.GOLD, 0.35 + 0.15 * sin(time * 3.0), 20)
		draw_rect(spot, Ui.GOLD if can else (Ui.RAISED if won or over else Ui.PANEL))
		if here == id: draw_rect(spot.grow(4), Ui.PAPER, false, 3.0)
		var ink := Ui.INK if can else (Ui.PAPER if won else Ui.QUIET)
		var lead := 14.0
		if won:
			var tick := spot.position + Vector2(24, spot.size.y * 0.5)
			draw_polyline(PackedVector2Array([tick + Vector2(-9, 0), tick + Vector2(-2, 8), tick + Vector2(11, -9)]), Ui.GOOD, 4.0, true)
			lead = 44.0
		var label: String = "?" if secret else Story.MISSIONS[id][0]
		var room := SIGN.x - lead - 14.0
		Ui.text(self, spot.position + Vector2(lead, spot.size.y * 0.5 + 9), label, Chip.fit(label, 26, room, "head"), ink, "head", HORIZONTAL_ALIGNMENT_LEFT if won else HORIZONTAL_ALIGNMENT_CENTER, room)
		if not secret: spots.append([spot, func(): here = id; Sfx.play("select", 0.0, -8.0), Story.MISSIONS[id][1]])

# --- the office and the crew --------------------------------------------------------------

func draw_brief() -> void:
	var area := side()
	page(area)
	var plan: Dictionary = Campaign.MISSIONS[here]
	var from := area.position + Vector2(48, 0)
	var wide := area.size.x - 96
	Ui.text(self, from + Vector2(-3, 96), Story.MISSIONS[here][0], Chip.fit(Story.MISSIONS[here][0], 76, wide - 220, "title"), Ui.PAPER, "title")
	Ui.text(self, from + Vector2(wide - 300, 88), Story.UI.tier % int(plan.at.y) if plan.at.y > 0 else Story.UI.ground, 40, Ui.QUIET, "head", HORIZONTAL_ALIGNMENT_RIGHT, 300)
	var y := 140.0 + Ui.block(self, from + Vector2(0, 140), Story.MISSIONS[here][1], wide, 28, Ui.MUTED)
	Ui.text(self, from + Vector2(0, y + 16), Story.goal(here), 30, Ui.GOLD, "bold")
	y += 48
	# Whom to expect.
	Ui.text(self, from + Vector2(0, y + 40), Story.UI.foes, 28, Ui.QUIET, "head")
	var x := 112.0
	if plan.foes.is_empty(): Ui.text(self, from + Vector2(x, y + 40), Story.UI.same, 28, Ui.SKY, "head")
	for one in plan.foes:
		var rect := Rect2(from + Vector2(x, y), Vector2(80, 80))
		Ui.badge(self, "giant" if one.get("boss", false) else one.kind, rect, 1)
		Ui.slot(self, one.module, Rect2(rect.end - Vector2(34, 34), Vector2(34, 34)))
		var carried: Array = [one.module] + one.get("spares", [])
		spots.append([rect, Callable(), "%s: %s" % [Words.NAMES[one.kind] if not one.get("boss", false) else Words.BATTLE.boss, ", ".join(carried.map(func(m): return Words.SHORT[m].to_lower()))]])
		x += 92
	var ground := Rect2(from + Vector2(wide - 260, y), Vector2(260, 80))
	draw_rect(ground, Ui.SHELL)
	draw_texture_rect(Portraits.of(plan.biome), Rect2(ground.position + Vector2(4, 4), Vector2(72, 72)), false)
	Ui.text(self, ground.position + Vector2(88, 50), Words.BIOMES[plan.biome][0], 28, Ui.PAPER, "head")
	spots.append([ground, Callable(), "%s: %s" % Words.BIOMES[plan.biome]])
	y += 104
	Ui.rule(self, from + Vector2(0, y), wide)
	draw_crew(from + Vector2(0, y + 16), wide, plan.crew if ready_to_go() else 3)
	var about := line
	if about == "":
		about = Story.UI.hint
		if campaign.ended != "": about = Story.UI.over
		elif int(campaign.fails.get(here, 0)) > 1 and ready_to_go(): about = Story.UI.mercy
	Ui.text(self, Vector2(from.x, area.end.y - 24), about, Chip.fit(about, 26, wide, "body"), Ui.PAPER if line != "" else Ui.MUTED)

## Three places; whoever is not needed for this mission stays in the shade.
func draw_crew(from: Vector2, wide: float, needed: int) -> void:
	Ui.text(self, from + Vector2(0, 36), Story.UI.crew, 28, Ui.QUIET, "head")
	var x := wide
	for perk in campaign.perks:
		x -= 48
		var spot := Rect2(from + Vector2(x, 2), Vector2(44, 44))
		Ui.stamp(self, spot.get_center(), Story.PERK_ICONS[perk], 44, Ui.GOLD, Ui.SHELL)
		spots.append([spot, Callable(), "%s: %s" % Story.PERKS[perk]])
	var column := floorf(wide / 3.0)
	var slots := ["claw", "back"] + (["pocket"] if "pocket" in campaign.perks else [])
	for index in 3:
		var one: Dictionary = campaign.fit[index]
		var at := from + Vector2(index * column, 60)
		if one.kind == "": continue
		var fade := 1.0 if index < needed else 0.35
		var face := Rect2(at, Vector2.ONE * FACE)
		Ui.badge(self, one.kind, face, 0, fade)
		Ui.text(self, at + Vector2(FACE + 16, 32), Words.NAMES[one.kind], Chip.fit(Words.NAMES[one.kind], 32, column - FACE - 28, "head"), Color(Ui.PAPER, fade), "head")
		Ui.text(self, at + Vector2(FACE + 16, 64), Words.ATTACKS[Defs.BORGS[one.kind].attack][0], 26, Color(Ui.QUIET, fade))
		if campaign.roster.size() > 1: spots.append([face, campaign.turn_kind.bind(index, 1), CrewScreen.about(one.kind)])
		for i in slots.size():
			var kind: String = one[slots[i]]
			var part := Rect2(at + Vector2(i * (PART + 20), FACE + 16), Vector2.ONE * PART)
			if part.has_point(get_local_mouse_position()): draw_rect(part.grow(3), Ui.GOLD)
			Ui.slot(self, kind, part, fade)
			var label: String = Words.SHORT[kind] if kind != "" else [Story.UI.claw, Story.UI.backs, Story.UI.pocket][i]
			Ui.text(self, part.position + Vector2(-8, PART + 28), label, Chip.fit(label, 24, PART + 16, "head"), Color(Ui.PAPER if kind != "" else Ui.QUIET, fade), "head", HORIZONTAL_ALIGNMENT_CENTER, PART + 16)
			spots.append([part, swap_part.bind(index, slots[i]), "%s: %s" % [Words.NAMES[kind], Words.MODULES[kind]] if kind != "" else Story.UI.hint])
	# What lies on the shelf.
	var y := FACE + PART + 122.0
	Ui.text(self, from + Vector2(0, y + 36), Story.UI.stock, 28, Ui.QUIET, "head")
	var stock := campaign.stock()
	x = 160.0
	if stock.is_empty(): Ui.text(self, from + Vector2(x, y + 36), Story.UI.none, 26, Ui.QUIET)
	for kind in stock:
		var rect := Rect2(from + Vector2(x, y - 4), Vector2(64, 64))
		Ui.slot(self, kind, rect)
		if stock[kind] > 1: Ui.text(self, rect.position + Vector2(70, 42), "×%d" % stock[kind], 26, Ui.PAPER, "head")
		spots.append([rect, Callable(), "%s: %s" % [Words.NAMES[kind], Words.MODULES[kind]]])
		x += 76 if stock[kind] == 1 else 116

func swap_part(index: int, slot: String) -> void:
	campaign.turn_part(index, slot)
	Sfx.play("snap", 0.04, -8.0)
