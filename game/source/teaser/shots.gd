extends SceneTree
## One shot of the teaser, played by the real rules on a prepared board. See build.sh.
## SHOT=tear RATE=120 Godot --path . --fixed-fps 120 --write-movie /out/tear/f.png -s res://game/source/teaser/shots.gd
## Blows are filmed at 120 frames, so that build.py can slow them down. LANGUAGE=en films the texts in English.
## TALL=1 films for a phone held upright: a wider lens, the camera further back and the action a little above the middle.

## Only the speech balloons: signs and numbers would spoil a close shot.
class Quiet extends BattleHud:
	func _draw() -> void: draw_comics()

var shot := OS.get_environment("SHOT")
var rate := maxi(1, OS.get_environment("RATE").to_int())
var view: BattleView
var spin := 0.0              # degrees per second
var push := 0.0              # metres per second towards the action
var slide := Vector3.ZERO     # metres per second
var stage: Stage
var told := ""
var tall := OS.get_environment("TALL") == "1"
## What a tall picture needs otherwise than the rest: how many times further the camera stands, how much more from above
## and how much more from the side. Fighters stand one behind the other there, so that both fit in and are big.
const UPRIGHT := {"calm": [1.05, 1.0, -8.0], "motor": [1.3, 1.0, 14.0], "kanji": [1.4, 0.0, 0.0], "boss": [1.2, 2.0, 0.0], "crew": [2.05, 16.0, -8.0], "gear": [1.7, 10.0, 10.0],
	"cafe": [1.1, 4.0, -8.0], "bass": [1.6, 6.0, -14.0], "title": [1.25, 0.0, 0.0], "reef": [1.25, 6.0, -20.0], "vents": [1.25, 6.0, -60.0], "garden": [1.25, 6.0, -35.0], "wreck": [1.25, 6.0, -75.0], "mud": [1.25, 6.0, -45.0], "burrow": [1.3, 4.0, -14.0]}
const MIDDLE := {"motor": 0.25, "fall": -0.45, "plow": -0.45, "snap": -0.3, "toss": 0.4, "lunge": 0.4, "boss": 0.45, "gear": 0.35, "crew": 0.15, "tear": 0.1, "press": -0.1, "slap": -0.15}      # metres to the right
var aside := 0.0

func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	seed(7)
	Words.speak(OS.get_environment("LANGUAGE") if OS.get_environment("LANGUAGE") != "" else "cs")
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	if tall: root.content_scale_size = Vector2i(864, 1536)      # speech balloons for a small screen
	process_frame.connect(tick)
	RenderingServer.frame_pre_draw.connect(dim)
	go.call_deferred()

## Frames are what build.py cuts by.
func note(what: String) -> void: print("MARK %d %s" % [Engine.get_process_frames(), what])

func tick() -> void:
	if stage != null and is_instance_valid(stage):
		var real := 1.0 / rate
		stage.orbit_target += spin * real
		stage.distance_target -= push * real
		stage.focus_target += slide * real
	if view != null and view.hud is Quiet: for one in view.hud.get_children(): one.scale = Vector2.ONE * 0.001      # the buttons show themselves again every frame
	if view != null and view.playing.get("type", "") != told:
		told = view.playing.get("type", "")
		note(told)

## What flies off flashes white, and in slow motion for a whole second. A film should show what it is.
func dim() -> void:
	if view == null: return
	var bright := []
	for one in view.gadgets.values(): if is_instance_valid(one): bright += one.meshes
	for one in view.get_children(): if one is MeshInstance3D and one.top_level: bright.append(one)
	for mesh in bright:
		var much: Variant = mesh.get_instance_shader_parameter("flash")
		if much is float and much > 0.0: mesh.set_instance_shader_parameter("flash", much * 0.15)

func rest(sec: float) -> void:
	for i in int(sec * rate): await process_frame

func idle() -> void:
	while view.busy and not view.over: await process_frame
	if view.hud is Quiet:      # nobody is on turn in a film
		view.selected = null
		view.refresh()
		view.terrain.fade_overlay(0.0)

