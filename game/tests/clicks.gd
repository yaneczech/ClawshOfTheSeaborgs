extends SceneTree
## Plays with a real mouse: every click goes through the window as from a person.
## DIR=/out also saves pictures of a module being torn off at normal speed.
var view: BattleView
var bad := 0
var out := OS.get_environment("DIR")
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1
func frames(n := 3) -> void:
	for i in n: await process_frame
func calm() -> void:
	var late := Time.get_ticks_msec() + 15000
	while view.busy and Time.get_ticks_msec() < late: await process_frame
	await frames()
func mouse(at: Vector2, press := false) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at; move.global_position = at
	root.push_input(move, true)
	await frames(2)
	if not press: return
	# All in one frame: the real mouse also moves over this window, and between press and release it would call the click off.
	root.push_input(move, true)
	for down in [true, false]:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT; tap.pressed = down; tap.position = at; tap.global_position = at
		root.push_input(tap, true)
	await process_frame
func on(cell: Vector2i, off := Vector2.ZERO) -> Vector2:
	return view.stage.camera.unproject_position(view.ground(cell) + Vector3(off.x, 0, off.y))
func shot(label: String) -> void:
	if out == "": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/c_%s.jpg" % [out, label], 0.9)
## Waits until the camera stands still.
func still() -> void:
	var last := Transform3D()
	while not view.stage.camera.global_transform.is_equal_approx(last):
		last = view.stage.camera.global_transform
		for i in 4: await process_frame

