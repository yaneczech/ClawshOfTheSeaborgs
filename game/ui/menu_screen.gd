class_name MenuScreen
extends Node3D
## A workshop on the sea floor: every time somebody else stands on the lift and gets tuned.

signal play
signal campaign
signal settings
signal net
signal finds
signal train
signal speak(language: String)
var found := 0            # how many toys of the reef were poked
const FLOOR := 0.225
const LIFT := Vector3(2.35, 0, 0)
static var last := ""        # never the same guest twice in a row
static var wish := {}        # tests may ask for {kind, side}
var stage := Stage.new()
var terrain := BoardTerrain.new()
var fx := Fx.new()
var guest := BorgActor.new()
var torch := RobotArm.new()
var grip := RobotArm.new()
var spares: Array[Gadget] = []       # hanging on the wall
var pegs: Array[Vector3] = []

func _ready() -> void:
	add_child(stage)
	var battle := Battle.new()
	battle.cells = LevelGen.plain()
	terrain.calm = true
	add_child(terrain)
	terrain.build(battle, 12)
	terrain.fade_overlay(0.0)
	add_child(fx)
	var garage := Coat.model("garage")
	garage.position = LIFT
	add_child(garage)
	Coat.dress(garage, "garage", 0)
	for i in 4: pegs.append((garage.find_child("Peg_%d" % i, true, false) as Node3D).global_position)
	invite()
	furnish()
	light()
	stage.drift = 7.0
	stage.look_from(LIFT + Vector3(-1.62, 1.12, 0), 9.6, 9.0, 8.0, true)
	var layer := CanvasLayer.new()
	add_child(layer)
	var face := MenuFace.new()
	face.menu = self
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(face)
	weld()
	tune()

func invite() -> void:
	var kinds := Defs.BORGS.keys().filter(func(k): return k != last)
	var kind: String = wish.get("kind", kinds.pick_random())
	last = kind
	guest.ground = func(_x, _z): return FLOOR
	add_child(guest)
	guest.setup(kind, wish.get("side", randi() % 2))
	guest.position = LIFT + Vector3(0, FLOOR, 0.05)
	guest.yaw = randf_range(-0.55, -0.25)
	guest.yaw_target = guest.yaw
	guest.plant_all()
	# One claw and one back module are on, the other two hang on the wall.
	var claws := Defs.MODULES.keys().filter(func(m): return Defs.MODULES[m].slot == "claw")
	var backs := Defs.MODULES.keys().filter(func(m): return Defs.MODULES[m].slot == "back")
	claws.shuffle()
	backs.shuffle()
	guest.wear("claw", Gadget.new().setup(claws[0]))
	guest.wear("back", Gadget.new().setup(backs[0]))
	for i in 2:
		var spare := Gadget.new().setup([claws, backs][i][1])
		add_child(spare)
		hang(spare, 1 + i)
		spares.append(spare)

func hang(one: Gadget, peg: int) -> void:
	one.worn()
	one.position = place_on(one, peg)
	one.rotation = Vector3.ZERO

func place_on(one: Gadget, peg: int) -> Vector3:
	return pegs[peg] + (Vector3(-0.5 if peg == 3 else -0.95, 0.02, 0) if one.is_claw() else Vector3(0.05, -0.10, 0.05))

func furnish() -> void:
	for entry in [["crate", Vector3(-2.15, 0, -1.35), 0.3, 0.85], ["crate", Vector3(2.35, 0, -1.3), -0.2, 0.75], ["tire", Vector3(-2.0, 0, -0.45), 0.6, 0.62], ["can", Vector3(-1.55, 0, 0.75), 1.0, 0.7]]:
		var thing := Coat.model(entry[0])
		add_child(thing)
		Coat.dress(thing)
		var at: Vector3 = LIFT + entry[1]
		thing.position = Vector3(at.x, terrain.stand_height(at.x, at.z), at.z)
		thing.rotation.y = entry[2]
		thing.scale = Vector3.ONE * entry[3]
	for entry in [[torch, "robot_torch", Vector3(-1.45, 0, -1.25)], [grip, "robot_grip", Vector3(1.40, 0, -1.30)]]:
		add_child(entry[0])
		entry[0].position = LIFT + entry[2]
		entry[0].setup(entry[1])
	torch.rest = LIFT + Vector3(-0.95, 1.85, -0.35)
	grip.rest = LIFT + Vector3(0.95, 2.05, -0.75)
	torch.jump(torch.rest)
	grip.jump(grip.rest)