## crews: for each side [kind, module, cell]; the floor is plain sand but for the holes.
func board(biome: String, crews: Array, holes := [], floor_things := {}, extra := {}) -> void:
	var setup := {"seed": 7, "game": 2, "first": 0, "biome": biome, "crews": crews.map(func(c): return c.map(func(u): return {"kind": u[0], "module": u[1]}))}
	setup.merge(extra, true)
	var b := LevelGen.make(setup)
	for cell in b.cells:
		if Hex.distance(cell, Vector2i.ZERO) <= 3: b.cells[cell] = {"t": "sand", "flow": -1}
	for cell in holes: b.cells[cell] = {"t": "abyss", "flow": -1}
	b.crate = {}
	b.loose = {}
	for cell in floor_things: b.lay(b.add_module(floor_things[cell]), cell)
	for who in crews.size():
		var list: Array = b.units.filter(func(u): return u.team == who and not u.is_charger())
		for i in crews[who].size(): list[i].pos = crews[who][i][2]
	b.fury = [b.fury_full, 0]
	b.take_log()
	open(b)

func open(b: Battle, whole := false) -> void:
	view = BattleView.new()
	root.add_child(view)
	view.comics = false
	view.voice = whole
	view.setup(b, 5)
	view.tempo = 1.0
	stage = view.stage
	for one in [view.halo, view.echo]: one.layers = 0      # they beat by the real clock, which a recording does not keep
	if whole: return
	view.hud.queue_free()
	view.hud = Quiet.new()
	view.hud.view = view
	var layer := CanvasLayer.new()
	view.add_child(layer)
	layer.add_child(view.hud)
	view.terrain.fade_overlay(0.0)

func look(at: Vector3, far: float, tilt: float, turn: float) -> void: glide(at, far, tilt, turn, true)

func man(who: int, index := 0) -> Borg: return view.battle.team(who)[index]

func say(unit: Borg, line: String) -> void: view.hud.speech(view.node_of(unit.id), line)

func act(unit: Borg, weapon: String, at: Vector2i, turn := 0) -> void:
	while view.busy and not view.over: await process_frame
	view.select(unit)
	note("act")
	if not view.issue({"t": "attack", "id": unit.id, "weapon": weapon, "at": at, "turn": turn}): print("REFUSED ", shot, " ", weapon)

func go() -> void:
	root.add_child(Sfx.new())
	print("RATE ", rate)
	await call(shot)
	note("end")
	quit()

# --- the shots -------------------------------------------------------------------------

const FAR := [Vector2i(-4, 3), Vector2i(4, -3), Vector2i(-4, 1), Vector2i(4, -1)]

func calm() -> void:
	board("reef", [[["crab", "weight", Vector2i(0, 0)]], [["shrimp", "", FAR[1]]]])
	look(Vector3(0, 0.4, 0), 5.0, 9.0, 62.0)
	spin = -5.0; push = 0.2
	await rest(0.5); note("in"); await rest(3.5)

func motor() -> void:
	board("reef", [[["lobster", "saw", Vector2i(0, 0)]], [["shrimp", "", FAR[1]]]])
	look(Vector3(0.45, 0.6, 0), 4.9, 8.0, 44.0)
	spin = 9.0; push = 0.6
	await rest(0.5); note("in"); await rest(1.6)
	Sfx.play("chainsaw", 0.0, 1.0)
	var node: BorgActor = view.node_of(man(0).id)
	node.create_tween().tween_property(node, "tremble", 0.35, 0.5)
	node.create_tween().tween_property(node, "swing", 0.7, 0.35)
	stage.shake(0.35)
	view.fx.bubbles(node.position + Vector3(0.6, 0.7, 0), 26, 1.4)
	await rest(2.5)

func tear() -> void:
	board("reef", [[["lobster", "saw", Vector2i(0, 0)], ["shrimp", "battery", Vector2i(-3, 2)]], [["crab", "hammer", Vector2i(1, 0)], ["hermit", "weight", Vector2i(2, -3)]]])
	look(Vector3(0.95, 0.65, 0), 5.9, 14.0, -18.0)
	spin = 7.0
	await rest(0.6)
	await act(man(0), "claw", Vector2i(1, 0))
	await rest(1.55); say(man(1), Words.QUIPS.tear.any[1])
	await idle(); await rest(2.0)