func button(at: Vector2, index: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index; event.pressed = down; event.position = at; event.global_position = at
	root.push_input(event, true)
	await process_frame

func camera() -> void:
	await still()
	var edge := Vector2i(3, -2)
	var at := on(edge)
	var far := view.stage.distance_target
	for i in 6: await button(at, MOUSE_BUTTON_WHEEL_UP, true)
	await still()
	expect(view.stage.distance_target < far * 0.55 and on(edge).distance_to(at) < 14.0, "the wheel zooms to the mouse (%.1f px off)" % on(edge).distance_to(at))
	await shot("zoom")
	# Dragged with the right button the board follows the mouse, and nothing is taken back.
	var before := view.battle.checksum()
	var to := at + Vector2(-160, 90)
	await button(at, MOUSE_BUTTON_RIGHT, true)
	for i in 8:
		var move := InputEventMouseMotion.new()
		move.position = at.lerp(to, (i + 1) / 8.0); move.global_position = move.position; move.relative = (to - at) / 8.0; move.button_mask = MOUSE_BUTTON_MASK_RIGHT
		root.push_input(move, true)
		await process_frame
	await button(to, MOUSE_BUTTON_RIGHT, false)
	await still()
	expect(on(edge).distance_to(to) < 20.0 and view.battle.checksum() == before, "the right button drags the board (%.1f px off)" % on(edge).distance_to(to))
	for i in 12: await button(Vector2(300, 300), MOUSE_BUTTON_WHEEL_DOWN, true)
	await still()
	expect(view.stage.focus_target.distance_to(view.stage.home_focus) < 2.1, "far away the board comes back to the middle")
	view.go_home()
	await still()

func space() -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_SPACE; event.keycode = KEY_SPACE; event.pressed = down
		root.push_input(event)
	await frames()

func put(unit: Borg, cell: Vector2i) -> void: unit.pos = cell

func run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	root.add_child(Sfx.new())
	var portraits := Portraits.new()
	root.add_child(portraits)
	await portraits.build()
	# An empty floor, so that every shove has a known end.
	var battle := LevelGen.match_for_two(7, 1, 0)
	for cell in battle.cells: battle.cells[cell] = {"t": "sand", "flow": -1}
	battle.cells[Vector2i(1, -2)].t = "abyss"
	battle.crate = {}
	var mine := battle.team(0)
	var theirs := battle.team(1)
	for unit in battle.units:
		if unit.is_charger(): continue
		unit.pos = {0: {"crab": Vector2i(-2, 1), "shrimp": Vector2i(-3, 3), "lobster": Vector2i(-1, 3)}, 1: {"crab": Vector2i(3, -3), "shrimp": Vector2i(1, -1), "lobster": Vector2i(1, 0)}}[unit.team][unit.kind]
	var spare: int = battle.loose.values()[0]
	battle.loose = {Vector2i(-1, 2): spare}
	view = BattleView.new()
	root.add_child(view)
	view.setup(battle, 5)
	# Frames may be long when other programs use the graphics card: wait for the camera, not for a count.
	var last := Transform3D()
	var still := 0
	while still < 20:
		await process_frame
		still = still + 1 if view.stage.camera.global_transform.is_equal_approx(last) else 0
		last = view.stage.camera.global_transform
		if Time.get_ticks_msec() > 40000: break
	var crab: Borg = mine.filter(func(u): return u.kind == "crab")[0]
	var lobster: Borg = mine.filter(func(u): return u.kind == "lobster")[0]
	var prey: Borg = theirs.filter(func(u): return u.kind == "shrimp")[0]
	var other: Borg = theirs.filter(func(u): return u.kind == "lobster")[0]
	await mouse(on(crab.pos), true)
	expect(view.selected.id == crab.id, "a click on the animal selects it")
	await mouse(on(Vector2i(0, 0)))
	expect(view.plan.get("t") == "move" and view.preview != null, "hovering a lit cell plans a walk")
	var had := crab.points()
	var price := view.hud.cost(crab)
	expect(price > 0 and price == had - view.preview.by_id(crab.id).points(), "the bar shows what the walk costs (%d of %d)" % [price, had])
	await shot("walk")
	await mouse(on(Vector2i(0, 0)), true)
	await calm()
	expect(view.battle.by_id(crab.id).pos == Vector2i(0, 0), "a click walks there")
	expect(view.battle.by_id(crab.id).points() == had - price, "and takes exactly that")
	await mouse(view.hud.undo_chip.position + Vector2(40, 40), true)
	await calm()
	expect(view.battle.by_id(crab.id).pos == Vector2i(-2, 1) and view.difference() == "", "the button takes the step back")
	await mouse(on(Vector2i(0, 0)), true)
	await calm()
	# The crab picks the side by the place of the mouse on its victim.
	var seen := {}
	for turn in 2:
		var way := Hex.to_world(Hex.DIRS[view.battle.shove_dir(view.selected, prey.pos, turn)]) * 0.4
		await mouse(on(prey.pos, way))
		seen[view.plan.get("turn", -1)] = view.preview.checksum() if view.preview != null else 0
		await shot("aim%d" % turn)
	expect(view.hud.cost(view.selected) == view.selected.points(), "an attack takes all that is left of the animal")
	# With two attacks the first one takes one point and leaves the steps.
	var chosen := view.selected
	chosen.strikes = 2
	view.arm("base")
	expect(view.hud.cost(chosen) == 1 and view.hud.after(chosen).x == chosen.steps, "the first of two attacks costs one point")
	view.arm("")
	chosen.strikes = 1
	view.arm("base")
	expect(view.hud.cost(chosen) == chosen.points(), "the only one costs them all")
	view.arm("")
	for turn in 2: await mouse(on(prey.pos, Hex.to_world(Hex.DIRS[view.battle.shove_dir(view.selected, prey.pos, turn)]) * 0.4))
	expect(seen.size() == 2 and seen.values()[0] != seen.values()[1], "the two sides give two previews")
	var promised: int = view.preview.checksum()
	var at := root.get_viewport().get_mouse_position()
	var way := Hex.to_world(Hex.DIRS[view.battle.shove_dir(view.selected, prey.pos, 1)]) * 0.4
	await mouse(on(prey.pos, way), true)
	if not view.busy: await mouse(on(prey.pos, way), true)
	await calm()
	expect(view.battle.checksum() == promised and view.difference() == "", "the shove ends as the preview promised")
	expect(view.battle.by_id(crab.id).acted, "and the crab is done for this turn")
	# The lobster tears off what the other lobster wears.
	var ours := view.battle.by_id(lobster.id)
	await mouse(on(ours.pos), true)
	expect(view.selected.id == lobster.id, "the lobster is selected")
	await mouse(on(Vector2i(-1, 2)), true)
	await calm()
	expect(view.battle.swappable(view.selected) != 0, "standing on a module with a full claw offers a swap")
	var worn: int = view.selected.claw
	await frames(4)
	await shot("swap")
	await mouse(view.hud.swap_spot.get_center(), true)
	await calm()
	expect(view.battle.by_id(lobster.id).claw == spare and view.battle.loose.get(Vector2i(-1, 2)) == worn and view.difference() == "", "a click on the bubble swaps them")
	await mouse(view.hud.undo_chip.position + Vector2(40, 40), true)
	await calm()
	var spot := Vector2i.ZERO
	for cell in view.battle.reachable(view.selected):
		if Hex.distance(cell, other.pos) == 1: spot = cell
	await mouse(on(spot), true)
	await calm()
	await mouse(on(view.battle.by_id(other.id).pos))
	expect(not view.facts.get("tears", []).is_empty(), "the preview shows which module flies off")
	await shot("tear0")
	await mouse(on(view.battle.by_id(other.id).pos), true)
	var start := Time.get_ticks_msec()
	for k in 7:
		while Time.get_ticks_msec() - start < 350 + k * 260: await process_frame
		await shot("tear%d" % (k + 1))
	await calm()
	expect(view.battle.tears[0] == 1 and view.difference() == "", "the module is torn off and lies where the rules say")
	await camera()
	await mouse(view.hud.end_chip.position + Vector2(100, 40))
	expect(view.facts.get("end_turn", false), "hovering the end button shows what the end of the turn brings")
	# The keyboard asks first, for as long as somebody can still act.
	await mouse(on(Vector2i(-4, 2)))
	expect(view.battle.team(0).any(view.ready_for_more), "somebody can still act")
	await space()
	expect(view.battle.side == 0 and view.hud.end_chip.caption == Words.BATTLE.sure and view.facts.get("end_turn", false), "the first press only asks, and shows what the end brings")
	await shot("sure")
	view.hud.sure = 0.01
	await frames()
	expect(view.hud.end_chip.caption == Words.BATTLE.end and not view.facts.has("end_turn"), "the question goes away by itself")
	await space()
	await space()
	await calm()
	expect(view.battle.side == 1, "the second press ends the turn, the other side plays")
	for unit in view.battle.team(1): unit.acted = true
	await space()
	await calm()
	expect(view.battle.side == 0, "with nothing left to do one press is enough")
	await mouse(view.hud.end_chip.position + Vector2(100, 40), true)
	await calm()
	expect(view.battle.side == 1, "and so is one click, always")
	# Somebody has had enough: the button, then the victim.
	view.battle.fury_full = 4
	view.battle.fury = [0, 4]
	view.select(view.battle.by_id(other.id))
	await frames()
	await mouse(on(Vector2i(-4, 2)))
	var victim := view.battle.by_id(lobster.id)
	await mouse(on(victim.pos))
	expect(view.plan.get("weapon", "") != "bang", "nobody bangs without the button")
	await mouse(view.hud.bang_chip.position + Vector2(160, 30))
	await shot("bang")
	await mouse(view.hud.bang_chip.position + Vector2(160, 30), true)
	await frames()
	await mouse(on(victim.pos))
	expect(view.armed == "bang" and view.plan.get("weapon", "") == "bang" and not view.facts.loss.is_empty(), "the button arms it and the preview shows the harm")
	await mouse(on(view.battle.by_id(other.id).pos))
	expect(view.plan.get("weapon", "") == "bang", "a round one also goes off from its own cell")
	var due := view.preview.checksum()
	await mouse(on(view.battle.by_id(other.id).pos), true)
	await calm()
	expect(view.battle.checksum() == due and view.battle.fury[1] < 4 and view.difference() == "", "and ends as promised")
	expect(view.drift == 0, "the picture never differed from the rules")
	print("CLICKS ", "PASS" if bad == 0 else "FAILED %d" % bad)
	quit(bad)
