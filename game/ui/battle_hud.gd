class_name BattleHud
extends Control
## Everything drawn over the battlefield. Four buttons, and otherwise as few words as possible.

signal taught

var view: BattleView
var tiles: Array[Chip] = []         # base attack, claw module
var end_chip: Chip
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
var lessons: Array = []
var coach := -1
var lesson_turn := 0
var next_chip: Chip
var skip_chip: Chip
var was_on_end := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for index in 2:
		var chip := Chip.new("", Vector2.ZERO, Vector2(128, 160), "tile")
		chip.key_hint = str(index + 1)
		chip.pressed.connect(func(): view.arm(["base", "claw"][index]))
		add_child(chip)
		tiles.append(chip)
	undo_chip = Chip.new("", Vector2.ZERO, Vector2(96, 96), "quiet")
	undo_chip.icon_name = "undo"
	undo_chip.pressed.connect(func(): view.undo())
	add_child(undo_chip)
	end_chip = Chip.new(Words.BATTLE.end, Vector2.ZERO, Vector2(256, 96))
	end_chip.font_size = 40
	end_chip.pressed.connect(func(): view.end_turn())
	add_child(end_chip)

func popup(at: Vector3, text: String, color: Color, size_value := 40) -> void:
	pops.append({"at": at, "text": text, "color": color, "size": size_value, "age": 0.0, "side": randf_range(-14, 14)})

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
	banner_time = maxf(0.0, banner_time - delta)
	chain_time = maxf(0.0, chain_time - delta)
	said_time = maxf(0.0, said_time - real)
	for pop in pops: pop.age += delta
	pops = pops.filter(func(p): return p.age < 1.1)
	var unit := view.selected
	var ready := unit != null and not view.busy and not view.over
	for index in 2:
		var chip := tiles[index]
		chip.position = Vector2(212 + index * 156, size.y - 200)
		chip.visible = not view.over and unit != null
		if not chip.visible: continue
		var weapon: String = ["base", "claw"][index]
		var how := view.battle.attack_of(unit, weapon)
		chip.picture = Portraits.of(how) if index == 1 and how != "" else null
		chip.icon_name = how if how != "" else "empty"
		chip.sub = Words.ATTACKS[how][0] if how != "" else Words.NO_CLAW[0]
		chip.number = str(Defs.ATTACKS[how].damage) if how != "" and Defs.ATTACKS[how].damage > 0 else ""
		if how == "punch": chip.number = "2×1"
		# Lit when a click would use it, so that nobody has to choose.
		chip.active = view.armed == weapon or (view.armed == "" and view.plan.get("weapon", "") == weapon)
		chip.disabled = not ready or not view.battle.can_attack(unit, weapon)
	end_chip.position = Vector2(size.x - 36 - end_chip.size.x, size.y - 132)
	undo_chip.position = Vector2(end_chip.position.x - 112, size.y - 132)
	end_chip.disabled = view.busy
	# Nothing useful left to do: the button itself says so.
	end_chip.hot = view.battle.team(view.battle.side).all(func(u): return u.acted)
	end_chip.visible = not view.over
	undo_chip.visible = not view.over
	undo_chip.disabled = view.busy or view.history.is_empty()
	var on_end := end_chip.is_hovered() and not view.busy
	if on_end and not was_on_end: view.look_at_end()
	elif was_on_end and not on_end and not view.busy: view.look_at_cell(Battle.NOWHERE)
	was_on_end = on_end
	watch_lesson()
	queue_redraw()

func project(at: Vector3) -> Vector2: return view.stage.camera.unproject_position(at)

func _draw() -> void:
	if view.battle == null: return
	if not view.busy and not view.over: draw_floor_signs()
	draw_units()
	if not view.busy and not view.over: draw_preview()
	draw_pops()
	draw_computer()
	if view.over: return
	draw_status()
	cards.clear()
	draw_side(0, 36.0)
	draw_side(1, size.x - 346.0)
	draw_bar()
	draw_info()
	draw_coach()
	draw_banner()