func snap() -> void:
	board("garden", [[["lobster", "battery", Vector2i(-2, 0)], ["crab", "weight", Vector2i(-3, 3)]], [["shrimp", "battery", Vector2i(3, 0)], ["boxer", "", Vector2i(3, -3)]]], [], {Vector2i(0, 0): "harpoon"})
	look(Vector3(1.9, 0.45, 0), 8.4, 16.0, 14.0)
	spin = -7.0
	await rest(0.6)
	view.select(man(0)); note("act")
	view.issue({"t": "move", "id": man(0).id, "to": Vector2i(0, 0)})
	await idle(); await rest(0.1)
	await act(man(0), "claw", Vector2i(3, 0))
	await idle(); await rest(1.5)

func fall() -> void:
	var holes := [Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, -1), Vector2i(2, -1), Vector2i(3, -1), Vector2i(2, 1), Vector2i(1, 1), Vector2i(3, 0)]
	board("wreck", [[["shrimp", "saw", Vector2i(-1, 0)], ["lobster", "saw", Vector2i(-3, 1)]], [["hermit", "weight", Vector2i(0, 0)], ["crab", "", Vector2i(3, -3)]]], holes)
	look(Vector3(0.1, 0.15, 0), 7.8, 25.0, -22.0)
	spin = 9.0
	await rest(0.6)
	await act(man(0), "base", Vector2i(0, 0))
	await idle(); await rest(1.5)

func plow() -> void:
	board("vents", [[["crab", "weight", Vector2i(-2, 0)], ["lobster", "saw", Vector2i(-3, 3)]], [["lobster", "", Vector2i(-1, 0)], ["shrimp", "battery", Vector2i(3, -3)]]])
	look(Vector3(-1.6, 0.5, 0), 6.6, 15.0, -26.0)
	spin = 9.0
	await rest(0.6)
	await act(man(0), "bang", Vector2i(-1, 0))
	await rest(1.2)
	glide(Vector3(1.6, 0.5, 0), 7.8, 17.0, stage.orbit_target - aside)
	await idle(); await rest(1.5)

func boom() -> void:
	board("garden", [[["shrimp", "battery", Vector2i(0, 0)], ["crab", "weight", Vector2i(-4, 4)]], [["crab", "torch", Vector2i(1, 0)], ["lobster", "saw", Vector2i(-1, 1)], ["boxer", "armor", Vector2i(0, -1)]]])
	look(Vector3(0, 0.4, 0), 7.6, 22.0, 24.0)
	spin = -12.0
	await rest(0.6)
	await act(man(0), "bang", Vector2i(1, 0))
	await idle(); await rest(1.5)

func upper() -> void:
	board("reef", [[["boxer", "rocket", Vector2i(0, 0)], ["shrimp", "battery", Vector2i(-4, 3)]], [["hermit", "weight", Vector2i(1, 0)], ["crab", "", Vector2i(3, -3)]]])
	look(Vector3(1.0, 0.95, 0), 6.0, 7.0, -18.0)
	spin = 8.0
	await rest(0.6)
	await act(man(0), "bang", Vector2i(1, 0))
	await idle(); await rest(1.5)

## The plunger pulls whoever shoots it.
func reel() -> void:
	board("reef", [[["fiddler", "plunger", Vector2i(-2, 0)], ["shrimp", "", FAR[0]]], [["crab", "torch", Vector2i(1, 0)], ["hermit", "", FAR[1]]]])
	look(Vector3(-1.4, 0.6, 0), 7.2, 11.0, -16.0)
	spin = 8.0; slide = Vector3(0.95, 0, 0)
	await rest(0.6)
	await act(man(0), "claw", Vector2i(1, 0))
	await idle(); await rest(1.5)

## The catapult throws over the back, here into a chasm.
func toss() -> void:
	var holes := [Vector2i(-1, 0), Vector2i(-2, 0), Vector2i(-1, -1), Vector2i(-2, 1), Vector2i(-1, 1), Vector2i(-3, 1), Vector2i(-3, 0), Vector2i(0, -1)]
	board("wreck", [[["lobster", "catapult", Vector2i(0, 0)], ["shrimp", "", Vector2i(3, 1)]], [["shrimp", "saw", Vector2i(1, 0)], ["crab", "", Vector2i(3, -3)]]], holes)
	look(Vector3(-0.3, 0.6, 0), 8.2, 18.0, 16.0)
	spin = -8.0
	await rest(0.6)
	await act(man(0), "claw", Vector2i(1, 0))
	await idle(); await rest(1.5)

