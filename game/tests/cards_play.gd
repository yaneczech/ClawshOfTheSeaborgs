extends SceneTree
## Every game on offer is picked by a real click and has to open a board: the first two have no crews and no floor to choose.
const App := preload("res://game/app.gd")
var bad := 0

func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	run.call_deferred()

func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1

func settled(app: Node) -> void:
	await process_frame
	while app.swapping: await process_frame
	await create_timer(0.3, true, false, true).timeout

func run() -> void:
	for file in [App.SETTINGS, App.SETTINGS + ".new"]: if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	var app: Node = load("res://game/main.tscn").instantiate()
	root.add_child(app)
	await app.swapped
	await settled(app)
	for card in Defs.CARDS.size():
		app.show_pick()
		await settled(app)
		var pick: PickScreen = root.find_children("*", "PickScreen", true, false)[0]
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT; tap.pressed = true; tap.position = pick.spot(card).get_center()
		pick._gui_input(tap)
		await settled(app)
		var crews := root.find_children("*", "CrewScreen", true, false)
		expect(crews.is_empty() == (card < 2 and app.settings.drivers[1] != -1), "%s opens player setup when necessary" % Defs.CARDS[card])
		if not crews.is_empty():
			crews[0].fight.emit()
			await settled(app)
		expect(app.battle_view != null and app.battle_view.battle != null, "%s opens a board" % Defs.CARDS[card])
	print("CARDS ", "PASS" if bad == 0 else "FAIL")
	quit(bad)
