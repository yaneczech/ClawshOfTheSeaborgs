class_name PadBoard
extends RefCounted
## The gamepad over the board: a cursor that goes from cell to cell, two attacks on two buttons, and the end of the turn on a held one.

const HOLD := 0.6                       # how long the end of the turn has to be held
var view: BattleView
var pad: Pad
var rail_from := Vector2.ZERO           # a held stick goes along a straight line, whatever the cells do
var rail := Vector2.ZERO
var chosen := -1                        # whom the cursor has already visited
var toy: Toy                            # beyond the edge of the board
var last := Vector2i.ZERO
var held := false                       # the button for the end of the turn was pressed here and now, and nothing has stopped it since

func wake() -> void:
	view.toys.point(Vector2(-1, -1))
	chosen = -1
	go(view.selected.pos if view.selected != null else Vector2i.ZERO)

func sleep() -> void:
	calm()
	view.spying = false
	if not view.busy and not view.over: view.look_at_cell(BattleView.NOWHERE)

## Forgets a held button; it has to be pressed anew.
func calm() -> void:
	held = false
	view.hud.holding = 0.0

func go(cell: Vector2i) -> void:
	toy = null
	last = cell
	view.mouse_at = Hex.to_world(cell)
	view.look_at_cell(cell)
	# From close by the camera goes along.
	var stage := view.stage
	if stage.distance_target < stage.wide * 0.8:
		stage.focus_target = stage.focus_target.lerp(Vector3(view.mouse_at.x, stage.home_focus.y, view.mouse_at.y), 0.4)
		stage.stay()

func on_screen(one: Toy) -> Vector2: return view.stage.camera.unproject_position(one.global_position + one.middle)

func process(delta: float) -> void:
	if not pad.down.get("lt", false): view.spying = false
	if view.over: return
	if toy != null:
		if is_instance_valid(toy) and toy.visible: view.toys.point(on_screen(toy))
		else: go(last)
	# Whoever comes on turn has the cursor on them.
	if not view.busy and view.selected != null and view.selected.id != chosen:
		chosen = view.selected.id
		view.toys.point(Vector2(-1, -1))
		go(view.selected.pos)
	var lean := pad.stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	# One thing at a time: a turn should not also zoom.
	if absf(lean.x) >= absf(lean.y): lean.y = 0.0
	else: lean.x = 0.0
	if absf(lean.x) > Pad.dead: view.stage.orbit_target = clampf(view.stage.orbit_target + lean.x * 100.0 * Pad.swift * delta, -70, 70)
	if absf(lean.y) > Pad.dead: view.stage.zoom(view.stage.camera.unproject_position(view.ground(last)), exp(lean.y * (-1.5 if Pad.flipped else 1.5) * Pad.swift * delta))
	hold(delta)

func hold(delta: float) -> void:
	var hud := view.hud
	var guide := view.guide
	var can: bool = (guide.retry.visible and not guide.retry.disabled) if guide != null else (hud.end_chip.visible and not hud.end_chip.disabled)
	if not can or not pad.down.get("view", false): calm()
	if not held: return
	hud.holding = minf(1.0, hud.holding + delta / HOLD)
	if hud.holding < 1.0: return
	calm()
	if guide != null: again()
	else: view.end_turn()

func again() -> void:
	view.guide.again()
	chosen = -1

## One cell that way as seen on the screen. From the edge a new push reaches for the things around the board.
func step(lean: Vector2, fresh: bool) -> void:
	var turned := Vector3(lean.x, 0, lean.y).rotated(Vector3.UP, deg_to_rad(view.stage.orbit_target))
	var way := Vector2(turned.x, turned.z)
	if view.over: return
	view.stir()
	if not view.aim.is_empty():
		view.mouse_at = Hex.to_world(view.aim.at) + way
		view.look_at_cell(view.hover)
		return
	if toy != null:
		if fresh: from_toy(lean, way)
		return
	var here := Hex.to_world(last)
	if fresh or rail.dot(way) < 0.94:
		rail = way
		rail_from = here
	var least := INF
	var found := BattleView.NOWHERE
	for dir in 6:
		var cell := Hex.neighbor(last, dir)
		var there := Hex.to_world(cell)
		var along := (there - here).normalized().dot(way)
		if along < 0.3 or not view.battle.cells.has(cell): continue
		var cost := absf((there - rail_from).cross(rail)) - along * 0.5 + there.length() * 0.01
		if cost < least: least = cost; found = cell
	if found != BattleView.NOWHERE:
		go(found)
		Sfx.play("hover", 0.0, -14.0)
	elif fresh: reach(lean, view.stage.camera.unproject_position(view.ground(last)))