## With a propeller: a blow and away.
func dart() -> void:
	board("vents", [[["crayfish", "propeller", Vector2i(0, 0)], ["shrimp", "", FAR[0]]], [["crab", "hammer", Vector2i(1, 0)], ["hermit", "", FAR[1]]]])
	look(Vector3(0.2, 0.6, 0), 8.0, 15.0, 24.0)
	spin = -8.0
	await rest(0.6)
	await act(man(0), "base", Vector2i(1, 0))
	while view.busy and not view.over: await process_frame
	view.select(man(0)); note("away")
	glide(Vector3(-3.6, 0.7, -1.2), 7.6, 14.0, 4.0)
	if not view.issue({"t": "move", "id": man(0).id, "to": Vector2i(-2, -1)}): print("REFUSED dart away")
	await idle(); await rest(1.5)

## The bass box plays and its friend hits harder. Without the sound: the film has its own music.
func bass() -> void:
	board("garden", [[["crab", "speaker", Vector2i(-1, 0)], ["lobster", "saw", Vector2i(0, 0)], ["fiddler", "", Vector2i(-2, 0)]], [["hermit", "weight", Vector2i(1, 0)], ["shrimp", "", FAR[1]]]])
	look(Vector3(-1.5, 0.75, 0), 5.8, 13.0, -12.0)
	spin = -4.0; push = 0.12
	await rest(0.6)
	view.cheered = 1 << 40      # its own dance keeps the real clock, this one the beat of the film
	var box: Gadget = view.node_of(man(0, 0).id).gadgets.back
	note("in")
	for beat in 14:
		box.running = 1.0
		if beat % 2 == 0: view.fx.wave(box.global_position, Color(1.0, 0.30, 0.75, 0.9), 1.9, 0.35)
		if beat % 4 == 0: view.node_of(man(0, 2).id).cheer()
		if beat % 4 == 2: view.node_of(man(0, 0).id).cheer()
		if beat == 2: act(man(0, 1), "claw", Vector2i(1, 0))
		await rest(0.5)

## One espresso and the whole team is ready to blow up.
func cafe() -> void:
	board("reef", [[["isopod", "weight", Vector2i(-1, 0)], ["shrimp", "", FAR[0]]], [["crab", "", FAR[1]]]], [], {Vector2i(0, 0): "espresso"})
	view.battle.fury = [5, 0]
	view.sync()
	look(Vector3(0.1, 0.45, 0), 5.0, 14.0, -24.0)
	spin = 9.0
	await rest(0.6)
	view.select(man(0)); note("act")
	if not view.issue({"t": "move", "id": man(0).id, "to": Vector2i(0, 0)}): print("REFUSED cafe")
	await idle(); await rest(1.8)

## The game as it is played, with everything a player sees.
func table() -> void:
	var portraits := Portraits.new()
	root.add_child(portraits)
	await portraits.build()
	var b := LevelGen.match_for_two(11, 2, 0, [[{"kind": "crab", "module": "hammer"}, {"kind": "shrimp", "module": "battery"}, {"kind": "lobster", "module": "saw"}], [{"kind": "boxer", "module": "rocket"}, {"kind": "hermit", "module": "armor"}, {"kind": "lobster", "module": "harpoon"}]], "vents")
	var spots := [[Vector2i(-1, 1), Vector2i(-2, 1), Vector2i(-2, 3)], [Vector2i(0, 1), Vector2i(2, -1), Vector2i(1, -2)]]
	for who in 2:
		for i in 3:
			var cell: Vector2i = spots[who][i]
			b.cells[cell] = {"t": "sand", "flow": -1}
			b.loose.erase(cell)
			b.team(who)[i].pos = cell
	b.fury = [5, 3]
	b.take_log()
	open(b, true)
	await rest(3.4)
	view.select(man(0, 0))
	note("in")
	view.arm("claw")
	view.mouse_at = Hex.to_world(Vector2i(0, 1))
	view.look_at_cell(Vector2i(0, 1))
	await rest(1.3)
	view.issue({"t": "attack", "id": man(0, 0).id, "weapon": "claw", "at": Vector2i(0, 1), "turn": 0})
	await idle(); await rest(1.0)

