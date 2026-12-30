class_name BattleHud
extends Control
## Everything drawn over the battlefield: two columns at the sides, one sign on top, the board free between them.
const RIM := 32.0
const COLUMN := 320.0
const GAP := 8.0
const CARD := 88.0
const POCKET := 44.0                # one more line on a card when there are pockets
const TILE := 120.0
const REACH := 24.0                 # how far the card of whoever acts slides towards the board
const CALL := 0.45                  # how long its signal travels
const BUTTON := 80.0
const METER := 64.0

signal taught
signal outlined                      # the purple outline has been explained once more

var view: BattleView
var tiles: Array[Chip] = []         # base attack, claw module
var bang_chip: Chip
var end_chip: Chip
var stand_in := Chip.new(Words.NET.stand_in, Vector2.ZERO, Vector2(COLUMN, 56), "solid")      # the host stops waiting for a friend
var undo_chip: Chip
var pops: Array[Dictionary] = []
var banner_text := ""
var banner_color := Ui.GOLD
var banner_time := 0.0
var banner_length := 1.0
var chain_count := 0
var chain_time := 0.0
var said := ""                      # the ship computer
var said_time := 0.0
var said_loud := false
var time := 0.0
var cards: Array = []               # [Rect2, Borg]
var swap_spot := Rect2()
var card_end := 0.0                 # where the cards in the left column end
var lessons: Array = []
var coach := -1
var lesson_turn := 0
var next_chip: Chip
var skip_chip: Chip
var was_on_end := false
var pockets := false
var full := {}                      # id -> steps and attacks at the start of the turn
var full_turn := -1
var comics: Array[Dictionary] = []       # drawings over the board
var columns := [RIM, RIM]                   # where the cards on both sides end
var speeches: Array[Dictionary] = []     # what the crews say
var points: Array = []              # shown score; the rules are ahead during playback
var rage: Array = []                # and the shown fury
const SURE := 3.0
var sure := 0.0                     # the keyboard has asked for the end of the turn once, seconds to ask again
var holding := 0.0                  # the button for the end of the turn, of 1
var asked := ""                     # an attack somebody has just reached for with a gamepad
var asked_time := 0.0
var out := {}                       # id -> how far its card has slid out of the column
var called := -1                    # whose card has just sent a signal to the board
var call_time := 0.0
var marks: Array[Rect2] = []        # lives and labels over the creatures, and the creatures themselves
var notes: Array[Rect2] = []        # hints that are open just now
var quiet := 0.0                    # see hush()
var rage_time := 0.0                # somebody has just had enough
## Picture, width on the screen, where the word goes, how wide it may be, its colour.
const DRAWINGS := {
	"tear": [preload("res://game/assets/comics/tear.svg"), 300.0, Vector2(0.50, 0.43), 0.46, Ui.INK],
	"crash": [preload("res://game/assets/comics/crash.svg"), 380.0, Vector2(0.52, 0.48), 0.33, Ui.PAPER],
	"flash": [preload("res://game/assets/comics/flash.svg"), 320.0, Vector2(0.48, 0.58), 0.50, Ui.INK],
	"splash": [preload("res://game/assets/comics/splash.svg"), 200.0, Vector2(0.50, 0.24), 0.80, Ui.INK],
}
const BALLOON := preload("res://game/assets/comics/say.svg")
const BALLOON_PAPER := Color("f1f4ec")
const BALLOON_INK := Color("0a1215")
const BALLOON_LINE := 3.4
const CAPITAL := 0.70                            # height of a capital letter
const SWEARING := preload("res://game/assets/comics/swear.svg")

func _ready() -> void:
	points = view.battle.score.duplicate()
	rage = view.battle.fury.duplicate()
	pockets = view.battle.units.any(func(u): return not u.belt.is_empty())
	enlarge(self)
	mouse_filter = MOUSE_FILTER_IGNORE
	for index in 2:
		var chip := Chip.new("", Vector2.ZERO, Vector2((COLUMN - GAP) * 0.5, TILE), "tile")
		chip.key_hint = str(index + 1)
		chip.pad = ["x", "y"][index]
		chip.pressed.connect(func(): view.arm(["base", "claw"][index]))
		add_child(chip)
		tiles.append(chip)
	bang_chip = Chip.new("", Vector2.ZERO, Vector2(COLUMN, METER), "meter")
	bang_chip.key_hint = "3"
	bang_chip.pad = "rt"
	bang_chip.pressed.connect(func(): view.arm("bang"))
	add_child(bang_chip)
	undo_chip = Chip.new("", Vector2.ZERO, Vector2(BUTTON, BUTTON), "quiet")
	undo_chip.icon_name = "undo"
	undo_chip.pad = "b"
	undo_chip.pressed.connect(func(): view.undo())
	add_child(undo_chip)
	end_chip = Chip.new(Words.BATTLE.end, Vector2.ZERO, Vector2(COLUMN - GAP - BUTTON, BUTTON))
	end_chip.font_size = 36
	end_chip.pad = "view"
	end_chip.pressed.connect(func(): view.end_turn())
	add_child(end_chip)
	stand_in.font_size = 28
	stand_in.pad = "lt"
	stand_in.pressed.connect(func(): view.impatient.emit(view.battle.side))
	add_child(stand_in)

const OFTEN := 3                     # how many times the purple outline is explained beside a rival
static var told := 0
var explains := false
var telling := 0.0                   # how long the explanation has been up
static var large := false            # the player wants bigger letters over the board
const LARGE := 1.2

## Over the whole window, everything in it bigger when the player wants it so.
static func enlarge(control: Control) -> void:
	var times := LARGE if large else 1.0
	control.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	control.anchor_right = 1.0 / times
	control.anchor_bottom = 1.0 / times
	control.offset_right = 0.0
	control.offset_bottom = 0.0
	control.scale = Vector2.ONE * times

## Nobody talks for a while, so that something more important can be read.
func hush(seconds: float) -> void:
	quiet = seconds
	for one in comics + speeches: one.age = maxf(one.age, one.length - 0.15)

func popup(at: Vector3, text: String, color: Color, size_value := 40) -> void:
	pops.append({"at": at, "text": text, "color": color, "size": size_value, "age": 0.0, "side": randf_range(-14, 14)})

## One drawing at a time: the next one sends the last one away.
func comic(shape: String, at: Vector3, word: String) -> void:
	for one in comics: one.age = maxf(one.age, one.length - 0.12)
	comics.append({"shape": shape, "at": at, "word": word, "age": 0.0, "length": 1.05, "tilt": randf_range(-0.10, 0.06)})

## An empty line stands for words that cannot be printed.
func speech(who: Node3D, line: String, high := 1.45) -> void:
	if quiet > 0.0: return
	for one in speeches: one.age = maxf(one.age, one.length - 0.15)
	var words := Ui.tie(line)
	# As narrow as it goes without another line, so that the lines are alike and sit well in the oval.
	var room := ceilf(minf(300.0, Ui.wide(words, 26, "bold"))) + 2.0
	var area := measure(words, room)
	while room > 90.0 and measure(words, room - 6.0).y <= area.y and measure(words, room - 6.0).x <= room - 6.0: room -= 6.0
	area = Vector2(room, area.y)
	speeches.append({"who": who, "at": who.position, "line": words, "high": high, "area": area, "age": 0.0, "length": 1.7 + line.length() * 0.035})

## Spaces where a line breaks must not count, they would push the line off the centre.
const BREAKS := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_TRIM_EDGE_SPACES
func measure(line: String, room: float) -> Vector2:
	return Ui.font("bold").get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_CENTER, room, 26, -1, BREAKS)

func banner(text: String, color: Color, length := 1.0) -> void:
	banner_text = text
	banner_color = color
	banner_time = length
	banner_length = length
	chain_time = 0.0

func chain(count: int) -> void:
	chain_count = count
	chain_time = 1.5

func say(line: String, loud := false) -> void:
	said = line
	said_loud = loud
	said_time = 4.2