## Dim water outside, warm lamps inside: machines first, colours second.
func light() -> void:
	stage.sun.light_energy = 0.9
	stage.sun.rotation_degrees = Vector3(-38, -150, 0)
	stage.environment.ambient_light_energy = 0.34
	stage.environment.adjustment_contrast = 1.16
	for x in [-1.5, 0.0, 1.5]:
		var lamp := SpotLight3D.new()
		lamp.position = LIFT + Vector3(x, 2.85, -1.62)
		lamp.light_color = Color("ffcf8e")
		lamp.light_energy = 5.0
		lamp.spot_range = 5.5
		lamp.spot_angle = 52.0
		add_child(lamp)
		lamp.look_at(LIFT + Vector3(x * 0.6, 0.2, -0.5))
	var key := SpotLight3D.new()
	key.position = LIFT + Vector3(-1.6, 3.6, 3.6)
	key.light_color = Color("fff0d8")
	key.light_energy = 6.5
	key.spot_range = 9.0
	key.spot_angle = 24.0
	Picture.shadow(key)
	add_child(key)
	key.look_at(LIFT + Vector3(0, 0.6, 0))

func pause(seconds: float) -> void: await get_tree().create_timer(seconds, false).timeout

## Short welds here and there on the shell.
func weld() -> void:
	while true:
		await pause(randf_range(0.7, 1.6))
		if not is_inside_tree(): return
		var way := Basis(Vector3.UP, guest.yaw)
		var spot := guest.position + way * Vector3(randf_range(-0.40, -0.10), 0.0, -0.22) * guest.size + Vector3(0, randf_range(0.70, 0.78) * guest.size, 0)
		await torch.reach(spot, 0.6).finished
		if not is_inside_tree(): return
		for i in randi_range(5, 10):
			torch.jump(spot + way * Vector3(i * 0.012, 0, 0))
			fx.sparks(torch.tip(), Vector3(-0.3, 0.8, 0.6).normalized(), 9, 0.10)
			fx.light(torch.tip(), Color(0.62, 0.84, 1.0), randf_range(5, 11), 2.6, 0.09)
			await pause(0.07)
			if not is_inside_tree(): return
		fx.bubbles(torch.tip(), 6, 0.6)
		if randf() < 0.5: await torch.reach(torch.rest, 0.7).finished
		if not is_inside_tree(): return

## The other arm keeps trying what suits the guest: old module off, new one on.
func tune() -> void:
	var turn := randi() % 2
	while true:
		await pause(3.2)
		if not is_inside_tree(): return
		var slot: String = ["claw", "back"][turn]
		var peg := 1 + turn
		var empty := 3           # the old module waits there until its place is free
		var old: Gadget = guest.gadgets[slot]
		var fresh := spares[turn]
		await grip.reach(guest.gadget_point(slot) + Vector3(0, 0.12, 0), 0.8).finished
		if not is_inside_tree(): return
		guest.drop(slot, self)
		grip.hold(old)
		Sfx.play("pop", 0.05, -16.0)
		guest.recoil(Vector3(0, 0, 1))
		fx.sparks(guest.mount_point(slot), Vector3.UP, 14, 0.15)
		await grip.reach(LIFT + Vector3(0.7, 2.1, -0.6), 0.45).finished
		if not is_inside_tree(): return
		await grip.reach(pegs[empty] + Vector3(0, 0.15, 0.1), 0.8).finished
		if not is_inside_tree(): return
		grip.let_go(self)
		hang(old, empty)
		await grip.reach(pegs[peg] + Vector3(0, 0.15, 0.1), 0.6).finished
		if not is_inside_tree(): return
		grip.hold(fresh)
		await grip.reach(LIFT + Vector3(0.7, 2.1, -0.6), 0.6).finished
		if not is_inside_tree(): return
		await grip.reach(guest.gadget_point(slot) + Vector3(0, 0.12, 0), 0.6).finished
		if not is_inside_tree(): return
		grip.let_go(self)
		guest.wear(slot, fresh)
		fresh.flash(Color(1.0, 0.95, 0.7), 1.0)
		Sfx.play("snap", 0.04, -13.0)
		fx.sparks(guest.gadget_point(slot), Vector3.UP, 30, 0.2)
		stage.shake(0.12)
		create_tween().tween_property(old, "position", place_on(old, peg), 0.5).set_trans(Tween.TRANS_CUBIC)
		spares[turn] = old
		await grip.reach(grip.rest, 0.8).finished
		if not is_inside_tree(): return
		# And the guest tries it at once.
		guest.strike(fresh.kind) if slot == "claw" else guest.cheer()
		turn = 1 - turn

