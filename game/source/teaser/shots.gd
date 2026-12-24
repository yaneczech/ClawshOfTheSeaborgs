extends SceneTree
## One shot of the teaser, played by the real rules on a prepared board. See build.sh.
## SHOT=tear Godot --path . --resolution 1920x1080 --fixed-fps 60 --write-movie /out/tear/f.png -s res://game/source/teaser/shots.gd

## Only the speech balloons: signs and numbers would spoil a close shot.
class Quiet extends BattleHud:
	func _draw() -> void: draw_comics()

var shot := OS.get_environment("SHOT")
var view: BattleView
var spin := 0.0              # degrees per second
var push := 0.0              # metres per second towards the action
var stage: Stage
var told := ""

func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	seed(7)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	process_frame.connect(tick)
	go.call_deferred()

## Frames are what build.py cuts by.
func note(what: String) -> void: print("MARK %d %s" % [Engine.get_process_frames(), what])

func tick() -> void:
	if stage != null and is_instance_valid(stage):
		var real := 1.0 / 60.0
		stage.orbit_target += spin * real
		stage.distance_target -= push * real
	if view != null and view.hud is Quiet: for one in view.hud.get_children(): one.scale = Vector2.ONE * 0.001      # the buttons show themselves again every frame
	if view != null and view.playing.get("type", "") != told:
		told = view.playing.get("type", "")
		note(told)

func rest(sec: float) -> void:
	for i in int(sec * 60.0): await process_frame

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

func look(at: Vector3, far: float, tilt: float, turn: float) -> void: stage.look_from(at, far, tilt, turn, true)

func man(who: int, index := 0) -> Borg: return view.battle.team(who)[index]

func say(unit: Borg, line: String) -> void: view.hud.speech(view.node_of(unit.id), line)

func act(unit: Borg, weapon: String, at: Vector2i, turn := 0) -> void:
	view.select(unit)
	note("act")
	if not view.issue({"t": "attack", "id": unit.id, "weapon": weapon, "at": at, "turn": turn}): print("REFUSED ", shot, " ", weapon)

func go() -> void:
	root.add_child(Sfx.new())
	await call(shot)
	note("end")
	quit()

# --- the shots -------------------------------------------------------------------------

const FAR := [Vector2i(-4, 3), Vector2i(4, -3), Vector2i(-4, 1), Vector2i(4, -1)]

func calm() -> void:
	board("reef", [[["crab", "weight", Vector2i(0, 0)]], [["shrimp", "", FAR[1]]]])
	look(Vector3(0, 0.50, 0), 5.4, 13.0, 66.0)
	spin = -7.0; push = 0.25
	await rest(0.5); note("in"); await rest(4.5)

func motor() -> void:
	board("reef", [[["lobster", "saw", Vector2i(0, 0)]], [["shrimp", "", FAR[1]]]])
	look(Vector3(0.35, 0.6, 0), 5.4, 12.0, 38.0)
	spin = 6.0; push = 0.5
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
	look(Vector3(0.9, 0.55, 0), 7.4, 21.0, -14.0)
	spin = 4.0
	await rest(0.6)
	act(man(0), "claw", Vector2i(1, 0))
	await rest(1.55); say(man(1), "Vrať to, mám na to účtenku!")
	await idle(); await rest(2.0)

func snap() -> void:
	board("garden", [[["lobster", "battery", Vector2i(-2, 0)], ["crab", "weight", Vector2i(-3, 3)]], [["shrimp", "battery", Vector2i(3, 0)], ["boxer", "", Vector2i(3, -3)]]], [], {Vector2i(0, 0): "harpoon"})
	look(Vector3(0.6, 0.35, 0), 9.2, 23.0, 10.0)
	spin = -4.0
	await rest(0.6)
	view.select(man(0)); note("act")
	view.issue({"t": "move", "id": man(0).id, "to": Vector2i(0, 0)})
	await idle(); await rest(0.1)
	act(man(0), "claw", Vector2i(3, 0))
	await idle(); await rest(1.5)