func _process(delta: float) -> void:
	time += delta
	var real := delta / maxf(Engine.time_scale, 0.01)
	if explains:
		# Counted once it has been up long enough to be read.
		if telling < 1.5 and telling + real >= 1.5: outlined.emit()
		telling += real
	else: telling = 0.0
	banner_time = maxf(0.0, banner_time - delta)
	chain_time = maxf(0.0, chain_time - delta)
	if banner_time <= 0.0: said_time = maxf(0.0, said_time - real)      # it waits for the big sign to go
	for pop in pops: pop.age += delta
	pops = pops.filter(func(p): return p.age < 1.1)
	for one in comics + speeches: one.age += real
	comics = comics.filter(func(c): return c.age < c.length)
	speeches = speeches.filter(func(s): return s.age < s.length)
	rage_time = maxf(0.0, rage_time - delta)
	asked_time = maxf(0.0, asked_time - real)
	sure = maxf(0.0, sure - real)
	quiet = maxf(0.0, quiet - real)
	call_time = maxf(0.0, call_time - real)
	var acts := acting()
	for one in view.battle.units: out[one.id] = move_toward(out.get(one.id, 0.0), 1.0 if one == acts else 0.0, real * 7.0)
	if acts != null and acts.id != called: call_time = CALL
	called = acts.id if acts != null else -1
	if not view.busy:
		points = view.battle.score.duplicate()
		rage = view.battle.fury.duplicate()
	var guest := view.away()
	var unit := view.selected
	var ready := unit != null and not view.busy and not view.over
	for index in 2:
		var chip := tiles[index]
		chip.position = Vector2(RIM + index * (chip.size.x + GAP), size.y - RIM - TILE)
		chip.tint = Ui.SIDES[view.battle.side]
		# A solved exercise leaves only the way on; its buttons belong to that.
		chip.visible = not view.over and unit != null and not guest and not (view.guide != null and view.guide.state == "won")
		if not chip.visible: continue
		var weapon: String = ["base", "claw"][index]
		var how := view.battle.attack_of(unit, weapon)
		chip.icon_name = how
		chip.sub = Words.ATTACKS[how][0] if how != "" else Words.NO_CLAW[0]
		chip.number = str(Defs.ATTACKS[how].damage) if how != "" and Defs.ATTACKS[how].damage > 0 else ""
		if how == "punch": chip.number = "2×1"
		if how == "torch": chip.number = "2+1"
		if how == "eel": chip.number = "1+"
		if how == "press": chip.number = "1/3"
		if how == "kick": chip.number = "1/2"
		# A friend with a bass box beside it, or beside the cell it is about to walk to.
		var ghost: Battle = view.preview if view.preview != null and view.plan.get("t", "") == "move" else view.battle
		chip.loud = chip.number != "" and not ghost.backers(ghost.by_id(unit.id), weapon).is_empty()
		if chip.loud:
			match how:
				"punch": chip.number = "2+1"
				"press": chip.number = "2/4"
				"kick": chip.number = "2/3"
				_: chip.number = str(int(chip.number[0]) + Defs.BASS) + chip.number.substr(1)
		# Lit when a click would use it, so that nobody has to choose.
		chip.active = view.armed == weapon or (view.armed == "" and view.plan.get("weapon", "") == weapon)
		chip.disabled = not ready or not view.battle.can_attack(unit, weapon)
	bang_chip.position = Vector2(RIM, size.y - RIM - TILE - GAP - METER)
	bang_chip.visible = tiles[0].visible and view.battle.fury_full > 0
	if bang_chip.visible:
		var how := view.battle.attack_of(unit, "bang")
		bang_chip.tint = Ui.SIDES[view.battle.side]
		bang_chip.icon_name = how
		bang_chip.caption = Words.ATTACKS[how][0]
		bang_chip.filled = rage[view.battle.side]
		bang_chip.parts = view.battle.fury_full
		bang_chip.sub = Words.BANG.ready if bang_chip.filled >= bang_chip.parts else "%d / %d" % [bang_chip.filled, bang_chip.parts]
		bang_chip.active = view.armed == "bang"
		bang_chip.disabled = not ready or not view.battle.can_attack(unit, "bang")
		bang_chip.hot = not bang_chip.disabled
	end_chip.position = Vector2(size.x - RIM - end_chip.size.x, size.y - RIM - BUTTON)
	undo_chip.position = Vector2(size.x - RIM - COLUMN, end_chip.position.y)
	for chip in [end_chip, undo_chip]: chip.tint = Ui.SIDES[view.battle.side]
	stand_in.position = Vector2(RIM, size.y - RIM - 88 - GAP - 56)
	stand_in.visible = not view.over and view.link != null and view.link.hosting and view.missing.has(view.battle.side)
	count_points()
	end_chip.disabled = view.busy
	# Nothing useful left to do: the button itself says so.
	end_chip.hot = view.battle.team(view.battle.side).all(func(u): return u.acted)
	undo_chip.visible = not view.over and not guest
	end_chip.visible = undo_chip.visible and view.drill < 0
	undo_chip.disabled = view.busy or view.history.is_empty()
	end_chip.held = maxf(holding, sure / SURE)
	end_chip.caption = Words.PAUSE.hold if holding > 0.0 else (Words.BATTLE.sure if sure > 0.0 else Words.BATTLE.end)
	var on_end := (end_chip.is_hovered() or ((holding > 0.0 or sure > 0.0) and view.drill < 0)) and not view.busy
	if on_end and not was_on_end: view.look_at_end()
	elif was_on_end and not on_end and not view.busy: view.look_at_cell(view.hover if Pad.on else Battle.NOWHERE)
	was_on_end = on_end
	watch_lesson()
	queue_redraw()

## Whoever the turn is about: the chosen one, and while something happens the one who does it.
func acting() -> Borg:
	if view.over: return null
	var unit := view.battle.by_id(view.actor_id) if view.busy else view.selected
	return unit if unit != null and not unit.is_charger() and view.shown.has(unit.id) and view.shown[unit.id].alive else null

func project(at: Vector3) -> Vector2: return view.stage.camera.unproject_position(at) / scale.x

func _draw() -> void:
	if view.battle == null: return
	marks.clear()
	if not view.busy and not view.over: draw_floor_signs()
	draw_units()
	if not view.busy and not view.over: draw_preview()
	if not view.intent.is_empty(): draw_intent()
	draw_pops()
	draw_comics()
	draw_computer()
	if view.over: return
	draw_banner()
	draw_status()
	draw_clock()
	cards.clear()
	var below := [RIM, RIM]
	for who in view.battle.teams:
		var x := RIM if who % 2 == 0 else size.x - RIM - COLUMN
		below[who % 2] = draw_side(who, x, below[who % 2]) + (GAP * 2 if view.battle.teams > 2 else 0.0)
	if Pad.on: draw_bumpers()
	card_end = below[0]
	columns = below
	draw_call()
	draw_points()
	notes.clear()
	draw_info()
	draw_coach()
	draw_able()
	draw_legend()

func _input(event: InputEvent) -> void:
	if Chat.writing: return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or view.busy or view.paused or view.over: return
	if event.device != Pad.POINTER and not Pad.keyboard_allowed(view, true): return
	var at: Vector2 = event.position / scale.x
	if swap_spot.has_point(at):
		view.swap()
		get_viewport().set_input_as_handled()
		return
	for card in cards:
		if card[0].has_point(at) and card[1].team == view.battle.side:
			view.select(card[1])
			get_viewport().set_input_as_handled()

## Whose card the mouse is on, or null.
func on_card(at := Ui.mouse(self)) -> Borg:
	if Pad.on: return null
	for card in cards: if card[0].has_point(at): return view.battle.by_id(card[1].id)
	return null

## Everything a balloon must not lie on.
func panels() -> Array[Rect2]:
	var high := TILE + GAP + 112 + (METER + GAP if view.battle.fury_full > 0 else 0.0)
	var list: Array[Rect2] = [
		Rect2(size.x * 0.5 - 224, RIM, 448, 92 if Words.goal(view.battle) != "" else 56),
		Rect2(RIM, size.y - RIM - high, COLUMN, high),
		Rect2(size.x - RIM - COLUMN, size.y - RIM - BUTTON, COLUMN, BUTTON)]
	if coach >= 0: list.append(coach_rect())
	if view.clock_shown(): list.append(clock_rect())
	list.append_array(Chat.taken)
	list.append_array(notes)
	if chain_time > 0.0: list.append(Rect2(size.x * 0.5 - 260, size.y * 0.29 - 100, 520, 130))
	for k in 2:
		if columns[k] > RIM: list.append(Rect2(RIM if k == 0 else size.x - RIM - COLUMN, RIM, COLUMN, columns[k] - RIM))
	# The lit card sticks out of its column.
	for card in cards:
		if out.get(card[1].id, 0.0) > 0.0: list.append(card[0].grow_individual(REACH + 20 if card[1].team % 2 == 1 else 0.0, 0, REACH + 20 if card[1].team % 2 == 0 else 0.0, 0))
	return list

## The middle of a balloon near the speaker: over the head when there is room, else beside, else below.
## `face` is the speaker on the screen, `room` how far it reaches, `top` how far up.
func beside(face: Vector2, room: float, top: float, half: Vector2) -> Vector2:
	var best := face
	var least := INF
	var taken := panels()
	var edge := half + Vector2.ONE * RIM * 0.5
	for turn in 72:
		var way := Vector2.UP.rotated(PI / 12.0 * (turn % 24))
		var more := turn / 24 * 45.0
		var at := face + way * (lerpf(room, top, maxf(0.0, -way.y)) + 22.0 + more + 1.0 / (way / half).length())
		var cost := (1.0 + way.y) * 40.0 + absf(way.x) * 12.0 + more
		var held := at.clamp(edge, size - edge)
		cost += at.distance_to(held) * 2.0
		var rect := Rect2(held - half, half * 2.0).grow(GAP)
		for panel in taken:
			var both := rect.intersection(panel).size
			cost += minf(both.x, both.y) * 20.0
		var near := (face - held) / (half + Vector2.ONE * room)
		if near.length() < 1.0: cost += (1.0 - near.length()) * 1000.0
		if cost < least:
			least = cost
			best = held
	return best

## The oval with a tail that points at the speaker: one shape with one outline, so nothing has to be joined.
static func balloon(on: CanvasItem, picture: Texture2D, at: Vector2, half: Vector2, tip: Vector2, fade: float) -> void:
	var oval := half - Vector2.ONE * BALLOON_LINE * 0.5
	var turn := ((tip - at) / oval).angle()
	var wide := clampf(15.0 / (Vector2.from_angle(turn + PI * 0.5) * oval).length(), 0.05, 0.4)
	var shape := PackedVector2Array()
	for i in 97: shape.append(at + Vector2.from_angle(lerpf(turn + wide, turn + TAU - wide, i / 96.0)) * oval)
	# The end is a little round, a line cannot turn that sharply.
	var left := (shape[-1] - tip).normalized()
	var right := (shape[0] - tip).normalized()
	for i in 5: shape.append(tip + (left * (1.0 - i / 4.0) ** 2 + right * (i / 4.0) ** 2) * 5.0)
	on.draw_colored_polygon(shape, Color(BALLOON_PAPER, fade))
	on.draw_texture_rect(picture, Rect2(at - half, half * 2.0), false, Color(1, 1, 1, fade))
	# It begins and ends on the far side of the oval, where the line is straight.
	var line := shape.slice(48) + shape.slice(0, 49)
	on.draw_polyline(line, Color(BALLOON_INK, fade), BALLOON_LINE, true)