## A floor of the sea with its crews.
func floor_shot(biome: String, turn: float) -> void:
	var b := LevelGen.match_for_two(21, 2, 0, [[{"kind": "crab", "module": "torch"}, {"kind": "boxer", "module": "saw"}, {"kind": "hermit", "module": "rocket"}], [{"kind": "lobster", "module": "mortar"}, {"kind": "shrimp", "module": "eel"}, {"kind": "crab", "module": "magnet"}]], biome)
	b.take_log()
	open(b)
	look(Vector3(0, 0, 0.3), 24.0, 36.0, turn)
	spin = 6.0; push = 1.0
	await rest(0.6); note("in"); await rest(2.4)

func reef() -> void: await floor_shot("reef", -25.0)
func vents() -> void: await floor_shot("vents", 15.0)
func garden() -> void: await floor_shot("garden", -10.0)
func wreck() -> void: await floor_shot("wreck", 30.0)
func mud() -> void: await floor_shot("mud", -20.0)

## In one hole, out the other and right at them, with the town behind.
func burrow() -> void:
	board("mud", [[["shrimp", "saw", Vector2i(-2, 0)], ["crab", "", FAR[0]]], [["lobster", "hammer", Vector2i(2, 0)], ["hermit", "", FAR[1]]]])
	for cell in [Vector2i(-1, 0), Vector2i(1, 0)]: view.battle.cells[cell].hole = true
	var b := view.battle
	view.queue_free()
	await process_frame
	open(b)
	if tall: look(Vector3(-2.0, 0.95, 0), 6.6, 11.0, 20.0)      # too narrow for both holes: the camera goes along
	else: look(Vector3(1.0, 0.95, 0), 8.4, 11.0, 20.0)
	spin = -6.0
	await rest(0.6)
	view.select(man(0)); note("act")
	if not view.issue({"t": "move", "id": man(0).id, "to": Vector2i(-1, 0)}): print("REFUSED burrow")
	if tall:
		await rest(0.4)
		glide(Vector3(2.5, 0.95, 0), 6.6, 11.0, 20.0)
	await idle(); note("out")
	await act(man(0), "claw", Vector2i(2, 0))
	await idle(); await rest(1.5)

## What the pages of the app ask it for, without a line to anybody.
class Pretend extends Node:
	var link := Link.new()
	var battle_view: BattleView
	var scene: Node
	var overlay: Node
	var swapping := false

## The page with the code of the room, a friend comes in. The code is made up.
func code() -> void:
	var page := NetScreen.new()
	page.windows_firewall = false
	var link := Link.new()
	link.hosting = true
	link.room = Online.Room.new()
	link.room.code = "707070707"
	link.room.state = Link.OPEN
	page.link = link
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(page)
	page.scout.hush()
	await rest(1.0); note("in")
	await rest(0.5); link.count = 1
	await rest(0.5); link.count = 2
	await rest(1.2)

## A match with friends far away: they talk while one of them plays. Lines keep the clock of the film.
func chat() -> void:
	var portraits := Portraits.new()
	root.add_child(portraits)
	await portraits.build()
	var b := LevelGen.match_for_two(21, 2, 0, [[{"kind": "crab", "module": "hammer"}, {"kind": "shrimp", "module": "battery"}, {"kind": "lobster", "module": "saw"}], [{"kind": "boxer", "module": "rocket"}, {"kind": "hermit", "module": "armor"}, {"kind": "lobster", "module": "harpoon"}]], "mud")
	var spots := [[Vector2i(0, 0), Vector2i(-2, 1), Vector2i(-2, 3)], [Vector2i(1, 0), Vector2i(2, -1), Vector2i(1, -2)]]
	for who in 2:
		for i in 3:
			var cell: Vector2i = spots[who][i]
			b.cells[cell] = {"t": "sand", "flow": -1}
			b.loose.erase(cell)
			b.team(who)[i].pos = cell
	b.take_log()
	open(b, true)
	var app := Pretend.new()
	app.battle_view = view
	app.link.count = 1
	var talk := Chat.new()
	talk.app = app
	var layer := CanvasLayer.new()
	layer.layer = 5
	root.add_child(layer)
	layer.add_child(talk)
	var said := []
	var tell := func(who: int, what: Dictionary):
		talk.add(who, what)
		said.append([talk.lines[-1], Engine.get_process_frames()])
	process_frame.connect(func(): for one in said: one[0].at = Time.get_ticks_msec() - int((Engine.get_process_frames() - one[1]) * 1000.0 / rate))
	await rest(3.4)
	note("in"); tell.call(1, {"quick": 5})
	await rest(0.5)
	view.select(man(0, 0))
	if not view.issue({"t": "attack", "id": man(0, 0).id, "weapon": "claw", "at": Vector2i(1, 0), "turn": 0}): print("REFUSED chat")
	await rest(1.0); tell.call(1, {"quick": 2})
	await rest(0.6); tell.call(0, {"text": String.chr(Link.EMOJI + 8) + String.chr(Link.EMOJI + 5)})
	await idle(); await rest(2.0)