func fall() -> void:
	var holes := [Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, -1), Vector2i(2, -1), Vector2i(3, -1), Vector2i(2, 1), Vector2i(1, 1), Vector2i(3, 0)]
	board("wreck", [[["shrimp", "saw", Vector2i(-1, 0)], ["lobster", "saw", Vector2i(-3, 1)]], [["hermit", "weight", Vector2i(0, 0)], ["crab", "", Vector2i(3, -3)]]], holes)
	look(Vector3(0.05, 0.1, 0), 8.8, 29.0, -16.0)
	spin = 5.0
	await rest(0.6)
	act(man(0), "base", Vector2i(0, 0))
	await idle(); await rest(1.5)

func plow() -> void:
	board("vents", [[["crab", "weight", Vector2i(-2, 0)], ["lobster", "saw", Vector2i(-3, 3)]], [["lobster", "", Vector2i(-1, 0)], ["shrimp", "battery", Vector2i(3, -3)]]])
	look(Vector3(-1.4, 0.4, 0), 8.6, 24.0, -20.0)
	spin = 6.0
	await rest(0.6)
	act(man(0), "bang", Vector2i(-1, 0))
	await rest(1.2)
	stage.look_from(Vector3(2.4, 0.4, 0), 9.6, 24.0, stage.orbit_target)
	await idle(); await rest(1.5)

func boom() -> void:
	board("garden", [[["shrimp", "battery", Vector2i(0, 0)], ["crab", "weight", Vector2i(-4, 4)]], [["crab", "torch", Vector2i(1, 0)], ["lobster", "saw", Vector2i(-1, 1)], ["boxer", "armor", Vector2i(0, -1)]]])
	look(Vector3(0, 0.3, 0), 9.8, 32.0, 18.0)
	spin = -6.0
	await rest(0.6)
	act(man(0), "bang", Vector2i(1, 0))
	await idle(); await rest(1.5)

func upper() -> void:
	board("reef", [[["boxer", "rocket", Vector2i(0, 0)], ["shrimp", "battery", Vector2i(-4, 3)]], [["hermit", "weight", Vector2i(1, 0)], ["crab", "", Vector2i(3, -3)]]])
	look(Vector3(1.2, 0.9, 0), 8.0, 14.0, -12.0)
	spin = 5.0
	await rest(0.6)
	act(man(0), "bang", Vector2i(1, 0))
	await idle(); await rest(1.5)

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
	spin = 14.0; push = 1.6
	await rest(0.6); note("in"); await rest(2.0)

func reef() -> void: await floor_shot("reef", -25.0)
func vents() -> void: await floor_shot("vents", 15.0)
func garden() -> void: await floor_shot("garden", -10.0)
func wreck() -> void: await floor_shot("wreck", 30.0)

func boss() -> void:
	board("vents", [[["crab", "weight", Vector2i(-1, 0)], ["shrimp", "battery", Vector2i(-2, 1)], ["boxer", "saw", Vector2i(-2, -1)]], [["lobster", "saw", Vector2i(1, 0)]]], [], {},
		{"crews": [[{"kind": "crab", "module": "weight"}, {"kind": "shrimp", "module": "battery"}, {"kind": "boxer", "module": "saw"}], [{"kind": "lobster", "module": "saw", "spares": ["armor"], "hp": 10, "strikes": 2, "boss": true}]]})
	look(Vector3(1.1, 0.8, 0), 8.0, 9.0, -30.0)
	spin = 5.0; push = 0.9
	await rest(0.5); note("in"); await rest(0.7)
	view.node_of(man(1).id).cheer()
	Sfx.play("chainsaw", 0.0, 0.0, 0.8)
	stage.shake(0.5)
	await rest(3.2)

func title() -> void:
	MenuScreen.wish = {"kind": "lobster", "side": 0}
	var menu := MenuScreen.new()
	root.add_child(menu)
	for layer in menu.get_children().filter(func(n): return n is CanvasLayer): layer.visible = false
	stage = menu.stage
	await rest(1.5); note("in"); await rest(7.0)