## Is there a panel at this place of the window?
func covers(at: Vector2) -> bool:
	at /= scale.x
	if at.x < RIM + COLUMN and at.y > size.y - RIM - TILE - GAP - 112 - (METER + GAP if view.battle.fury_full > 0 else 0.0): return true
	if absf(at.x - size.x * 0.5) < 224 and at.y < RIM + 56: return true
	if coach >= 0 and coach_rect().has_point(at): return true
	return cards.any(func(card): return card[0].has_point(at))

# --- in the world ------------------------------------------------------------

## A module on a square sign.
func porthole(at: Vector2, r: float, kind: String, edge := Color(0, 0, 0, 0), fade := 1.0) -> void:
	var rect := Rect2((at - Vector2.ONE * r).round(), Vector2.ONE * r * 2.0)
	marks.append(rect.grow(4))
	draw_rect(rect.grow(4), edge if edge.a > 0.0 else Color(Ui.PANEL, 0.92 * fade))
	Ui.slot(self, kind, rect, fade)

func draw_floor_signs() -> void:
	var battle := view.battle
	if not battle.crate.is_empty():
		var at := project(view.ground(battle.crate.at) + Vector3(0, 0.9, 0)) + Vector2(0, sin(time * 2.4) * 5.0)
		porthole(at, 30, battle.kind_of(battle.crate.module))
		Ui.tag(self, at + Vector2(0, 52), Words.BATTLE.soon, 24)
	if battle.rumbling():
		for cell in view.terrain.smokers:
			var at := project(view.ground(cell) + Vector3(0, 1.75, 0))
			Ui.tag(self, at, Words.BATTLE.vent, 24, Ui.RED)
	# What somebody stands on would be hidden under them.
	for cell in battle.loose:
		var unit := battle.at(cell)
		if unit == null: continue
		var at := project(view.ground(cell) + Vector3(0, 0, 0.75))
		if unit != view.selected or battle.swappable(unit) == 0: porthole(at, 21, battle.kind_of(battle.loose[cell]))
	swap_spot = Rect2()
	if view.selected != null and battle.swappable(view.selected) != 0:
		var at := project(view.ground(view.selected.pos) + Vector3(0, 0, 0.95)) + Vector2(0, 22 + sin(time * 4.0) * 3.0)
		swap_spot = Rect2(at - Vector2(92, 34), Vector2(184, 68))
		var over_it := swap_spot.has_point(Ui.mouse(self)) or (Pad.on and view.hover == view.selected.pos)
		var tone: Color = Ui.SIDES[battle.side]
		Ui.plate(self, swap_spot, tone if over_it else Ui.PANEL, tone, false)
		var ink := Ui.INK if over_it else Ui.PAPER
		var slot := battle.slot_of(battle.loose[view.selected.pos])
		for one in [[-56, battle.kind_of(view.selected.get(slot))], [56, battle.kind_of(battle.loose[view.selected.pos])]]:
			var face := Portraits.of(one[1])
			draw_texture_rect(face, Rect2(at + Vector2(one[0] - 30, -30), Vector2(60, 60)), false)
		Ui.icon(self, "swap", at, 17, ink)
		if Pad.on and over_it: Glyph.draw(self, "a", Vector2(swap_spot.end.x, swap_spot.position.y))

## Arc from a to b on the screen with an arrow at its end, drawn as the way on the ground is.
func arc(a: Vector2, b: Vector2, color: Color, lift := 46.0, thin := 1.0, pointed := true) -> void:
	var mid := (a + b) * 0.5 - Vector2(0, lift)
	var curve := PackedVector2Array()
	for i in 25:
		var t := i / 24.0
		curve.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
		if i % 2 == 0: marks.append(Rect2(curve[i], Vector2.ZERO).grow(12))
	stroke(curve, color, thin, pointed)

## How many pixels a step of one metre takes in the middle of the picture, so that lines in the air are as thick as the one on the ground.
func metre() -> float:
	var eye := view.stage.camera
	var middle := view.stage.focus
	return clampf(project(middle).distance_to(project(middle + eye.global_basis.x)), 40.0, 170.0)

## A light line in a dark rim, a dot where it begins and a head where it ends. The numbers are those of BoardLines.way().
func stroke(line: PackedVector2Array, color: Color, thin := 1.0, pointed := true) -> void:
	var unit := metre() * thin
	var tip := line[-1]
	var ahead := Vector2.ZERO
	if pointed:
		# The line ends inside the head, and the head looks where the line was going.
		while line.size() > 2 and line[-1].distance_to(tip) < unit * 0.30: line.remove_at(line.size() - 1)
		ahead = (tip - line[-1]).normalized()
		line.append(tip - ahead * unit * 0.30)
	var beside := ahead.orthogonal()
	for one in [[Color(Ui.INK, color.a), 0.22, 0.13, 0.05], [color, 0.10, 0.075, 0.0]]:
		draw_polyline(line, one[0], one[1] * unit, true)
		draw_circle(line[0], one[2] * unit, one[0], true, -1.0, true)
		if not pointed: continue
		var rim: float = one[3]
		var foot := tip - ahead * (0.40 + rim) * unit
		var wing := beside * (0.24 + rim * 1.7) * unit
		var head := PackedVector2Array([foot + wing, tip + ahead * rim * 1.8 * unit, foot - wing])
		draw_colored_polygon(head, one[0])
		head.append(head[0])
		draw_polyline(head, one[0], 1.0, true)

## The same arrow lying on the sea floor.
func ground_arrow(from: Vector2, to: Vector2, color: Color, thin: float) -> void:
	var line := PackedVector2Array()
	for i in 9:
		var p := from.lerp(to, i / 8.0)
		line.append(project(Vector3(p.x, 0.16, p.y)))
	marks.append(Rect2(line[0], Vector2.ZERO).expand(line[-1]).grow(14))
	stroke(line, color, thin)

## What the walk costs, under its end. The way itself lies on the ground, see BoardLines.way().
func draw_walk() -> void:
	if view.routes.get(view.plan.to, []).is_empty(): return
	# Below the cell, whatever the distance of the camera, so that the arrow stays free.
	var end := project(view.ground(view.plan.to) + Vector3(0, 0.12, 0))
	var near := view.stage.camera.global_basis.z * Vector3(1, 0, 1)
	var foot := project(view.ground(view.plan.to) + near.normalized() * 0.95)
	var steps := view.selected.budget().x - after(view.selected).x
	if steps == 0: return
	var price: String = Words.count(steps, Words.BATTLE.steps) % steps
	var half := Vector2(Ui.wide(price, 26, "head") * 0.5 + 12, 20)
	var under := Vector2(end.x, foot.y + 18)
	var hidden := panels().any(func(panel): return panel.intersects(Rect2(under - half, half * 2.0)))
	Ui.tag(self, clear_spot(end, half) if hidden else under, price, 26, Ui.PAPER, Ui.INK)

## The middle of a label near `at` that hides as little as possible: below, above or beside.
func clear_spot(at: Vector2, half: Vector2) -> Vector2:
	var best := at
	var least := INF
	var taken := panels()
	for way: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]:
		for more in 4:
			var spot := at + way * (half + Vector2(72, 72) + Vector2.ONE * more * 36.0)
			var rect := Rect2(spot - half, half * 2.0)
			if not Rect2(Vector2.ZERO, size).grow(-8).encloses(rect): continue
			var cost := more * 40.0 + (0.0 if way == Vector2.DOWN else 25.0)
			for one in taken + marks:
				var both := rect.grow(4).intersection(one).size
				if both.x > 0.0 and both.y > 0.0: cost += 60.0 + minf(both.x, both.y) * 6.0
			if cost < least: least = cost; best = spot
	return best

## The attack waits for a yes: which button is which.
func draw_question() -> void:
	var target := project(view.ground(view.aim.at) + Vector3(0, 0.3, 0))
	if not Pad.on:
		Ui.tag(self, clear_spot(target, Vector2(Ui.wide(Words.BATTLE.aim, 24, "head") * 0.5 + 12, 19)), Words.BATTLE.aim, 24)
		return
	var direction := "dpad"
	if Pad.steam.native() and Pad.steam.button_origins(direction).is_empty() and not Pad.steam.button_origins("ls").is_empty():
		direction = "ls"
	draw_buttons(target, [[direction, Words.BATTLE.side], ["a", Words.BATTLE.yes], ["b", Words.BATTLE.no]])

## An attack in hand that reaches more of them: its button goes from one to the next. One that goes two ways first asks which.
func draw_choice() -> void:
	var all := []
	var two: bool = view.plan.get("t") == "attack" and view.battle.sides(view.selected, view.plan.weapon, view.plan.at).size() > 1
	if view.armed != "":
		var list := PadBoard.aims(view)
		var now := list.find(view.hover)
		if now < 0: return
		if list.size() > 1: all.append([{"base": "x", "claw": "y", "bang": "rt"}[view.armed], Words.BATTLE.other % [now + 1, list.size()]])
	if all.is_empty() and not two: return
	all.append(["a", Words.BATTLE.choose if two else Words.BATTLE.yes])
	if view.armed != "": all.append(["b", Words.BATTLE.no])
	draw_buttons(project(view.ground(view.hover) + Vector3(0, 0.3, 0)), all)