func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or view.busy or view.paused or view.over: return
	if swap_spot.has_point(event.position):
		view.swap()
		get_viewport().set_input_as_handled()
		return
	for card in cards:
		if card[0].has_point(event.position) and card[1].team == view.battle.side:
			view.select(card[1])
			get_viewport().set_input_as_handled()

# --- in the world ------------------------------------------------------------

## A module in a small cell.
func porthole(at: Vector2, r: float, kind: String, edge := Ui.PAPER, fade := 1.0) -> void:
	draw_colored_polygon(Ui.hexagon(at, r + 7.0), Color(Ui.INK, 0.9 * fade))
	Ui.cell(self, at, r + 2.0, Color("5d7478", fade), Color(edge, fade), 2.5)
	var face := Portraits.of(kind)
	if face != null: draw_texture_rect(face, Rect2(at - Vector2.ONE * r * 0.84, Vector2.ONE * r * 1.68), false, Color(1, 1, 1, fade))

func draw_floor_signs() -> void:
	var battle := view.battle
	if not battle.crate.is_empty():
		var at := project(view.ground(battle.crate.at) + Vector3(0, 0.9, 0)) + Vector2(0, sin(time * 2.4) * 5.0)
		porthole(at, 30, battle.kind_of(battle.crate.module), Ui.GOLD)
		var wide := Ui.wide(Words.BATTLE.soon, 24, "bold") + 28.0
		Ui.fill(self, Rect2(at + Vector2(-wide * 0.5, 38), Vector2(wide, 36)), Ui.INK, 8, 2.0, Ui.GOLD)
		Ui.text(self, at + Vector2(-wide * 0.5, 64), Words.BATTLE.soon, 24, Ui.PAPER, "bold", HORIZONTAL_ALIGNMENT_CENTER, wide)
	if battle.rumbling():
		for cell in view.terrain.smokers:
			var at := project(view.ground(cell) + Vector3(0, 1.75, 0))
			var wide := Ui.wide(Words.BATTLE.vent, 24, "bold") + 28.0
			Ui.fill(self, Rect2(at - Vector2(wide * 0.5, 18), Vector2(wide, 36)), Ui.INK, 8, 2.0, Color("ff8a2a"))
			Ui.text(self, at + Vector2(-wide * 0.5, 8), Words.BATTLE.vent, 24, Ui.PAPER, "bold", HORIZONTAL_ALIGNMENT_CENTER, wide)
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
		var over_it := swap_spot.has_point(get_local_mouse_position())
		Ui.fill(self, swap_spot, Ui.GOLD if over_it else Color(Ui.INK, 0.92), 34, 3.0, Ui.GOLD)
		var ink := Ui.INK if over_it else Ui.PAPER
		var slot := battle.slot_of(battle.loose[view.selected.pos])
		for one in [[-56, battle.kind_of(view.selected.get(slot))], [56, battle.kind_of(battle.loose[view.selected.pos])]]:
			var face := Portraits.of(one[1])
			draw_texture_rect(face, Rect2(at + Vector2(one[0] - 30, -30), Vector2(60, 60)), false)
		Ui.icon(self, "swap", at, 17, ink)

## Arc from a to b on the screen with an arrow at its end.
func arc(a: Vector2, b: Vector2, color: Color, lift := 46.0, width := 5.0, pointed := true) -> void:
	var mid := (a + b) * 0.5 - Vector2(0, lift)
	var curve := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		curve.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	draw_polyline(curve, Color(Ui.INK, 0.6), width + 5.0, true)
	draw_polyline(curve, color, width, true)
	if not pointed: return
	var d := (curve[20] - curve[17]).normalized()
	draw_colored_polygon(PackedVector2Array([b + d * 14, b - d * 16 + d.orthogonal() * 15, b - d * 16 - d.orthogonal() * 15]), color)

