extends SceneTree
## The training ground with real clicks: from the menu through every exercise, a miss, a demonstration and back.
## DIR=/out also saves pictures. FROM and TO run only some of the exercises.
const App := preload("res://game/app.gd")
var out := OS.get_environment("DIR")
var bad := 0
var app: Node
var view: BattleView
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1
func wait(seconds: float) -> void: await create_timer(seconds, true, false, true).timeout
func shot(label: String) -> void:
	if out == "": return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/d_%s.jpg" % [out, label], 0.92)
func click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at; move.global_position = at
	root.push_input(move, true)
	for i in 2: await process_frame
	root.push_input(move, true)
	for down in [true, false]:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT; tap.pressed = down; tap.position = at; tap.global_position = at
		root.push_input(tap, true)
	for i in 2: await process_frame
func press(code: Key) -> void:
	for down in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = code; key.keycode = code; key.pressed = down
		root.push_input(key, true)
	await process_frame
func chip(caption: String) -> Chip:
	for one in root.find_children("*", "Control", true, false):
		if one is Chip and one.caption == caption and one.is_visible_in_tree(): return one
	return null
func tap(caption: String) -> void:
	var one := chip(caption)
	expect(one != null and not one.disabled, "there is a button " + caption)
	if one != null: await click(one.get_global_rect().get_center())
func cell(at: Vector2i, aside := Vector2.ZERO) -> Vector2:
	return view.stage.camera.unproject_position(view.ground(at) + Vector3(aside.x, 0, aside.y))
func calm() -> void:
	var late := Time.get_ticks_msec() + 20000
	while view.busy and Time.get_ticks_msec() < late: await process_frame
	if view.busy: expect(false, "the board got stuck")
	await process_frame
func guide() -> DrillGuide: return root.find_children("*", "DrillGuide", true, false)[0]

## One command the way a hand does it.
func carry(command: Dictionary) -> void:
	if view.selected.id != command.id: await click(cell(view.battle.by_id(command.id).pos))
	if command.t == "move":
		await click(cell(command.to))
	else:
		var victim := view.battle.at(command.at)
		if command.weapon == "bang": await click(view.hud.bang_chip.get_global_rect().get_center())
		elif victim != null and victim.team == 0: await click(view.hud.tiles[0].get_global_rect().get_center())
		elif command.weapon == "base" and view.selected.claw != 0: await click(view.hud.tiles[0].get_global_rect().get_center())
		var way := Hex.to_world(Hex.DIRS[view.battle.shove_dir(view.selected, command.at, command.turn, command.weapon)]) * 0.6
		var two := view.battle.sides(view.selected, command.weapon, command.at).size() > 1
		await click(cell(command.at))
		if two: await click(cell(command.at, way))
	await calm()

func run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	for file in [App.SETTINGS, App.SETTINGS + ".new"]: if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	app = load("res://game/main.tscn").instantiate()
	root.add_child(app)
	await app.swapped
	await wait(0.7)
	shot("menu")
	if int(OS.get_environment("FROM")) >= Drills.many(): app.scampi_cheat = true      # the last ones are hers
	await tap(Words.DRILL.menu)
	await app.swapped
	await wait(0.6)
	shot("page")
	var from := int(OS.get_environment("FROM"))
	var to := int(OS.get_environment("TO")) if OS.has_environment("TO") else Drills.many() - 1
	var page: DrillsScreen = root.find_children("*", "DrillsScreen", true, false)[0]
	if from == 0: await tap(Words.DRILL.start % 1)
	else:
		while not page.on_page(from):
			await tap(Words.DRILL.next_page)
			await process_frame
		shot("selected_page")
		await click(page.spot(from).get_center())
	for index in range(from, to + 1):
		await app.swapped
		view = app.battle_view
		await wait(1.8)
		var key: String = Drills.LIST[index].key
		expect(view.drill == index and not view.busy, key + " is open")
		expect(chip(Words.BATTLE.end) == null, key + " has no end of turn")
		shot("%02d_%s" % [index, key])
		var fresh := view.battle.checksum()
		if index == from:
			# A miss, and once more from the start.
			var lost := view.battle.by_id(1)
			view.issue({"t": "attack", "id": 1, "weapon": "base", "at": view.battle.targets(lost, "base")[0], "turn": 0}) if not view.battle.targets(lost, "base").is_empty() else null
			await press(KEY_ENTER)
			await calm()
			expect(view.battle.side == 0, "Enter does not end the turn")
			for unit in view.battle.team(0): unit.acted = true
			guide().judge([])
			await wait(0.3)
			expect(guide().state == "missed", "the teacher sees a miss")
			shot("missed")
			await tap(Words.DRILL.retry)
			await wait(0.3)
			expect(guide().state == "try" and view.battle.checksum() == fresh and view.difference() == "", "everything is back")
			await tap(Words.DRILL.show)
			await wait(1.2)
			shot("watch")
			await click(cell(Drills.LIST[index].ours[0][1]))
			while guide().state == "watch": await process_frame
			await wait(0.3)
			expect(guide().shown and view.battle.checksum() == fresh and view.difference() == "", "after a demonstration everything is back")
			expect(key not in app.settings.drilled, "watching is not doing")
		for command in Drills.commands(index): await carry(command)
		await wait(0.5)
		expect(guide().state == "won" and view.drift == 0, key + " was done by clicking")
		expect(key in app.settings.drilled, key + " is remembered")
		shot("%02d_%s_won" % [index, key])
		if index == to: break
		await tap(Words.DRILL.next)
	if to == Drills.many() - 1:
		await tap(Words.DRILL.all)
	else:
		await press(KEY_ESCAPE)
		await wait(0.3)
		shot("pause")
		await tap(Words.PAUSE.leave_drill)
	await app.swapped
	await wait(0.6)
	expect(app.scene is DrillsScreen, "back at the overview")
	shot("page_done")
	await tap(Words.DRILL.back)
	await app.swapped
	await wait(0.3)
	expect(app.scene is MenuScreen, "and in the menu")
	print("DRILLS PLAY ", "PASS" if bad == 0 else "FAIL %d" % bad)
	quit(bad)