## What the buttons do just now, in one strip near `target`: [[button, words]].
func draw_buttons(target: Vector2, all: Array) -> void:
	var room := 12.0
	for one in all: room += Glyph.wide(one[0], 28) + 8.0 + Ui.wide(one[1], 24, "head") + 18.0
	var at := clear_spot(target, Vector2(room * 0.5, 22))
	var rect := Rect2((at - Vector2(room * 0.5, 22)).round(), Vector2(room, 44).round())
	draw_rect(rect, Ui.PANEL)
	var x := 12.0
	for one in all:
		var wide := Glyph.wide(one[0], 28)
		Glyph.draw(self, one[0], rect.position + Vector2(x + wide * 0.5, 22), 28)
		Ui.text(self, rect.position + Vector2(x + wide + 8, 31), one[1], 24, Ui.PAPER, "head")
		x += wide + 26.0 + Ui.wide(one[1], 24, "head")

func draw_preview() -> void:
	var facts := view.facts
	if facts.is_empty(): return
	var battle := view.battle
	var plan := view.plan
	if plan.get("t") == "move": draw_walk()
	# The crab offers two ways; the bright one is what a click will do.
	if plan.get("t") == "attack" and battle.sides(view.selected, plan.weapon, plan.at).size() > 1:
		for turn in 2:
			var from := Hex.to_world(plan.at)
			var way := Hex.to_world(Hex.DIRS[battle.shove_dir(view.selected, plan.at, turn, plan.weapon)])
			ground_arrow(from + way * 0.42, from + way * 1.12, Ui.GOLD if turn == plan.turn else Color("8f93a8"), 1.0 if turn == plan.turn else 0.75)
	for slide in facts.slides:
		if facts.gone.get(slide.id) == "fall" or plan.get("weapon") == "bang" or battle.sides(view.selected, plan.get("weapon", "base"), plan.get("at", Battle.NOWHERE)).size() < 2 or plan.get("t") != "attack":
			arc(project(view.ground(slide.from) + Vector3(0, 0.35, 0)), project(view.ground(slide.to) + Vector3(0, 0.15, 0)), BoardLines.CHALK)
	for drop in facts.drops:
		arc(project(view.ground(drop.from)), project(view.ground(drop.to)), BoardLines.CHALK, 26.0, 0.8)
	for deal in facts.trades:
		for way in [[deal.from, deal.to, 90.0], [deal.to, deal.from, 40.0]]: arc(project(view.ground(way[0]) + Vector3(0, 0.7, 0)), project(view.ground(way[1]) + Vector3(0, 0.7, 0)), Ui.GOLD, way[2], 0.8)
	for pull in facts.pulls:
		arc(project(view.ground(pull.from) + Vector3(0, 0.7, 0)), project(view.ground(pull.to) + Vector3(0, 0.9, 0)), Ui.GOLD, 80.0)
	for tear in facts.tears:
		var from := project(view.ground(tear.from) + Vector3(0, 0.75, 0))
		var to := project(view.ground(tear.to) + Vector3(0, 0.15, 0)) if tear.to != Battle.NOWHERE else from + Vector2(0, -60)
		if from.distance_to(to) < 40: to = from + Vector2(70, 10)
		arc(from, to, BoardLines.CHALK, 90.0, 0.7, false)
		porthole(to, 28, battle.kind_of(tear.module), Ui.RED if tear.lost else Ui.PAPER)
		if tear.lost: Ui.icon(self, "out", to, 24, Ui.RED)
	for snap in facts.snaps:
		var at := project(view.ground(snap.at) + Vector3(0, 1.3, 0))
		porthole(at, 28, battle.kind_of(snap.module), Ui.SIDES[battle.by_id(snap.id).team] if snap.has("id") else Ui.PAPER)
	var seen := {}
	for list in [facts.loss.keys(), facts.gone.keys(), facts.held]:
		for id in list:
			if seen.has(id): continue
			seen[id] = true
			var unit := battle.by_id(id)
			var at := project(view.ground(unit.pos) + Vector3(0, 1.75 if unit.is_charger() else 2.1 if unit.huge() else 1.35, 0)) - Vector2(0, 48)
			if facts.gone.has(id):
				var fall: bool = facts.gone[id] == "fall"
				if fall: at.y -= 34      # the arrow into the abyss stays free
				var word: String = Words.BATTLE.fall if fall else (Words.BATTLE.out if not unit.is_charger() else "−%d" % facts.loss.get(id, 0))
				marks.append(Ui.tag(self, at, word, 30, Ui.RED, Ui.PAPER, "fall" if fall else "out"))
			elif facts.loss.has(id):
				marks.append(Ui.tag(self, at, "−%d" % facts.loss[id], 34, Ui.RED))
			else: Ui.stamp(self, at, "brace")
	for entry in [["bubble", "bubble", -96], ["stuck", "stuck", -96], ["again", "charger", -48]]:
		for id in facts[entry[0]]:
			var trial := view.preview.by_id(id)
			var at := project(view.ground(trial.pos if entry[0] == "stuck" else battle.by_id(id).pos) + Vector3(0, 1.35, 0)) + Vector2(0, entry[2])
			if entry[0] == "again": Ui.tag(self, at, Words.BATTLE.again, 28, Ui.PANEL, Ui.PAPER, entry[1])
			else: Ui.stamp(self, at, entry[1], 44)
	for id in facts.brace:
		var at := project(view.ground(battle.by_id(id).pos) + Vector3(0, 1.35, 0)) - Vector2(0, 44)
		Ui.stamp(self, at, "brace")
	# Last, when it is known what must stay free.
	if not view.aim.is_empty(): draw_question()
	elif Pad.on: draw_choice()

## What the computer is just about to do.
func draw_intent() -> void:
	var node := view.node_of(view.intent.id)
	if node == null: return
	var from := project(node.position + Vector3(0, 0.8, 0))
	var to := project(view.ground(view.intent.at) + Vector3(0, 0.5, 0))
	arc(from, to, Ui.RED, 60.0)
	var how := view.battle.attack_of(view.battle.by_id(view.intent.id), view.intent.weapon)
	Ui.tag(self, from - Vector2(0, 92), Words.ATTACKS[how][0], 30, Ui.RED, Ui.PAPER, how)

const SIGN := 26.0          # the sign of the team in front of the lives

func draw_units() -> void:
	for unit in view.battle.units:
		var node := view.node_of(unit.id)
		var now: Dictionary = view.shown.get(unit.id, {})
		if node == null or now.is_empty() or not now.alive: continue
		var tall := 1.75 if unit.is_charger() else 2.05 if unit.huge() else 1.15
		if now.back != 0: tall += 0.22
		var at := project(node.position + Vector3(0, tall, 0)) - Vector2(0, 10)
		var hp: int = now.hp
		var after := hp
		if view.preview != null and not view.busy: after = maxi(0, view.preview.by_id(unit.id).hp)
		var color: Color = Ui.SIDES[unit.team]
		var w := 14.0
		var total := unit.max_hp * (w + 3.0) - 3.0
		var left := roundf(at.x - total * 0.5)
		var top := roundf(at.y - 4.0)
		# A charger behind the upper sign shows its lives under it.
		if unit.is_charger() and absf(at.x - size.x * 0.5) < 270.0: top = maxf(top, RIM + (56.0 if Words.goal(view.battle) == "" else 136.0))
		var chosen := unit == view.selected and not view.busy and not view.over
		marks.append(Rect2(left - 7 - SIGN, top - 7, total + 14 + SIGN, 22))
		marks.append(Rect2(project(node.position + Vector3(0, 0.3, 0)) - Vector2(48, 36), Vector2(96, 72)))
		if chosen: draw_rect(Rect2(left - 7 - SIGN, top - 7, total + 14 + SIGN, 22), Ui.PAPER)
		# Whose it is, for those who cannot tell the colours apart.
		var badge := Rect2(left - 4 - SIGN, top - 4 - (SIGN - 16) * 0.5, SIGN, SIGN)
		if chosen: draw_rect(badge.grow(3), Ui.PAPER)
		draw_rect(badge, Ui.PANEL)
		Ui.icon(self, Ui.MARKS[unit.team], badge.get_center().round(), SIGN * 0.36, color)
		draw_rect(Rect2(left - 4, top - 4, total + 8, 16), Ui.PANEL)
		Ui.pips(self, Vector2(left, top), hp, unit.max_hp, color, Color(Ui.PAPER, 0.18), w, 8, 3, hp - after, pulse())
		if now.braced: Ui.stamp(self, Vector2(left - 20 - SIGN, top + 4), "brace", 28)
		if now.stuck: Ui.stamp(self, Vector2(left + total + 18, top + 4), "stuck", 28)
		# What it is all about, for the first round only.
		if unit.is_charger() and view.battle.round_no == 1 and view.drill < 0 and unit.team != view.battle.side and not view.busy and not view.away() and view.aim.is_empty() and said_time <= 0.0 and not view.facts.get("loss", {}).has(unit.id):
			Ui.tag(self, Vector2(at.x, top - 26), Words.BATTLE.target, 24, Ui.RED, Ui.PAPER, "charger")

## What is about to be used up or lost blinks.
func pulse() -> Color: return Color(Ui.PAPER, 1.0 if Stage.calm else 0.75 + 0.25 * sin(time * 9.0))

func draw_pops() -> void:
	for pop in pops:
		var t: float = pop.age
		var at := project(pop.at) + Vector2(pop.side, 0)
		at.y = over_speech(at, pop.size) - 70.0 * (1.0 - pow(1.0 - minf(t * 1.6, 1.0), 3.0))
		var grow := 1.0 + 0.7 * exp(-t * 14.0)
		Ui.floating(self, at, pop.text, int(pop.size * grow), Color(pop.color, clampf((1.1 - t) * 3.0, 0, 1)))