## A flat arrow lying on the sea floor.
func ground_arrow(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var d := (to - from).normalized()
	var n := d.orthogonal()
	var neck := to - d * width * 2.6
	var shape := PackedVector2Array()
	for p in [from + n * width * 0.7, neck + n * width, neck + n * width * 2.3, to, neck - n * width * 2.3, neck - n * width, from - n * width * 0.7]: shape.append(project(Vector3(p.x, 0.16, p.y)))
	if Geometry2D.triangulate_polygon(shape).is_empty(): return
	draw_colored_polygon(shape, color)
	shape.append(shape[0])
	draw_polyline(shape, Color(Ui.INK, 0.7 * color.a), 3.0, true)

func draw_preview() -> void:
	var facts := view.facts
	if facts.is_empty(): return
	var battle := view.battle
	var plan := view.plan
	# The crab offers two ways; the bright one is what a click will do.
	if plan.get("t") == "attack" and battle.sides(view.selected, plan.weapon, plan.at).size() > 1:
		for turn in 2:
			var from := Hex.to_world(plan.at)
			var way := Hex.to_world(Hex.DIRS[battle.shove_dir(view.selected, plan.at, turn)])
			ground_arrow(from + way * 0.42, from + way * 1.12, Ui.GOLD if turn == plan.turn else Color(Ui.PAPER, 0.45), 0.17 if turn == plan.turn else 0.12)
	for slide in facts.slides:
		if facts.gone.get(slide.id) == "fall" or battle.sides(view.selected, plan.get("weapon", "base"), plan.get("at", Battle.NOWHERE)).size() < 2 or plan.get("t") != "attack":
			arc(project(view.ground(slide.from) + Vector3(0, 0.35, 0)), project(view.ground(slide.to) + Vector3(0, 0.15, 0)), Ui.PAPER)
	for drop in facts.drops:
		arc(project(view.ground(drop.from)), project(view.ground(drop.to)), Ui.PAPER, 26.0, 4.0)
	for pull in facts.pulls:
		arc(project(view.ground(pull.from) + Vector3(0, 0.7, 0)), project(view.ground(pull.to) + Vector3(0, 0.9, 0)), Ui.GOLD, 80.0, 5.0)
	for tear in facts.tears:
		var from := project(view.ground(tear.from) + Vector3(0, 0.75, 0))
		var to := project(view.ground(tear.to) + Vector3(0, 0.15, 0)) if tear.to != Battle.NOWHERE else from + Vector2(0, -60)
		if from.distance_to(to) < 40: to = from + Vector2(70, 10)
		arc(from, to, Ui.GOLD, 90.0, 4.0, false)
		porthole(to, 28, battle.kind_of(tear.module), Ui.RED if tear.lost else Ui.GOLD)
		if tear.lost: Ui.icon(self, "out", to, 24, Ui.RED)
	for snap in facts.snaps:
		var at := project(view.ground(snap.at) + Vector3(0, 1.3, 0))
		porthole(at, 28, battle.kind_of(snap.module), Ui.GOLD)
		draw_circle(at + Vector2(24, -20), 13, Ui.GOLD, true, -1.0, true)
		Ui.text(self, at + Vector2(10, -10), "+", 30, Ui.INK, "head", HORIZONTAL_ALIGNMENT_CENTER, 28)
	var seen := {}
	for list in [facts.loss.keys(), facts.gone.keys(), facts.held]:
		for id in list:
			if seen.has(id): continue
			seen[id] = true
			var unit := battle.by_id(id)
			var at := project(view.ground(unit.pos) + Vector3(0, 1.75 if unit.is_charger() else 1.35, 0)) - Vector2(0, 48)
			if facts.gone.has(id):
				var fall: bool = facts.gone[id] == "fall"
				if fall: at.y -= 34      # the arrow into the abyss stays free
				var word: String = Words.BATTLE.fall if fall else (Words.BATTLE.out if not unit.is_charger() else "−%d" % facts.loss.get(id, 0))
				var wide := Ui.wide(word, 30, "head") + 62.0
				Ui.fill(self, Rect2(at - Vector2(wide * 0.5, 24), Vector2(wide, 46)), Ui.RED, 23, 3.0, Ui.INK)
				Ui.icon(self, "fall" if fall else "out", at + Vector2(-wide * 0.5 + 27, -1), 12, Ui.PAPER)
				Ui.text(self, at + Vector2(-wide * 0.5 + 48, 10), word, 30, Ui.PAPER, "head")
			elif facts.loss.has(id):
				Ui.fill(self, Rect2(at - Vector2(34, 24), Vector2(68, 46)), Ui.RED, 23, 3.0, Ui.INK)
				Ui.text(self, at + Vector2(-34, 12), "−%d" % facts.loss[id], 36, Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, 66)
			else:
				draw_circle(at, 22, Ui.INK, true, -1.0, true)
				Ui.icon(self, "brace", at, 13, Ui.PAPER)
	for entry in [["bubble", "soap", -96], ["stuck", "stuck", -96], ["again", "charger", -48]]:
		for id in facts[entry[0]]:
			var trial := view.preview.by_id(id)
			var at := project(view.ground(trial.pos if entry[0] == "stuck" else battle.by_id(id).pos) + Vector3(0, 1.35, 0)) + Vector2(0, entry[2])
			draw_circle(at, 26, Ui.INK, true, -1.0, true)
			Ui.icon(self, entry[1], at, 16, Ui.GOLD)
			if entry[0] == "again": Ui.floating(self, at + Vector2(0, -36), Words.BATTLE.again, 34, Ui.GOLD)
	for id in facts.brace:
		var at := project(view.ground(battle.by_id(id).pos) + Vector3(0, 1.35, 0)) - Vector2(0, 44)
		draw_circle(at, 22, Ui.INK, true, -1.0, true)
		Ui.icon(self, "brace", at, 13, Ui.PAPER)

func draw_units() -> void:
	for unit in view.battle.units:
		var node := view.node_of(unit.id)
		var now: Dictionary = view.shown.get(unit.id, {})
		if node == null or now.is_empty() or not now.alive: continue
		var tall := 1.75 if unit.is_charger() else 1.15
		if now.back != 0: tall += 0.22
		var at := project(node.position + Vector3(0, tall, 0)) - Vector2(0, 10)
		var hp: int = now.hp
		var after := hp
		if view.preview != null and not view.busy: after = maxi(0, view.preview.by_id(unit.id).hp)
		var color: Color = Ui.SIDES[unit.team]
		var w := 15.0
		var total := unit.max_hp * (w + 3.0)
		var left := at.x - total * 0.5
		Ui.fill(self, Rect2(left - 5, at.y - 8, total + 7, 17), Color(Ui.INK, 0.88), 8)
		for i in unit.max_hp:
			var tint := Color(1, 1, 1, 0.13)
			if i < after: tint = color
			elif i < hp: tint = Color(1, 1, 1, 0.45 + 0.55 * sin(time * 12.0))
			Ui.fill(self, Rect2(left + i * (w + 3.0), at.y - 4, w, 9), tint, 4)
		if now.braced: 
			draw_circle(Vector2(left - 18, at.y), 14, Color(Ui.INK, 0.88), true, -1.0, true)
			Ui.icon(self, "brace", Vector2(left - 18, at.y), 9, Ui.PAPER)
		if now.stuck:
			draw_circle(Vector2(left + total + 18, at.y), 14, Color(Ui.INK, 0.88), true, -1.0, true)
			Ui.icon(self, "stuck", Vector2(left + total + 18, at.y), 9, Ui.GOLD)
		if unit == view.selected and not view.busy and not view.over and not view.facts.get("loss", {}).has(unit.id):
			var tip := at + Vector2(0, -30 + sin(time * 4.0) * 5.0)
			for one in [[24.0, Ui.INK], [17.0, color]]:
				var r: float = one[0]
				draw_colored_polygon(PackedVector2Array([tip + Vector2(-r, -r * 0.9), tip + Vector2(r, -r * 0.9), tip + Vector2(0, r * 0.75)]), one[1])

func draw_pops() -> void:
	for pop in pops:
		var t: float = pop.age
		var at := project(pop.at) + Vector2(pop.side, -70.0 * (1.0 - pow(1.0 - minf(t * 1.6, 1.0), 3.0)))
		var grow := 1.0 + 0.7 * exp(-t * 14.0)
		Ui.floating(self, at, pop.text, int(pop.size * grow), Color(pop.color, clampf((1.1 - t) * 3.0, 0, 1)))

# --- frame -------------------------------------------------------------------

func draw_status() -> void:
	var c := size.x * 0.5
	var battle := view.battle
	Ui.shade(self, Vector2(c, 0), Vector2(520, 150), 0.85)
	Ui.text(self, Vector2(c - 300, 62), Words.BATTLE.round % [battle.round_no, Defs.ROUNDS], 38, Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, 600)
	var w := Defs.ROUNDS * 20.0 - 6.0
	Ui.pips(self, Vector2(c - w * 0.5, 80), battle.round_no, Defs.ROUNDS, Ui.PAPER, Color(Ui.PAPER, 0.28), 14, 5, 6)
	for who in 2:
		var index := 0
		for unit in battle.units:
			if unit.team != who or not unit.is_charger(): continue
			Ui.icon(self, "charger", Vector2(c + (-1 if who == 0 else 1) * (168 + index * 38), 54), 19, Color(Ui.SIDES[who], 1.0 if view.shown[unit.id].alive else 0.2))
			index += 1

func draw_side(who: int, x: float) -> void:
	var tone: Color = Ui.SIDES[who]
	var playing := view.battle.side == who
	Ui.shade(self, Vector2(40 if who == 0 else size.x - 40, 150), Vector2(470, 330), 0.85)
	var y := 36.0
	for unit in view.battle.units:
		if unit.team != who or unit.is_charger(): continue
		var rect := Rect2(x, y, 310, 84)
		cards.append([rect, unit])
		var now: Dictionary = view.shown[unit.id]
		var on := unit == view.selected and not view.busy
		var fade := 0.30 if not now.alive else (0.62 if unit.acted and playing and not on else (1.0 if playing else 0.8))
		if on: Ui.fill(self, rect, Color(tone.lerp(Ui.INK, 0.74), 0.92), 14, 2.5, tone)
		Ui.badge(self, unit.kind, rect.position + Vector2(50, 42), 34, who, fade)
		Ui.text(self, rect.position + Vector2(100, 40), Words.CARDS.get(unit.kind, Words.NAMES[unit.kind]), Chip.fit(Words.CARDS.get(unit.kind, Words.NAMES[unit.kind]), 30, 118, "head"), Color(tone, fade), "head")
		if now.alive: Ui.pips(self, rect.position + Vector2(100, 54), now.hp, unit.max_hp, Color(tone, fade), Color(Ui.PAPER, 0.24), 17, 8, 4)
		else: Ui.text(self, rect.position + Vector2(100, 66), Words.BATTLE.out.to_lower(), 19, Ui.MUTED)
		if now.alive:
			var spot := 0
			for slot in ["claw", "back"]:
				var at := rect.position + Vector2(236 + spot * 50, 42)
				if now[slot] != 0: porthole(at, 19, view.battle.kind_of(now[slot]), Ui.PAPER, fade)
				else: Ui.icon(self, "empty", at, 24, Color(Ui.PAPER, 0.30))
				spot += 1
		y += 92

## Steps left, right beside the attacks: the two things somebody can do.
func draw_bar() -> void:
	var y := size.y
	Ui.shade(self, Vector2(200, y), Vector2(620, 290), 0.85)
	Ui.shade(self, Vector2(size.x - 200, y), Vector2(480, 210), 0.6)
	if view.selected == null: return
	var steps := view.selected.steps if not view.selected.acted else 0
	var after := steps
	if view.plan.get("t") == "move" and view.preview != null: after = view.preview.by_id(view.selected.id).steps
	Ui.text(self, Vector2(40, y - 88), str(after), 124, Ui.GOLD if after < steps else (Ui.PAPER if steps > 0 else Color(Ui.PAPER, 0.35)), "title", HORIZONTAL_ALIGNMENT_CENTER, 150)
	Ui.text(self, Vector2(40, y - 45), Words.count(after, Words.BATTLE.steps), 24, Ui.PAPER, "bold", HORIZONTAL_ALIGNMENT_CENTER, 150)

func draw_info() -> void:
	var title := ""
	var lines: Array[String] = []
	var tint := Ui.PAPER
	var battle := view.battle
	for index in 2:
		if tiles[index].visible and tiles[index].is_hovered() and view.selected != null:
			var how := battle.attack_of(view.selected, ["base", "claw"][index])
			title = Words.ATTACKS[how][0] if how != "" else Words.NO_CLAW[0]
			lines = [Words.ATTACKS[how][1] if how != "" else Words.NO_CLAW[1]]
	if title == "" and battle.cells.has(view.hover) and not view.busy:
		var unit := battle.at(view.hover)
		var cell: Dictionary = battle.cells[view.hover]
		if unit != null:
			title = Words.NAMES[unit.kind]
			tint = Ui.SIDES[unit.team]
			if unit.is_charger(): lines = [Words.CHARGER]
			else:
				lines = ["%s: %s" % Words.ATTACKS[Defs.BORGS[unit.kind].attack]]
				if Words.TRAITS.has(unit.kind): lines.append(Words.TRAITS[unit.kind])
				for number in [unit.claw, unit.back]:
					if number != 0: lines.append("%s: %s" % [Words.SHORT[battle.kind_of(number)], Words.MODULES[battle.kind_of(number)]])
				if unit.bubbled: lines.append(Words.STATES.bubbled)
				if view.shown[unit.id].stuck: lines.append(Words.STATES.stuck)
		elif cell.get("vent", false) or cell.get("anemone", false):
			var what := "vent" if cell.get("vent", false) else "anemone"
			title = Words.GROUND[what][0]; lines = [Words.GROUND[what][1]]
		elif battle.crate.get("at", Battle.NOWHERE) == view.hover: title = Words.GROUND.crate[0]; lines = [Words.GROUND.crate[1]]
		elif battle.loose.has(view.hover):
			title = Words.NAMES[battle.kind_of(battle.loose[view.hover])]
			lines = [Words.MODULES[battle.kind_of(battle.loose[view.hover])]]
			tint = Ui.GOLD
		elif cell.flow >= 0: title = Words.GROUND.flow[0]; lines = [Words.GROUND.flow[1]]
		elif cell.t != "sand": title = Words.GROUND[cell.t][0]; lines = [Words.GROUND[cell.t][1]]
	if title == "": return
	# Under the cards, where it covers no cell of the board.
	var width := 318.0
	var height := 70.0
	for line in lines: height += Ui.font().get_multiline_string_size(Ui.tie(line), HORIZONTAL_ALIGNMENT_LEFT, width - 40, 21).y + 8
	var rect := Rect2(36, 322, width, height)
	Ui.plate(self, rect, Color(Ui.INK, 0.92), Color(Ui.PAPER, 0.2), 14)
	Ui.text(self, rect.position + Vector2(20, 46), title, Chip.fit(title, 34, width - 40, "head"), tint, "head")
	var y := rect.position.y + 80
	for line in lines: y += Ui.block(self, Vector2(rect.position.x + 20, y), line, width - 40, 21, Ui.PAPER) + 8

func draw_computer() -> void:
	if said_time <= 0.0: return
	var t := 4.2 - said_time
	var alpha := smoothstep(0.0, 0.15, t) * smoothstep(0.0, 0.4, said_time)
	var line := said.substr(0, int(t * 60.0))      # types itself out
	var font_size := 46 if said_loud else 30
	var wide := Ui.wide(said, font_size, "head") + 100.0
	var rect := Rect2(size.x * 0.5 - wide * 0.5, 108, wide, font_size + 30)
	Ui.fill(self, rect, Color(Ui.GOLD if said_loud else Ui.INK, 0.94 * alpha), 10, 2.0, Color("58ff8a", 0.0 if said_loud else 0.55 * alpha))
	draw_circle(rect.position + Vector2(30, rect.size.y * 0.5), 7.0, Color(Ui.INK if said_loud else Color("58ff8a"), alpha * (0.5 + 0.5 * sin(time * 9.0))), true, -1.0, true)
	Ui.text(self, rect.position + Vector2(56, rect.size.y * 0.5 + font_size * 0.35), line, font_size, Color(Ui.INK if said_loud else Color("b8ffd0"), alpha), "head")

func draw_banner() -> void:
	if banner_time > 0.0:
		var t := 1.0 - banner_time / banner_length
		var open := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.72, 1.0, t))
		var y := size.y * 0.40
		Ui.shade(self, Vector2(size.x * 0.5, y - 34), Vector2(size.x * 0.52, 190), 0.9 * open)
		Ui.text(self, Vector2(0, y + (1.0 - smoothstep(0.0, 0.2, t)) * 18.0), banner_text, 130, Color(banner_color, open), "title", HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if chain_time > 0.0:
		var t := 1.5 - chain_time
		var grow := 1.0 + 0.5 * exp(-t * 12.0)
		Ui.floating(self, Vector2(size.x * 0.5, size.y * 0.27), Words.BATTLE.chain % chain_count, int((60 + mini(chain_count, 9) * 9) * grow), Color(Ui.GOLD, clampf(chain_time * 2.5, 0, 1)), "title")

# --- lessons -------------------------------------------------------------------

func teach(list: Array) -> void:
	lessons = list
	coach = 0
	lesson_turn = view.battle.round_no * 2 + view.battle.side
	next_chip = Chip.new(Words.NEXT, Vector2.ZERO, Vector2(132, 54), "solid")
	next_chip.font_size = 28
	next_chip.pressed.connect(advance)
	skip_chip = Chip.new(Words.SKIP, Vector2.ZERO, Vector2(120, 54), "link")
	skip_chip.font_size = 20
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
	skip_chip.visible = here and coach < lessons.size() - 1
	next_chip.caption = Words.GOT_IT if coach == lessons.size() - 1 else Words.NEXT
	next_chip.position = rect.end - Vector2(156, 74)
	skip_chip.position = Vector2(rect.position.x + 24, rect.end.y - 74)
	if view.battle.round_no * 2 + view.battle.side != lesson_turn:
		# The other player learns the rest, not the same thing again.
		if lessons[coach][2] == "turn" or view.battle.round_no > 1:
			coach = lessons.size() - 1
			advance()
			return
		lesson_turn = view.battle.round_no * 2 + view.battle.side
	if not here: return
	match lessons[coach][2]:
		"move": if not view.history.is_empty(): advance()
		"attack": if view.battle.team(view.battle.side).any(func(u): return u.acted): advance()

func coach_rect() -> Rect2:
	var width := 420.0
	var tall := Ui.font().get_multiline_string_size(Ui.tie(lessons[coach][1]), HORIZONTAL_ALIGNMENT_LEFT, width - 48, 26).y
	return Rect2(size.x - width - 36, size.y - 168 - (190.0 + tall), width, 190.0 + tall)

func draw_coach() -> void:
	if coach < 0 or view.busy: return
	var rect := coach_rect()
	Ui.plate(self, rect, Color(Ui.INK, 0.95), Color(Ui.GOLD, 0.6), 14)
	Ui.pips(self, rect.position + Vector2(24, 26), coach + 1, lessons.size(), Ui.GOLD, Ui.LINE, 28, 5)
	Ui.text(self, rect.position + Vector2(24, 78), lessons[coach][0], 42, Ui.PAPER, "head")
	Ui.block(self, rect.position + Vector2(24, 116), lessons[coach][1], rect.size.x - 48, 26, Ui.PAPER)