## The giant and those it came for.
func den() -> void:
	board("vents", [[["crab", "weight", Vector2i(-1, 0)], ["shrimp", "battery", Vector2i(-2, 1)], ["boxer", "saw", Vector2i(-2, -1)]], [["lobster", "saw", Vector2i(1, 0)]]], [], {},
		{"crews": [[{"kind": "crab", "module": "weight"}, {"kind": "shrimp", "module": "battery"}, {"kind": "boxer", "module": "saw"}], [{"kind": "lobster", "module": "saw", "spares": ["armor"], "hp": 10, "strikes": 2, "boss": true}]]})

## First only the signs on its back.
func kanji() -> void:
	den()
	look(Vector3(1.75, 1.1, 0), 3.2, 58.0, -48.0)      # from its head: that is how they are read
	spin = 8.0; push = -0.3
	await rest(0.5); note("in"); await rest(3.0)

func boss() -> void:
	den()
	look(Vector3(1.0, 1.0, 0), 7.7, 10.0, -34.0)
	spin = 6.0; push = 0.5
	await rest(0.5); note("in"); await rest(0.1)
	view.node_of(man(1).id).cheer()
	Sfx.play("chainsaw", 0.0, 0.0, 0.8)
	stage.shake(0.5)
	await rest(3.2)

## The saw at work.
func saw() -> void: await blow("reef", ["lobster", "saw", Vector2i(0, 0)], ["crab", "armor", Vector2i(1, 0)], "claw", 0.75, 5.0, 10.0, -30.0)

## Everybody in a row, each greets as the camera passes.
func crew() -> void:
	var rows := [[], []]      # nobody has nine in one crew
	for i in Defs.BORGS.size():
		var kind: String = Defs.BORGS.keys()[i]
		rows[int(i > 4)].append([kind, ["weight", "battery", "saw", "armor", "rocket", "speaker", "hammer", "catapult", "propeller"][i % 9], Vector2i(i - 3, 1) if i < 5 else Vector2i(i - 6, -1)])
	if tall: for i in 9: rows[int(i > 4)][i % 5][2] = Vector2i(i % 3 - 2 + int(i / 3.0), 2 - 2 * int(i / 3.0))      # three rows of three
	board("garden", rows)
	look(Vector3(0, 0.3, 0.2) if tall else Vector3(-2.9, 0.3, 0.3), 7.6, 19.0, 8.0)
	if tall: spin = -5.0
	else: slide = Vector3(0.95, 0, 0)
	await rest(0.5); note("in")
	for i in Defs.BORGS.size():
		view.node_of(man(int(i > 4), i % 5).id).cheer()
		await rest(0.5)
	await rest(1.4)

## Every module there is.
func gear() -> void:
	var things := {}
	var spots := []
	for r in range(-1, 3): for q in 4: spots.append(Vector2i(q - 1 - int(floor(r / 2.0)) - 1, r))
	for i in Defs.MODULES.size(): things[spots[i]] = Defs.MODULES.keys()[i]
	board("wreck", [[["crab", "", Vector2i(4, -4)]], [["shrimp", "", Vector2i(0, -4)]]], [], things)
	look(Vector3(-1.1, 0.2, 1.7), 10.2, 42.0, -10.0)
	slide = Vector3(0.3, 0, 0); spin = 3.0
	await rest(0.5); note("in"); await rest(5.6)