## Where a number that is about to rise from here has to start so that no balloon covers it.
func over_speech(at: Vector2, high: float) -> float:
	for one in speeches:
		if not one.has("place"): continue
		var rect := Rect2(one.place - one.half, one.half * 2.0)
		if rect.grow_individual(90, high * 0.3, 90, 70 + high).has_point(at) and rect.position.y > RIM + 130: return rect.position.y + 60.0 - high * 0.2
	return at.y

func inside(at: Vector2, half: Vector2) -> Vector2:
	return at.clamp(half + Vector2(RIM + COLUMN * 0.6, RIM + 132), size - half - Vector2(RIM + COLUMN * 0.6, RIM))

func draw_comics() -> void:
	for one in comics:
		var look: Array = DRAWINGS[one.shape]
		var picture: Texture2D = look[0]
		var area := Vector2(look[1], look[1] * picture.get_height() / picture.get_width())
		var t: float = one.age
		var grow := 1.0 - 0.75 * exp(-t * 18.0) * (0.0 if Stage.calm else cos(t * 26.0))
		var fade := clampf((one.length - t) * 7.0, 0.0, 1.0)
		draw_set_transform(inside(project(one.at) - Vector2(0, area.y * 0.28), area * 0.5), one.tilt, Vector2.ONE * grow)
		draw_texture_rect(picture, Rect2(-area * 0.5, area), false, Color(1, 1, 1, fade))
		var fit := Chip.fit(one.word, 84, area.x * look[3], "title")
		var middle: Vector2 = area * (look[2] - Vector2.ONE * 0.5)
		Ui.text(self, middle + Vector2(-area.x * 0.5, fit * 0.36), one.word, fit, Color(look[4], fade), "title", HORIZONTAL_ALIGNMENT_CENTER, area.x)
	for one in speeches:
		if is_instance_valid(one.who): one.at = one.who.position
		var t: float = one.age
		var fade := clampf((one.length - t) * 6.0, 0.0, 1.0)
		var grow := 1.0 - exp(-t * 16.0) * (0.0 if Stage.calm else cos(t * 20.0))
		var line: String = one.line
		var words: Vector2 = one.area
		var half := (Vector2(maxf(150.0, words.x * 1.32 + 30.0), maxf(86.0, words.y * 1.56 + 28.0)) if one.line != "" else Vector2(210, 110)) * 0.5
		var known := is_instance_valid(one.who) and one.who is Toy
		var heart: Vector3 = one.at + (one.who.middle if known else Vector3(0, one.high * 0.45, 0))
		var face := project(heart)
		var room := face.distance_to(project(heart + view.stage.camera.global_basis.x * (one.who.reach * 0.8 if known else one.high * 0.4)))
		var top := maxf(room, face.y - project(one.at + Vector3(0, one.high, 0)).y)
		if is_instance_valid(one.who) and one.who is BorgActor: top += 24.0      # above the bar with its health
		# It stays on its side of the speaker as long as the speaker stays and no message lands on it.
		if not one.has("off") or face.distance_to(one.face) > 40.0 or Chat.taken != one.talk:
			one.talk = Chat.taken.duplicate()
			one.off = beside(face, room, top, half) - face
			one.face = face
			one.half = half
		var place: Vector2 = face + one.off
		if not one.has("place"): one.place = place
		one.place = one.place.lerp(place, 1.0 - exp(-get_process_delta_time() * 12.0))
		var way: Vector2 = (one.place - face).normalized()
		var far: float = face.distance_to(one.place) - 1.0 / (way / half).length()
		var stop := lerpf(room, top, maxf(0.0, -way.y)) * 0.9
		var tip := face + way * clampf(stop, far - 60.0, maxf(far - 14.0, far - 60.0))
		draw_set_transform(tip, 0.0, Vector2.ONE * maxf(grow, 0.01))
		var middle: Vector2 = one.place - tip
		balloon(self, BALLOON if one.line != "" else SWEARING, middle, half, Vector2.ZERO, fade)
		if one.line == "": continue
		# In the oval, the middle between the tops of the first capitals and the last baseline.
		var letters := Ui.font("bold")
		var tall := letters.get_height(26)
		var baseline := middle.y - (roundf(words.y / tall) - 1.0) * tall * 0.5 + 26 * CAPITAL * 0.5
		draw_multiline_string(letters, Vector2(middle.x - words.x * 0.5, baseline), line, HORIZONTAL_ALIGNMENT_CENTER, words.x, 26, -1, Color(Ui.INK, fade), BREAKS)
	draw_set_transform(Vector2.ZERO)

# --- frame -------------------------------------------------------------------