class MenuFace extends Control:
	var menu: MenuScreen
	var news: Chip           # a newer version is out
	var finds: Chip
	var tongue: Chip         # the other language, in its own words
	func _process(_delta: float) -> void:
		if news != null or Updates.fresh == "": return
		news = Chip.new(Words.MENU.fresh % Updates.fresh, Vector2.ZERO, Vector2(400, 88), "solid")
		news.sub = Words.MENU.fresh_sub
		news.pressed.connect(func(): OS.shell_open(Updates.PAGE))
		add_child(news)
		arrange()
	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		var y := [24.0]          # from the middle of the window down
		var add := func(label: String, sub: String, primary: bool, action: Callable):
			var chip := Chip.new(label, Vector2(Ui.EDGE, y[0]), Vector2(460, 104) if primary else Vector2(300, 56), "solid" if primary else "link")
			chip.sub = sub
			chip.hot = primary and get_child_count() == 0
			if primary: chip.font_size = 48
			y[0] += 116.0 if primary else 54.0
			chip.pressed.connect(action)
			chip.set_meta("drop", chip.position.y)
			add_child(chip)
		var sub: String = Words.MENU.campaign_sub
		if Campaign.exists():
			var begun := Campaign.restore()
			if not begun.done.is_empty() and not begun.open().is_empty(): sub = Words.MENU.campaign_on % Story.MISSIONS[begun.open()[0]][0]
		add.call(Words.MENU.campaign, sub, true, func(): menu.campaign.emit())
		add.call(Words.MENU.play, Words.MENU.play_sub, true, func(): menu.play.emit())
		add.call(Words.DRILL.menu, "", false, func(): menu.train.emit())
		add.call(Words.MENU.net, "", false, func(): menu.net.emit())
		add.call(Words.MENU.help, "", false, func(): menu.settings.emit())
		add.call(Words.MENU.quit, "", false, func(): get_tree().quit())
		finds = Chip.new(Words.FINDS.link % [menu.found, Toy.KINDS.size()], Vector2.ZERO, Vector2(200, 56), "link")
		finds.caption = finds.caption
		finds.pressed.connect(func(): menu.finds.emit())
		add_child(finds)
		var other: String = Words.LANGUAGES.keys()[1 - Words.LANGUAGES.keys().find(Words.language)]
		tongue = Chip.new(Words.LANGUAGES[other], Vector2.ZERO, Vector2(120, 56), "link")
		tongue.caption = tongue.caption
		tongue.pressed.connect(func(): menu.speak.emit(other))
		add_child(tongue)
		arrange()
		resized.connect(arrange)
	func arrange() -> void:
		if news != null: news.position = Vector2(size.x - Ui.EDGE - news.size.x, 56)
		finds.position = Vector2(size.x - Ui.EDGE - finds.size.x, 56 if news == null else 160)
		tongue.position = finds.position - Vector2(tongue.size.x + 48, 0)
		for chip in get_children().filter(func(c): return c not in [news, finds, tongue]): chip.position.y = roundf(size.y * 0.5) + chip.get_meta("drop")
		queue_redraw()
	func _draw() -> void:
		Ui.shade(self, Vector2(120, size.y * 0.5), Vector2(980, size.y * 0.95), 0.9)
		var base := roundf(size.y * 0.5) - 62.0
		Ui.logo(self, Vector2(Ui.EDGE - 52, base - 440), 880)
		Ui.text(self, Vector2(Ui.EDGE, base + 40), Words.MOTTO, 28, Ui.PAPER)
		Ui.shade(self, (tongue.position + finds.position + finds.size) * 0.5, Vector2(340, 80), 0.8)
		# Who is being worked on, and what they have on right now.
		var x := size.x - Ui.EDGE
		var y := size.y - 70.0
		Ui.shade(self, Vector2(x - 60, y - 10), Vector2(420, 190), 0.8)
		Ui.text(self, Vector2(x - 500, y - 26), Words.MENU.lift, 24, Ui.MUTED, "body", HORIZONTAL_ALIGNMENT_RIGHT, 500)
		Ui.icon(self, Ui.MARKS[menu.guest.side], Vector2(x - Ui.wide(Words.NAMES[menu.guest.kind], 36, "head") - 30, y - 2), 15, Ui.SIDES[menu.guest.side])
		Ui.text(self, Vector2(x - 500, y + 10), Words.NAMES[menu.guest.kind], 36, Ui.GOLD if menu.guest.side == 0 else Ui.SKY, "head", HORIZONTAL_ALIGNMENT_RIGHT, 500)