## KIND and MODULE from outside: how a module is picked up.
func pick() -> void:
	board("reef", [[[OS.get_environment("KIND"), "", Vector2i(-2, 0)], ["shrimp", "", FAR[0]]], [["crab", "", FAR[1]]]], [], {Vector2i(0, 0): OS.get_environment("MODULE")})
	look(Vector3(-0.2, 0.6, 0), 6.0, 14.0, 12.0)
	await rest(0.6)
	while view.busy: await process_frame
	view.select(man(0)); note("act")
	view.issue({"t": "move", "id": man(0).id, "to": Vector2i(0, 0)})
	await idle(); await rest(0.3)

# One blow each, for the quick end.
func blow(biome: String, who: Array, whom: Array, weapon: String, middle: float, far := 6.0, tilt := 12.0, turn := -20.0) -> void:
	board(biome, [[who, ["shrimp", "", FAR[0]]], [whom, ["crab", "", FAR[1]]]])
	look(Vector3(middle, 0.6, 0), far, tilt, turn)
	spin = 12.0
	await rest(0.6)
	await act(man(0), weapon, whom[2])
	await idle(); await rest(0.8)

func hammer() -> void: await blow("reef", ["crab", "hammer", Vector2i(0, 0)], ["lobster", "", Vector2i(1, 0)], "claw", 1.0, 5.6)
func torch() -> void: await blow("wreck", ["lobster", "torch", Vector2i(0, 0)], ["crab", "", Vector2i(1, 0)], "claw", 1.0, 5.6, 9.0, 22.0)
func eel() -> void: await blow("vents", ["shrimp", "eel", Vector2i(0, 0)], ["lobster", "", Vector2i(1, 0)], "claw", 1.0, 5.6, 16.0)
func hook() -> void: await blow("garden", ["boxer", "harpoon", Vector2i(-1, 0)], ["shrimp", "", Vector2i(2, 0)], "claw", 0.9, 9.0, 12.0, 8.0)
func mortar() -> void: await blow("reef", ["hermit", "mortar", Vector2i(-2, 0)], ["crab", "", Vector2i(1, 0)], "claw", 1.6, 5.8, 10.0, -16.0)
func bubble() -> void: await blow("reef", ["lobster", "bubble", Vector2i(-1, 0)], ["crab", "", Vector2i(1, 0)], "claw", 0.2, 6.6, 12.0, 14.0)
func magnet() -> void: await blow("wreck", ["crab", "magnet", Vector2i(-1, 0)], ["shrimp", "battery", Vector2i(1, 0)], "claw", 0.2, 6.6, 12.0, 14.0)
func press() -> void: await blow("reef", ["isopod", "weight", Vector2i(0, 0)], ["crab", "", Vector2i(1, 0)], "bang", 0.9, 5.8)
func lunge() -> void: await blow("garden", ["spiny", "battery", Vector2i(-1, 0)], ["shrimp", "saw", Vector2i(1, 0)], "base", 0.2, 7.4, 12.0, 18.0)
func slap() -> void: await blow("wreck", ["fiddler", "bubble", Vector2i(0, 0)], ["lobster", "", Vector2i(1, 0)], "base", 0.8, 5.8, 11.0, -22.0)
func whirl() -> void: await blow("vents", ["lobster", "saw", Vector2i(0, 0)], ["boxer", "", Vector2i(1, 0)], "bang", 0.6, 5.8, 13.0, 18.0)

## The giant from above in his mission, for the readme.
func giant() -> void:
	var plan: Dictionary = Campaign.MISSIONS.boss
	var ours := [{"kind": "crab", "module": "hammer"}, {"kind": "shrimp", "module": "harpoon"}, {"kind": "boxer", "module": "armor"}]
	var b := LevelGen.make({"mode": "match", "game": 2, "seed": 7, "first": 0, "biome": plan.biome, "goal": plan.goal, "rounds": plan.rounds, "chargers": false, "crews": [ours, plan.foes]})
	var he: Borg = b.units.filter(func(u): return u.boss)[0]
	he.pos = Vector2i(1, 0); he.dir = 3
	b.cells[he.pos] = {"t": "sand", "flow": -1}
	b.take_log()
	open(b)
	var node: BorgActor = view.node_of(he.id)
	view.rings[he.id].visible = false
	for i in int(3.5 * rate):
		node.yaw_target = PI + 1.15; node.swing = 0.35; node.jaw = 0.8
		look(node.position + Vector3(-0.35, 0.5, 0.15), 6.1, 45.0, 0.0)
		await process_frame
	note("in"); await rest(0.2)