func draw_status() -> void:
	var battle := view.battle
	var rect := Rect2(roundf(size.x * 0.5) - 224, RIM, 448, 56)
	Ui.plate(self, rect, Color(Ui.PANEL, 0.96), Color(0, 0, 0, 0), false)
	if view.drill >= 0:
		Ui.text(self, rect.position + Vector2(0, 38), Words.DRILL.status % [view.drill + 1, Drills.many()], 30, Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
		Ui.gauge(self, Rect2(rect.position + Vector2(0, 52), Vector2(rect.size.x, 4)), view.drill + 1, Drills.many(), Ui.PAPER, Color(Ui.PAPER, 0.16), 2.0)
		return
	Ui.text(self, rect.position + Vector2(0, 38), Words.BATTLE.round % [battle.round_no, battle.rounds], 30, Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	Ui.gauge(self, Rect2(rect.position + Vector2(0, 52), Vector2(rect.size.x, 4)), battle.round_no, battle.rounds, Ui.PAPER, Color(Ui.PAPER, 0.16), 2.0)
	var goal := Words.goal(battle)
	if goal != "":
		var room := Ui.wide(goal, 24) + 32.0
		draw_rect(Rect2(roundf(size.x * 0.5 - room * 0.5), rect.end.y, room, 36), Color(Ui.PANEL, 0.96))
		Ui.text(self, Vector2(roundf(size.x * 0.5 - room * 0.5) + 16, rect.end.y + 26), goal, 24, Ui.PAPER)
	for who in battle.teams:
		var from := 32.0 + who / 2 * 48.0
		Ui.icon(self, Ui.MARKS[who], rect.position + Vector2(from if who % 2 == 0 else rect.size.x - from, 26), 17, Color(Ui.SIDES[who], 0.25 if battle.beaten(who) else 1.0))
		if battle.goal in ["score", "hill"]:
			var mine: int = points[who]
			Ui.text(self, rect.position + Vector2(64 if who == 0 else rect.size.x - 64 - 80, 41), str(mine), 40, Ui.SIDES[who], "head", HORIZONTAL_ALIGNMENT_LEFT if who == 0 else HORIZONTAL_ALIGNMENT_RIGHT, 80)
			continue
		var index := 0
		for unit in battle.units:
			if unit.team != who or not unit.is_charger(): continue
			var x := 80.0 + index * 34.0
			Ui.icon(self, "charger", rect.position + Vector2(x if who == 0 else rect.size.x - x, 26), 15, Color(Ui.SIDES[who], 1.0 if view.shown[unit.id].alive else 0.2))
			index += 1

func clock_rect() -> Rect2: return Rect2(roundf(size.x * 0.5) + 224 + GAP, RIM, 112, 56)

## How long this turn may still take, beside the upper sign. Only near the end, and red when it is about to run out.
func draw_clock() -> void:
	if not view.clock_shown(): return
	var rect := clock_rect()
	var hurry := view.left <= BattleView.TICKS
	Ui.plate(self, rect, Ui.RED.darkened(0.35) if hurry else Color(Ui.PANEL, 0.96), Color(0, 0, 0, 0), false)
	Ui.text(self, rect.position + Vector2(0, 39), BattleView.clock_words(view.left), 36, Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
	draw_rect(Rect2(rect.position + Vector2(0, 52), Vector2(rect.size.x * clampf(view.left / BattleView.NEAR, 0.0, 1.0), 4)), Ui.PAPER if hurry else Ui.SIDES[view.battle.side])

func legend_on() -> bool: return view.drill < 0 and not Pad.on and Rect2(roundf(size.x * 0.5) - 224, RIM, 448, 56).has_point(Ui.mouse(self))

## What the marks on the upper sign mean, while the mouse is on it.
func draw_legend() -> void:
	var battle := view.battle
	if not legend_on(): return
	var sign := Rect2(roundf(size.x * 0.5) - 224, RIM, 448, 56)
	var lines: Array[String] = []
	lines.append(Words.LEGEND.rounds % (battle.rounds - battle.round_no) if battle.round_no < battle.rounds else Words.LEGEND.last)
	if battle.goal in ["score", "hill"]: lines.append(Words.LEGEND.score % battle.target)
	elif battle.units.any(func(u): return u.is_charger()): lines.append(Words.LEGEND.chargers)
	var tall := 24.0 + battle.teams * 36.0
	for line in lines: tall += Ui.font().get_multiline_string_size(Ui.tie(line), HORIZONTAL_ALIGNMENT_LEFT, 416, 24).y + 8
	var rect := Rect2(sign.position.x, sign.end.y + GAP + (36.0 if Words.goal(battle) != "" else 0.0), 448, tall)
	Ui.plate(self, rect, Color(Ui.PANEL, 0.97), Color(0, 0, 0, 0), false)
	var y := rect.position.y + 34
	for who in battle.teams:
		Ui.icon(self, Ui.MARKS[who], Vector2(rect.position.x + 32, y - 9), 13, Ui.SIDES[who])
		Ui.text(self, Vector2(rect.position.x + 56, y), Words.SIDES[Ui.flags[who]], 26, Ui.SIDES[who], "head")
		y += 36
	for line in lines: y += Ui.block(self, Vector2(rect.position.x + 16, y), line, 416, 24, Ui.PAPER) + 8

## Before the turn ends: who could still do something. Whoever can strike comes first.
func draw_able() -> void:
	if view.drill >= 0 or view.busy or view.away() or not (sure > 0.0 or holding > 0.0 or (end_chip.visible and end_chip.is_hovered())): return
	var able := view.still_able()
	var lines := []
	for k in 2: if not able[k].is_empty(): lines.append(Words.BATTLE[["can_hit", "can_walk"][k]] % ", ".join(able[k].map(func(u): return Words.NAMES[u.kind])))
	if lines.is_empty(): return
	var tall := 24.0
	for line in lines: tall += Ui.font("bold").get_multiline_string_size(Ui.tie(line), HORIZONTAL_ALIGNMENT_LEFT, COLUMN - 32, 24).y + 4
	var below := coach_rect().position.y if coach >= 0 else size.y - RIM - BUTTON
	var rect := Rect2(size.x - RIM - COLUMN, below - GAP - tall, COLUMN, tall)
	# With many cards above there is only room beside.
	if rect.position.y < columns[1]: rect.position = Vector2(rect.position.x - COLUMN - GAP, size.y - RIM - tall)
	notes.append(rect)
	Ui.plate(self, rect, Ui.PAPER, Color(0, 0, 0, 0), false)
	var y := rect.position.y + 34
	for line in lines: y += Ui.block(self, Vector2(rect.position.x + 16, y), line, COLUMN - 32, 24, Ui.INK, "bold") + 4

## What everybody could do at the start of the turn; the length of the bars.
func count_points() -> void:
	var battle := view.battle
	var turn := battle.round_no * 4 + battle.side
	if turn != full_turn:
		full_turn = turn
		full.clear()
	for unit in battle.team(battle.side):
		var now := unit.budget()
		var most: Vector2i = full.get(unit.id, Vector2i.ZERO)
		full[unit.id] = Vector2i(maxi(most.x, now.x), maxi(most.y, now.y))

## Steps and attacks this one will have after the planned action.
func after(unit: Borg) -> Vector2i:
	var now := unit.budget()
	if view.busy or view.over or unit.team != view.battle.side: return now
	if view.preview != null and view.preview.side == view.battle.side and not view.facts.has("end_turn"):
		var then: Vector2i = view.preview.by_id(unit.id).budget()
		return Vector2i(mini(now.x, then.x), mini(now.y, then.y))
	if unit != view.selected: return now
	# An attack that is chosen but not aimed yet. The last one takes the steps too.
	var hit := now - Vector2i(0, 1) if now.y > 1 or view.battle.wears(unit, "propeller") else Vector2i.ZERO
	# Changing places costs nothing.
	if bang_chip.visible and not bang_chip.disabled and (bang_chip.is_hovered() or view.armed == "bang"): return now if view.battle.attack_of(unit, "bang") == "trade" else hit
	for index in 2:
		if not tiles[index].disabled and (tiles[index].is_hovered() or view.armed == ["base", "claw"][index]): return hit
	return now

## How many points the planned action takes from this one.
func cost(unit: Borg) -> int:
	var left := after(unit)
	return unit.points() - left.x - left.y

## Steps as short pieces, attacks as long ones in the colour of the crew.
func draw_budget(rect: Rect2, unit: Borg, fade := 1.0, lit := false) -> void:
	var most: Vector2i = full.get(unit.id, Vector2i.ZERO)
	if most == Vector2i.ZERO: return
	const APART := 3.0
	var piece := (rect.size.x + APART - (APART * 2.0 if most.x > 0 else 0.0)) / (most.x + most.y * 2.0)
	var now := unit.budget()
	var left := after(unit)
	var x := rect.position.x
	for part in 2:
		for index in most[part]:
			var wide := piece * (part + 1)
			var tone: Color = [Color(Ui.INK, 0.6), Ui.INK][part] if lit else [Ui.QUIET, Ui.SIDES[unit.team]][part]
			draw_rect(Rect2(roundf(x), rect.position.y, roundf(wide - APART), rect.size.y),
				Color(Ui.INK if lit else Ui.PAPER, 0.22 if lit else 0.16) if index >= now[part] else (pulse() if index >= left[part] else Color(tone, tone.a * fade)))
			x += wide
		if part == 0 and most.x > 0: x += APART * 2.0

## A card slid out of its column, with a point that shows where its creature is: on the board.
func pointed(rect: Rect2, slid: float, who: int) -> PackedVector2Array:
	var reach := REACH * slid
	var tip := rect.size.y * 0.5 * Ui.CUT.y / Ui.CUT.x * slid      # the angle of a cell
	if who % 2 == 0: return PackedVector2Array([rect.position, Vector2(rect.end.x + reach, rect.position.y), Vector2(rect.end.x + reach + tip, rect.get_center().y), rect.end + Vector2(reach, 0), Vector2(rect.position.x, rect.end.y)])
	return PackedVector2Array([rect.position - Vector2(reach, 0), Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x - reach, rect.end.y), Vector2(rect.position.x - reach - tip, rect.get_center().y)])

## The face in its square; whoever acts leans out of it over the upper edge.
func portrait(kind: String, rect: Rect2, who: int, fade: float, slid: float) -> void:
	if slid <= 0.0:
		Ui.badge(self, kind, rect, who, fade)
		return
	draw_rect(rect, Color(Ui.SIDES[who].lerp(Ui.INK, 0.80), 1.0))
	var side := rect.size.x * (1.0 + 0.24 * slid)
	Ui.face(self, kind, Rect2(rect.get_center().x - side * 0.5, rect.end.y - side, side, side), who)

## A new one is on: a short signal runs from the card to its creature, so that the eye finds it. Then nothing stays.
func draw_call() -> void:
	if call_time <= 0.0: return
	var unit := acting()
	var node := view.node_of(unit.id) if unit != null else null
	if node == null: return
	for card in cards:
		if card[1] != unit: continue
		var rect: Rect2 = card[0]
		var left := unit.team % 2 == 0
		var from := Vector2(rect.end.x + REACH + 20 if left else rect.position.x - REACH - 20, rect.get_center().y)
		var to := project(node.position + Vector3(0, 0.6, 0))
		var mid := Vector2(lerpf(from.x, to.x, 0.6), from.y)
		var t := 1.0 - call_time / CALL
		var line := PackedVector2Array()
		for i in 13:
			var k := clampf(t * 1.35 - 0.35 + 0.35 * i / 12.0, 0.0, 1.0)
			line.append(from.lerp(mid, k).lerp(mid.lerp(to, k), k))
		draw_polyline(line, Ui.INK, 13.0, true)
		draw_polyline(line, Ui.SIDES[unit.team], 6.0, true)

## Whom the bumpers lead to, right on their cards.
func draw_bumpers() -> void:
	if view.busy or view.selected == null or not view.aim.is_empty(): return
	var team := view.battle.team(view.battle.side)
	if team.size() < 2: return
	for way in [-1, 1] if view.beside(-1) != view.beside(1) else [1]:
		for card in cards: if card[1] == view.beside(way): Glyph.draw(self, "lb" if way < 0 else "rb", card[0].position + Vector2(4 + Glyph.wide("lb", 24) * 0.5, CARD - 15), 24)

## Says for a while what an attack does, also when it cannot be used now.
func ask(weapon: String) -> void:
	asked = weapon
	asked_time = 3.0

func about(weapon: String) -> bool: return Pad.on and (view.armed == weapon or (view.armed == "" and asked == weapon and asked_time > 0.0))

## Returns where the next thing in the column may start.
func draw_side(who: int, x: float, y: float) -> float:
	var tone: Color = Ui.SIDES[who]
	var playing := view.battle.side == who
	for unit in view.battle.units:
		# Whoever is still on the way down has no card yet.
		if unit.team != who or unit.is_charger() or not view.shown.has(unit.id): continue
		if not view.shown[unit.id].alive and view.battle.units.size() > 9: continue
		var rect := Rect2(x, y, COLUMN, CARD + (POCKET if pockets else 0.0))
		cards.append([rect, unit])
		y += rect.size.y + GAP
		var now: Dictionary = view.shown[unit.id]
		var slid: float = out.get(unit.id, 0.0)
		var on := slid > 0.5
		var over: bool = playing and now.alive and rect.has_point(Ui.mouse(self))
		var fade := 0.35 if not now.alive else (0.5 if unit.acted and playing and not on else 1.0)
		# Everything on a lit card is dark, as on any other surface that says "this one".
		var ink := Ui.INK if on else Ui.PAPER
		var faint := Color(Ui.INK, 0.25) if on else Color(Ui.PAPER, 0.18)
		var back := Color(Ui.RAISED if over else Ui.PANEL, 0.96).lerp(tone, slid)
		if slid > 0.0: draw_colored_polygon(pointed(rect, slid, who), back)
		else: Ui.plate(self, rect, back, Color(0, 0, 0, 0), false)
		portrait(unit.look(), Rect2(rect.position, Vector2(CARD, CARD)), who, fade, slid)
		var name: String = Words.BATTLE.boss if unit.boss else Words.NAMES[unit.kind]
		Ui.text(self, rect.position + Vector2(104, 34), name, Chip.fit(name, 30, COLUMN - 112, "head"), Color(ink if on or not playing else tone, fade), "head")
		if not now.alive:
			Ui.text(self, rect.position + Vector2(104, 68), Words.BATTLE.out, 24, Ui.QUIET)
			continue
		Ui.gauge(self, Rect2(rect.position + Vector2(104, 50), Vector2(112, 10)), now.hp, unit.max_hp, Color(ink if on else tone, fade), faint, 3.0)
		if playing: draw_budget(Rect2(rect.position + Vector2(104, 67), Vector2(112, 8)), unit, fade, on)
		var spot := rect.position + Vector2(COLUMN - 8 - 2 * 40 - GAP, 42)
		for slot in ["claw", "back"]:
			if on: draw_rect(Rect2(spot, Vector2(40, 40)), Color(Ui.INK, 0.28))
			Ui.slot(self, view.battle.kind_of(now[slot]) if now[slot] != 0 else "", Rect2(spot, Vector2(40, 40)), fade)
			spot.x += 40 + GAP
		# What waits in the pocket.
		if not pockets: continue
		Ui.text(self, rect.position + Vector2(104, CARD + 23), Words.BATTLE.belt if not unit.belt.is_empty() else Words.BATTLE.no_belt, 24, Color(Ui.INK if on else Ui.QUIET, fade))
		for index in unit.belt.size():
			Ui.slot(self, view.battle.kind_of(unit.belt[index]), Rect2(rect.position + Vector2(COLUMN - 8 - 36 - index * 40, CARD - 1), Vector2(36, 36)), fade)
	# How angry they are; whoever plays has it on the button.
	if view.battle.fury_full == 0 or (playing and bang_chip.visible): return y
	var strip := Rect2(x, y, COLUMN, 36)
	var full_up: bool = rage[who] >= view.battle.fury_full
	Ui.plate(self, strip, Color(Ui.PANEL, 0.96), Color(0, 0, 0, 0), false)
	Ui.icon(self, "bang", strip.position + Vector2(24, 18), 13, pulse() if full_up else Color(tone, 0.8))
	Ui.gauge(self, Rect2(strip.position + Vector2(48, 13), Vector2(COLUMN - 64, 10)), rage[who], view.battle.fury_full, pulse() if full_up and rage_time > 0.0 else tone, Color(Ui.PAPER, 0.18), 4.0)
	return strip.end.y + GAP

## What the chosen one can still do this turn, and what the planned action takes of it. Nobody can lend points to a friend, so there is no sum.
func draw_points() -> void:
	var battle := view.battle
	if view.guided: return
	if view.away():
		var friend := view.remote() and not view.brained()
		var head: String = Words.NET.plays if friend else Words.BATTLE.thinks
		var line: String = Words.NET.plays_sub if friend else Words.BATTLE.plans
		if friend and view.missing.has(battle.side):
			head = Words.NET.awaited
			line = Words.NET.awaited_sub if view.missing[battle.side] == 0 else Words.NET.awaited_for % maxi(0, ceili((view.missing[battle.side] - Time.get_ticks_msec()) * 0.001))
		var sign_rect := Rect2(RIM, size.y - RIM - 88, COLUMN, 88)
		Ui.plate(self, sign_rect, Color(Ui.PANEL, 0.96), Color(0, 0, 0, 0), false)
		Ui.icon(self, Ui.MARKS[battle.side], sign_rect.position + Vector2(44, 44), 22, Ui.SIDES[battle.side])
		Ui.text(self, sign_rect.position + Vector2(88, 40), head, Chip.fit(head, 30, COLUMN - 100, "head"), Ui.SIDES[battle.side], "head")
		Ui.text(self, sign_rect.position + Vector2(88, 70), line, Chip.fit(line, 24, COLUMN - 100, "body"), Ui.PAPER if head == Words.NET.awaited else Color(Ui.QUIET, 0.6 + 0.4 * sin(time * 5.0)))
		return
	var rect := Rect2(RIM, size.y - RIM - TILE - GAP - 112 - (METER + GAP if battle.fury_full > 0 else 0.0), COLUMN, 112)
	Ui.plate(self, rect, Color(Ui.PANEL, 0.96), Color(0, 0, 0, 0), false)
	var unit: Borg = view.selected if view.selected != null else view.battle.team(battle.side).front()
	if unit == null: return
	var takes := cost(unit)
	# What there is, and beside it what the action leaves of it: a planned one must not look like a done one.
	var now := unit.points()
	var tone: Color = Ui.SIDES[battle.side]
	var left := str(now)
	Ui.text(self, rect.position + Vector2(16, 66), left, 68, Ui.PAPER, "name")
	var x := 16.0 + Ui.wide(left, 68, "name") + 14.0
	var name: String = Words.BATTLE.boss if unit.boss else Words.NAMES[unit.kind]
	Ui.text(self, rect.position + Vector2(x, 38), name, Chip.fit(name, 30, COLUMN - 16 - x, "head"), tone, "head")
	if takes == 0: Ui.text(self, rect.position + Vector2(x, 66), Words.count(now, Words.BATTLE.points), 24, Ui.QUIET, "bold")
	else:
		var rest: String = Words.count(now - takes, Words.BATTLE.rest) % (now - takes)
		draw_rect(Rect2(rect.position + Vector2(x, 45), Vector2(Ui.wide(rest, 26, "head") + 20, 31)), Ui.PAPER)
		Ui.text(self, rect.position + Vector2(x + 10, 70), rest, 26, Ui.INK, "head")
	draw_budget(Rect2(rect.position + Vector2(16, 82), Vector2(COLUMN - 32, 14)), unit)
	# The price in words. An attack takes the steps too, and that has to be said before it is done.
	var had := unit.budget()
	var kept := after(unit)
	if takes == 0: return
	var hits := had.y > kept.y
	var line: String = Words.count(had.y - kept.y, Words.BATTLE.hits) % (had.y - kept.y) if hits else Words.count(takes, Words.BATTLE.steps) % takes
	if hits and had.x > kept.x: line += " · " + Words.count(had.x - kept.x, Words.BATTLE.wasted) % (had.x - kept.x)
	var strip := Rect2(rect.position - Vector2(0, 40), Vector2(COLUMN, 40))
	draw_rect(strip, Ui.PAPER)
	Ui.text(self, strip.position + Vector2(16, 28), line, Chip.fit(line, 24, COLUMN - 32), Ui.INK, "bold")

func draw_info() -> void:
	var title := ""
	var lines: Array[String] = []
	var tint := Ui.PAPER
	var battle := view.battle
	explains = false
	for index in 2:
		if tiles[index].visible and (tiles[index].is_hovered() or about(["base", "claw"][index])) and view.selected != null:
			var how := battle.attack_of(view.selected, ["base", "claw"][index])
			title = Words.ATTACKS[how][0] if how != "" else Words.NO_CLAW[0]
			lines = [Words.ATTACKS[how][1] if how != "" else Words.NO_CLAW[1]]
			if how != "":
				if Defs.ATTACKS[how].damage > 0: lines.append(Words.BATTLE.strength_note)
				lines.append(Ui.about(Words.TIP, Words.TIPS[how]))
	if bang_chip.visible and (bang_chip.is_hovered() or about("bang")) and view.selected != null:
		title = "%s: %s" % [Words.BANG.name, bang_chip.caption]
		# Until it is ready, how to get it matters more than what to do with it.
		lines = [Words.ATTACKS[bang_chip.icon_name][1], Ui.about(Words.TIP, Words.TIPS[bang_chip.icon_name]) if view.battle.furious(view.battle.side) else Words.BANG.about]
		if Defs.ATTACKS[bang_chip.icon_name].damage > 0: lines.append(Words.BATTLE.strength_note)
	var card := on_card() if view.watched.size() == 1 else null
	if title == "" and view.watched.size() > 1:
		title = Words.BATTLE.threats[0]
		lines = [Ui.lead(Words.BATTLE.threats[1])]
		tint = Ui.PAPER
	elif title == "" and card != null:
		title = Words.NAMES[card.kind]
		tint = Ui.SIDES[card.team]
		lines = [Ui.lead(Words.BATTLE.threat)]
	if title == "" and battle.cells.has(view.hover) and not view.busy:
		var unit := battle.at(view.hover)
		var cell: Dictionary = battle.cells[view.hover]
		if unit != null:
			title = Words.NAMES[unit.kind]
			tint = Ui.SIDES[unit.team]
			if unit.is_charger(): lines = [Words.CHARGER]
			else:
				lines = [Ui.about.callv(Words.ATTACKS[Defs.borg(unit.kind).attack])]
				if battle.furious(unit.team): lines.append(Ui.about(Words.BANG.name, Words.ATTACKS[Defs.borg(unit.kind).bang][1]))
				elif Words.TRAITS.has(unit.kind): lines.append(Words.TRAITS[unit.kind])
				for number in [unit.claw, unit.back]:
					if number != 0: lines.append(Ui.about(Words.SHORT[battle.kind_of(number)], Words.MODULES[battle.kind_of(number)]))
				if unit.bubbled: lines.append(Ui.lead(Words.STATES.bubbled))
				if view.shown[unit.id].stuck: lines.append(Ui.lead(Words.STATES.stuck))
				if unit.id in view.watched and (told < OFTEN or telling > 0.0):
					lines.append(Ui.lead(Words.BATTLE.threat))
					explains = true
		elif cell.get("vent", false) or cell.get("anemone", false) or cell.get("hole", false):
			var what := "vent" if cell.get("vent", false) else ("anemone" if cell.get("anemone", false) else "hole")
			title = Words.GROUND[what][0]; lines = [Words.GROUND[what][1]]
		elif view.hover in battle.exits: title = Words.GROUND.exit[0]; lines = [Words.GROUND.exit[1]]
		elif battle.boiling(view.hover) and not battle.loose.has(view.hover): title = Words.GROUND.boil[0]; lines = [Words.GROUND.boil[1]]; tint = Ui.RED
		elif battle.crate.get("at", Battle.NOWHERE) == view.hover: 
			var inside := battle.kind_of(battle.crate.module)
			title = "%s: %s" % [Words.GROUND.crate[0], Words.SHORT[inside]]
			lines = [Words.GROUND.crate[1], Words.MODULES[inside]]
		elif battle.loose.has(view.hover):
			title = Words.NAMES[battle.kind_of(battle.loose[view.hover])]
			lines = [Words.MODULES[battle.kind_of(battle.loose[view.hover])]]
			tint = Ui.GOLD
		elif cell.flow >= 0: title = Words.GROUND.flow[0]; lines = [Words.GROUND.flow[1]]
		elif cell.t != "sand": title = Words.GROUND[cell.t][0]; lines = [Words.GROUND[cell.t][1]]
		elif view.hover in battle.hill: title = Words.GROUND.hill[0]; lines = [Words.GROUND.hill[1]]
		elif battle.next_boil() > 0 and Hex.distance(view.hover, Vector2i.ZERO) > battle.next_boil(): title = Words.GROUND.soon[0]; lines = [Words.GROUND.soon[1]]; tint = Ui.RED
	if title == "": return
	var rect := note_place(lines)
	# The explanation is not worth hiding anybody; it is also on the card of the rival.
	if explains and hidden_by(rect) >= 10.0:
		explains = false
		lines.pop_back()
		rect = note_place(lines)
	place_of_note = rect
	notes.append(rect)
	Ui.plate(self, rect, Color(Ui.PANEL, 0.96), Color(0, 0, 0, 0), false)
	Ui.text(self, rect.position + Vector2(16, 40), title, Chip.fit(title, 30, rect.size.x - 32, "head"), tint, "head")
	var y := rect.position.y + 72
	for line in lines: y += Ui.block(self, Vector2(rect.position.x + 16, y), line, rect.size.x - 32, note_size, Ui.PAPER) + 8

var place_of_note := Rect2()
var note_size := 24

## Between the cards and the points, or under the cards on the right. What is too long for a column grows to the side.
## Of these places the one that hides the fewest crustaceans and cells; it does not jump for a small gain.
func note_place(lines: Array[String]) -> Rect2:
	var foot := size.y - RIM - TILE - GAP * 2 - 112 - (METER + GAP if view.battle.fury_full > 0 else 0.0) - 40
	var floor_right := coach_rect().position.y if coach >= 0 else size.y - RIM - BUTTON - 140.0
	var best := Rect2()
	var least := INF
	# Big letters may take so much room that only smaller ones leave the board free.
	for points in [24, 22, 20] if large else [24]:
		for right in [false, true]:
			var top: float = columns[1] + GAP if right else card_end + GAP
			var room: float = (floor_right if right else foot) - top
			var wide := COLUMN
			var height := tall_of(lines, wide, points)
			while height > room and wide < COLUMN * 2.0:
				wide += 40.0
				height = tall_of(lines, wide, points)
			var rect := Rect2(Vector2(size.x - RIM - wide if right else RIM, top), Vector2(wide, height))
			var cost := hidden_by(rect) + maxf(0.0, height - room) * 10.0 + (0.5 if right else 0.0)
			if rect.is_equal_approx(place_of_note): cost -= 4.0
			if cost < least:
				least = cost
				best = rect
				note_size = points
		if least < 10.0: break
	return best

func hidden_by(rect: Rect2) -> float:
	var sum := 0.0
	for unit in view.battle.units: if unit.alive and rect.grow(48).has_point(project(view.ground(unit.pos) + Vector3(0, 0.4, 0))): sum += 10.0
	for cell in view.battle.cells: if view.battle.ground(cell) != "rock" and rect.has_point(project(view.ground(cell))): sum += 1.0
	return sum

func tall_of(lines: Array[String], wide: float, points := 24) -> float:
	var tall := 64.0
	for line in lines: tall += Ui.tall(line, wide - 32, points) + 8
	return tall

func draw_computer() -> void:
	if said_time <= 0.0 or banner_time > 0.0 or legend_on(): return
	var t := 4.2 - said_time
	var alpha := smoothstep(0.0, 0.15, t) * smoothstep(0.0, 0.4, said_time)
	var line := said.substr(0, int(t * 60.0))      # types itself out
	var font_size := 44 if said_loud else 26
	var wide := roundf(Ui.wide(said, font_size, "head") + 64.0)
	var rect := Rect2(roundf(size.x * 0.5 - wide * 0.5), RIM + 56 + GAP + (36.0 if Words.goal(view.battle) != "" else 0.0), wide, font_size + 22)
	draw_rect(rect, Color(Ui.PAPER if said_loud else Ui.PANEL, 0.92 * alpha))
	var ink := Ui.INK if said_loud else Ui.GOOD
	draw_rect(Rect2(rect.position + Vector2(18, rect.size.y * 0.5 - 6), Vector2(12, 12)), Color(ink, alpha * (0.5 + 0.5 * sin(time * 9.0))))
	Ui.text(self, rect.position + Vector2(44, rect.size.y * 0.5 + font_size * 0.36), line, font_size, Color(ink, alpha), "head")

func draw_banner() -> void:
	if banner_time > 0.0:
		var t := 1.0 - banner_time / banner_length
		var open := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.72, 1.0, t))
		var y := roundf(size.y * 0.27)
		draw_rect(Rect2(0, y - 64 * open, size.x, 128 * open), Color(Ui.PANEL, 0.92 * open))
		var who: int = Ui.SIDES.find(banner_color)
		var lead := 0.0 if who < 0 else 124.0
		var from := roundf((size.x - lead - Ui.wide(banner_text, 92, "title")) * 0.5)
		if who >= 0: Ui.icon(self, Ui.MARKS[who], Vector2(from + 48, y), 40, Color(banner_color, open))
		Ui.text(self, Vector2(from + lead, y + 33), banner_text, 92, Color(banner_color, open), "title")
	if chain_time > 0.0:
		var t := 1.5 - chain_time
		var grow := 1.0 + 0.5 * exp(-t * 12.0)
		Ui.floating(self, Vector2(size.x * 0.5, size.y * 0.29), Words.BATTLE.chain % chain_count, int((60 + mini(chain_count, 9) * 9) * grow), Color(Ui.GOLD, clampf(chain_time * 2.5, 0, 1)), "title")