func reach(lean: Vector2, from: Vector2) -> bool:
	var least := INF
	var found: Toy
	for one in view.toys.list:
		if one == toy or not one.visible: continue
		var to := on_screen(one)
		if not Rect2(Vector2.ZERO, view.hud.size * view.hud.scale).grow(-20).has_point(to) or view.hud.covers(to): continue
		var off := to - from
		if off.normalized().dot(lean) < 0.7 or off.length() > 700.0: continue
		var cost := off.length() * (2.0 - off.normalized().dot(lean))
		if cost < least: least = cost; found = one
	if found == null: return false
	toy = found
	view.look_at_cell(BattleView.NOWHERE)
	view.toys.point(on_screen(toy))
	return true

func from_toy(lean: Vector2, way: Vector2) -> void:
	var spot := Vector2(toy.global_position.x, toy.global_position.z)
	if way.dot(-spot.normalized()) < 0.4 and reach(lean, on_screen(toy)): return
	if way.dot(-spot.normalized()) < 0.0: return
	view.toys.point(Vector2(-1, -1))
	go(last)

func press(key: String) -> void:
	if view.over: return
	view.stir()
	var guide := view.guide
	match key:
		"a":
			if toy != null: view.toys.poke(on_screen(toy))
			elif guide != null and guide.state == "won": guide.proceed()
			elif guide != null and guide.state == "watch": guide.step.pressed.emit()
			elif guide != null and guide.state == "missed": again()
			elif not view.busy and view.hover != BattleView.NOWHERE: view.click(view.hover)
		"b":
			if held or view.hud.sure > 0.0:
				calm()
				view.hud.sure = 0.0
			elif toy != null:
				view.toys.point(Vector2(-1, -1))
				go(last)
			elif not view.busy and not view.cancel() and not view.history.is_empty():
				view.undo()
				chosen = view.selected.id
				go(view.selected.pos)
		"x":
			if guide != null and guide.more.visible: guide.next.emit()
			else: strike("base")
		"view":
			if not Pad.twice: held = true
			elif guide == null: view.close_turn()
			elif guide.retry.visible: again()
		"y": strike("claw")
		"rt": strike("bang")
		"lt":
			if guide != null:
				if guide.show_me.visible: guide.demonstrate()
			elif view.hud.stand_in.visible: view.hud.stand_in.pressed.emit()
			elif view.hud.coach >= 0 and view.hud.next_chip.visible: view.hud.advance()
			else: view.spying = true
		"lb", "rb":
			if view.busy: return
			view.cycle(-1 if key == "lb" else 1)
			if view.selected != null: go(view.selected.pos)
			if view.selected != null: chosen = view.selected.id
		"r3": view.go_home()

## Takes the attack in hand and goes to the nearest one it reaches; the same button again goes to the next one.
func strike(weapon: String) -> void:
	if view.busy or view.selected == null or (weapon == "bang" and not view.hud.bang_chip.visible): return
	view.hud.ask(weapon)
	var again_it := view.armed == weapon and view.aim.is_empty()
	if not again_it:
		if view.armed == weapon: view.cancel()
		else: view.arm(weapon)
	if view.armed != weapon: return
	var list := aims(view)
	if list.is_empty(): return
	if again_it: go(list[(list.find(view.hover) + 1) % list.size()])
	elif view.hover not in list or rank(view, view.hover) >= 100: go(list[0])

## Everybody the attack reaches, in the order in which its button goes through them.
static func aims(on: BattleView) -> Array:
	var list := on.targets_now()
	if on.selected != null: list.sort_custom(func(a, b): return rank(on, a) < rank(on, b))
	return list

## The nearest rivals first, friends last.
static func rank(on: BattleView, cell: Vector2i) -> int:
	var who := on.battle.at(cell)
	return Hex.distance(cell, on.selected.pos) + (100 if who != null and who.team == on.battle.side else 0)