# The loops of the web page: somebody loses a saw and somebody else walks away with it.

const AWAY := [Vector2i(-4, 4), Vector2i(4, -4)]      # somebody has to be there, but not in the picture

func glide(at: Vector3, far: float, tilt: float, turn: float, instant := false) -> void:
	if tall:
		if instant: aside = UPRIGHT[shot][2] if shot in UPRIGHT else signf(turn) * 28.0
		var way: Array = UPRIGHT.get(shot, [1.15, 7.0])
		far *= way[0]; tilt += way[1]; turn += aside
		stage.camera.fov = 42.0
		at += Vector3(MIDDLE.get(shot, 0.0), -far * 0.06, 0)
	stage.look_from(at, far, tilt, turn, instant)

func rob(biome: String, thief: Array, owner: Array, side: int, life := 0) -> void:
	var crews := [[], []]
	crews[side] = [thief, [owner[0], "", AWAY[side]]]
	crews[1 - side] = [[owner[0], "saw", owner[1]], [thief[0], "", AWAY[1 - side]]]
	board(biome, crews, [], {}, {"first": side})
	view.battle.fury[side] = view.battle.fury_full
	if life > 0: man(1 - side).hp = life
	view.sync()

func walk(unit: Borg, to: Vector2i) -> void:
	while view.busy and not view.over: await process_frame
	unit.used.clear(); unit.acted = false; unit.steps = 3
	view.select(unit)
	note("walk")
	if not view.issue({"t": "move", "id": unit.id, "to": to}): print("REFUSED ", shot, " walk")
	await idle()

func gloat(unit: Borg) -> void:
	var node: BorgActor = view.node_of(unit.id)
	note("gloat")
	if node.gadgets.has("claw"): node.gadgets.claw.running = 1.0
	node.cheer()
	await rest(1.7)
	if node.gadgets.has("claw"): node.gadgets.claw.running = 0.0

func crab() -> void:
	rob("reef", ["crab", "weight", Vector2i(-2, 0)], ["lobster", Vector2i(-1, 0)], 1)
	look(Vector3(-1.4, 0.7, 0), 10.0, 15.0, -26.0)
	spin = 2.0
	await rest(0.5); note("in"); await rest(1.6)
	await act(man(1), "bang", Vector2i(-1, 0))
	await rest(1.2)
	glide(Vector3(1.8, 0.5, 0), 9.5, 15.0, -14.0)
	await idle()
	glide(Vector3(2.4, 0.75, 0), 5.6, 9.0, 8.0)
	await rest(0.6)
	await gloat(man(1)); await rest(3.0)

func shrimp() -> void:
	rob("garden", ["shrimp", "battery", Vector2i(-1, 0)], ["crab", Vector2i(0, 0)], 0, 1)
	look(Vector3(-0.6, 0.4, 0), 12.0, 22.0, 26.0)
	spin = -2.0
	await rest(0.5); note("in"); await rest(1.6)
	await act(man(0), "bang", Vector2i(0, 0))
	await idle()
	glide(Vector3(0.6, 0.5, 0), 7.4, 12.0, 10.0)
	await walk(man(0), Vector2i(1, 0))
	glide(Vector3(1.8, 0.75, 0), 5.0, 9.0, 24.0)
	await rest(0.6)
	await gloat(man(0)); await rest(3.0)

func title() -> void:
	MenuScreen.wish = {"kind": "lobster", "side": 0}
	var menu := MenuScreen.new()
	root.add_child(menu)
	for layer in menu.get_children().filter(func(n): return n is CanvasLayer): layer.visible = false
	stage = menu.stage
	if tall: look(MenuScreen.LIFT + Vector3(0, 2.3, 0), 9.6, 9.0, 8.0)      # the logo goes above the guest
	await rest(1.5); note("in"); await rest(7.0)