# --- lessons -------------------------------------------------------------------

func teach(list: Array) -> void:
	lessons = list
	if list.is_empty(): return
	coach = 0
	lesson_turn = view.battle.round_no * 4 + view.battle.side
	next_chip = Chip.new(Words.NEXT, Vector2.ZERO, Vector2(104, 48), "quiet")
	next_chip.font_size = 26
	next_chip.pad = "lt"
	next_chip.pressed.connect(advance)
	skip_chip = Chip.new(Words.SKIP, Vector2.ZERO, Vector2(120, 48), "link")
	skip_chip.font_size = 24
	skip_chip.hug()
	skip_chip.pressed.connect(func(): coach = lessons.size() - 1; advance())
	add_child(next_chip)
	add_child(skip_chip)

func advance() -> void:
	coach += 1
	if coach < lessons.size(): return
	coach = -1
	next_chip.queue_free()
	skip_chip.queue_free()
	taught.emit()

## Doing the thing moves the lesson on; so does the button.
func watch_lesson() -> void:
	if coach < 0: return
	var here := not view.busy and not view.over
	var rect := coach_rect()
	next_chip.visible = here
	skip_chip.visible = here and not Pad.on and coach < lessons.size() - 1
	next_chip.caption = Words.GOT_IT if coach == lessons.size() - 1 else Words.NEXT
	var room := COLUMN - 48.0
	if skip_chip.visible:
		# Reserve the next button's minimum width and an explicit gap,
		# even when the translated skip label needs more space.
		skip_chip.size.x = minf(Ui.wide(skip_chip.caption, skip_chip.font_size, "head") + 56.0, room - 16.0 - next_chip.custom_minimum_size.x)
		next_chip.size.x = room - 16.0 - skip_chip.size.x
	else:
		next_chip.size.x = minf(room, maxf(128.0, Ui.wide(next_chip.caption, next_chip.font_size, "head") + next_chip.lead() + 24.0))
	next_chip.position = rect.end - Vector2(24 + next_chip.size.x, 24 + 48)
	skip_chip.position = Vector2(rect.position.x + 24, rect.end.y - 24 - 48)
	if view.battle.round_no * 4 + view.battle.side != lesson_turn:
		# The other player learns the rest, not the same thing again.
		if lessons[coach][2] == "turn" or view.battle.round_no > 1:
			coach = lessons.size() - 1
			advance()
			return
		lesson_turn = view.battle.round_no * 4 + view.battle.side
	if not here: return
	match lessons[coach][2]:
		"move": if not view.history.is_empty(): advance()
		"attack": if view.battle.team(view.battle.side).any(func(u): return u.acted): advance()

func coach_rect() -> Rect2:
	var tall := Ui.font().get_multiline_string_size(Ui.tie(Words.by(lessons[coach][1])), HORIZONTAL_ALIGNMENT_LEFT, COLUMN - 48, 24).y
	return Rect2(size.x - RIM - COLUMN, size.y - RIM - BUTTON - GAP - (176.0 + tall), COLUMN, 176.0 + tall)

func draw_coach() -> void:
	if coach < 0 or view.busy: return
	var rect := coach_rect()
	Ui.plate(self, rect, Color(Ui.PANEL, 0.96), Color(0, 0, 0, 0), false)
	Ui.gauge(self, Rect2(rect.position, Vector2(COLUMN, 6)), coach + 1, lessons.size(), Ui.SIDES[view.battle.side], Color(Ui.PAPER, 0.16), 2.0)
	Ui.text(self, rect.position + Vector2(24, 56), lessons[coach][0], Chip.fit(lessons[coach][0], 36, COLUMN - 48, "head"), Ui.PAPER, "head")
	Ui.block(self, rect.position + Vector2(24, 92), Words.by(lessons[coach][1]), COLUMN - 48, 24, Ui.PAPER)
