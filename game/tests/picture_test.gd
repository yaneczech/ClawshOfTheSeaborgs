extends SceneTree
## Graphics settings in the real game: what is clicked must reach the picture, and be there after a restart.
## DIR=/out also saves pictures.
const App := preload("res://game/app.gd")
var out := OS.get_environment("DIR")
var bad := 0
var app: Node
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1
func wait(seconds: float) -> void: await create_timer(seconds, true, false, true).timeout
func shot(label: String) -> void:
	if out == "": return
	await wait(0.5)
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/p_%s.jpg" % [out, label], 0.9)
func press(code: int, alt := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code; event.keycode = code; event.alt_pressed = alt; event.pressed = true
	root.push_input(event)
	await process_frame
func click(chip: Chip, left := false) -> void:
	var at := chip.get_global_rect().position + Vector2(20.0 if left else chip.size.x - 20.0, chip.size.y * 0.5)
	var move := InputEventMouseMotion.new()
	move.position = at; move.global_position = at
	root.push_input(move, true)
	await process_frame
	root.push_input(move, true)
	for down in [true, false]:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT; tap.pressed = down; tap.position = at; tap.global_position = at
		root.push_input(tap, true)
	await process_frame
func saved() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(App.SETTINGS)).picture

func run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	if FileAccess.file_exists(App.SETTINGS): DirAccess.remove_absolute(App.SETTINGS)
	Picture.take({"window": -7, "fps": 99, "scale": "x", "edges": 1e9})
	expect(Picture.now.window == 0 and Picture.now.fps == 4 and Picture.now.scale == 0 and Picture.now.edges == 3, "a damaged file brings nothing impossible")
	Picture.start = 2
	expect(Picture.take({}).window == 2, "the game starts on the whole screen")
	expect(Picture.take({"window": 0.0}).window == 2, "also when an older version wrote down a window nobody chose")
	expect(Picture.take({"window": 0.0, "chosen": 1.0}).window == 0, "but a chosen window stays")
	Picture.take({})
	Picture.apply(root)
	await wait(2.5)
	expect(Picture.full(root), "and it really fills the screen")
	Picture.start = 0
	Picture.take({})
	Picture.apply(root)
	await wait(2.5)
	expect(not Picture.full(root), "the tests stay in a window")
	Picture.take({})
	for index in Picture.PRESETS.size():
		Picture.now.merge(Picture.PRESETS[index], true)
		expect(Picture.preset() == index, "preset %d knows itself" % index)
	# Saving: a file cut in half loses nothing.
	var path := "user://test_store.json"
	Store.write(path, {"a": 1})
	expect(Store.read(path).get("a") == 1.0 and not FileAccess.file_exists(path + Store.ASIDE), "what is written can be read")
	DirAccess.rename_absolute(path, path + Store.ASIDE)
	expect(Store.exists(path) and Store.read(path).get("a") == 1.0, "a change of names cut short loses nothing")
	FileAccess.open(path, FileAccess.WRITE).store_string("{\"a\"")
	expect(Store.read(path).get("a") == 1.0, "nor does half a file")
	FileAccess.open(path, FileAccess.WRITE).store_string("{\"a\": 0}")
	expect(Store.read(path).get("a") == 1.0, "when the old one could not be replaced, the new one counts")
	for one in [path, path + Store.ASIDE]: DirAccess.remove_absolute(one)
	expect(Store.read(path).is_empty() and not Store.exists(path), "nothing is nothing")
	expect(Picture.fitted(Vector2i(1600, 900), Vector2i(1920, 1040)) == Vector2i(1600, 900) and Picture.fitted(Vector2i(1600, 900), Vector2i(1366, 728)).y < 700, "the window fits on a small screen")
	# Which version is newer, and what a broken answer does.
	for pair in [["v0.2", "0.1", true], ["v0.10", "0.9", true], ["0.1", "0.1", false], ["v0.1.1", "0.1", true], ["0.1", "0.1.0", false], ["v0.9", "1.0", false], ["novinka", "0.1", false], ["v1.-2", "0.1", false], ["", "0.1", false]]:
		expect(Updates.newer(pair[0], pair[1]) == pair[2], "%s against %s" % [pair[0], pair[1]])
	for answer in ["", "[]", "{", '{"tag_name": 7}', '{"message": "Not Found"}', '{"tag_name": "<b>9</b>"}']: Updates.hear(answer, "0.1")
	expect(Updates.fresh == "", "a broken answer announces nothing")
	Updates.hear('{"tag_name": "v0.2"}', "0.1")
	expect(Updates.fresh == "0.2", "a newer version is announced")
	app = load("res://game/main.tscn").instantiate()
	root.add_child(app)
	await app.swapped
	await wait(1.0)
	expect(Picture.preset() == 2 and not Picture.full(root), "the game starts as before: high quality, in a window")
	await shot("news")
	app.show_pause(true)
	await process_frame
	await shot("pause")
	var pause: PauseScreen = app.overlay
	expect(pause.news_chip.visible, "new versions can be switched off")
	# The game from Microsoft Store neither asks nor offers it.
	Updates.store = true
	app.close_pause()
	app.show_pause(true)
	await process_frame
	await process_frame
	pause = app.overlay
	expect(not pause.news_chip.visible, "the store looks after new versions itself")
	await shot("store")
	Updates.store = false
	app.close_pause()
	app.show_pause(true)
	await process_frame
	app.show_graphics()
	await process_frame
	var page: PictureScreen = app.graphics
	await shot("menu")
	var stage: Stage = get_nodes_in_group("stages")[0]
	await click(page.chips.preset)
	expect(Picture.preset() == 3 and root.msaa_3d == Viewport.MSAA_8X, "the right side of a dial goes up")
	await shot("best")
	for i in 3: await click(page.chips.preset, true)
	expect(Picture.preset() == 0 and root.msaa_3d == Viewport.MSAA_DISABLED and is_equal_approx(root.scaling_3d_scale, 0.7) and not stage.environment.ssao_enabled and not stage.attributes.dof_blur_far_enabled, "the left side goes down and the scene follows")
	await shot("low")
	await click(page.chips.glow)
	expect(not stage.environment.glow_enabled and Picture.preset() < 0 and page.chips.preset.caption == Words.PICTURE.own, "a change of one's own is no preset")
	await click(page.chips.shadows, true)
	expect(get_nodes_in_group("shadows").size() == 2 and get_nodes_in_group("shadows").all(func(light): return not light.shadow_enabled), "no light throws a shadow")
	await click(page.chips.vsync)
	expect(DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED, "the picture does not wait for the monitor")
	await click(page.chips.fps)
	expect(Engine.max_fps == 30, "no more than 30 frames")
	await wait(2.5)      # the engine reports whole seconds, and the first one still remembers the faster picture
	expect(Engine.get_frames_per_second() <= 32, "and there are %d" % Engine.get_frames_per_second())
	Picture.now.scale = 0
	Picture.now.edges = 1
	Picture.apply(root)
	Picture.tire(root, 1.0 / 30.0)
	expect(root.scaling_3d_scale == 1.0, "a limit is no slowness")
	Picture.tire(root, 1.0 / 15.0)
	expect(root.scaling_3d_scale < 1.0, "a slow computer draws less")
	for i in 3: Picture.tire(root, 1.0 / 15.0)
	expect(root.scaling_3d_scale >= Picture.LOWEST and root.msaa_3d == Viewport.MSAA_DISABLED, "a very slow one gives up smooth edges too")
	Picture.apply(root)
	expect(root.scaling_3d_scale == 1.0 and root.msaa_3d == Viewport.MSAA_2X, "new settings start afresh")
	Picture.now.edges = 0
	Picture.apply(root)
	Picture.tire(root, 1.0 / 15.0)
	await press(KEY_F11)
	await wait(2.5)
	expect(Picture.full(root) and Picture.now.window == 2 and int(saved().window) == 2, "F11 fills the screen and is remembered")
	expect(page.chips.window.caption == Words.PICTURE.window[2], "and the page knows")
	await shot("full")
	await press(KEY_ENTER, true)
	await wait(2.5)
	expect(not Picture.full(root) and int(saved().window) == 0, "Alt+Enter goes back to a window")
	await click(page.chips.window)
	await wait(2.5)
	expect(Picture.full(root) and Picture.now.window == 2, "so does the dial, without borderless on a Mac")
	await click(page.chips.window, true)
	await wait(2.5)
	expect(not Picture.full(root), "and back")
	await press(KEY_ESCAPE)
	expect(app.graphics == null and app.overlay != null and app.overlay.visible, "Escape returns to the page before")
	await press(KEY_ESCAPE)
	expect(app.overlay == null, "and once more to the menu")
	# After a restart, and in a match.
	var before: Dictionary = Picture.now.duplicate()
	Picture.take({})
	app.load_settings()
	expect(Picture.now == before, "a restart brings the same picture")
	app.show_match()
	await app.swapped
	await wait(2.0)
	var fresh: Stage = app.battle_view.stage
	expect(not fresh.sun.shadow_enabled and not fresh.environment.glow_enabled, "a new match looks as chosen")
	var view: BattleView = app.battle_view
	while view.busy: await process_frame
	var side: int = view.battle.side
	await press(KEY_ENTER, true)
	await wait(2.5)
	expect(view.battle.side == side and Picture.full(root), "Alt+Enter in a match does not end the turn")
	await press(KEY_ENTER, true)
	await wait(2.5)
	app.show_pause()
	app.show_graphics()
	await shot("match")
	app.close_pause()
	await process_frame
	expect(app.graphics == null and app.battle_view.hud.visible and not app.battle_view.paused, "closing the pause closes both")
	# The match ends under an open pause, and the player leaves.
	app.show_pause()
	view.battle.winner = 0
	view.pace = 0.05
	view.conclude()
	await wait(1.0)
	expect(app.scene == view and not app.swapping, "a match does not end behind the pause")
	app.overlay.leave.emit()
	await app.swapped
	await wait(1.0)
	expect(app.scene is MenuScreen, "and leaving it leads to the menu")
	if FileAccess.file_exists(App.SETTINGS): DirAccess.remove_absolute(App.SETTINGS)
	print("PICTURE ", "PASS" if bad == 0 else "FAILED %d" % bad)
	quit(bad)
