class_name MenuScreen
extends Node3D
## A tuning bay on the sea floor: every time somebody else stands on the lift and tries modules on.

signal play
signal campaign
signal settings
signal net
signal finds
signal feats
signal train
signal resume
signal learn
var fresh := false        # nobody has played here yet: the first exercise is offered right away
var kept := ""            # the match that waits half done, in words
var mission := ""         # and the mission
var cheat_until := 0
var cheated := "giant"               # whom the code has just let in
func cheer_cheat(kind: String) -> void:
	cheated = kind
	cheat_until = Time.get_ticks_msec() + 5500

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
var spares: Array[Gadget] = []       # in the docks
var pegs: Array[Vector3] = []
var board := WorkBoard.new()
var scan := MeshInstance3D.new()      # a ring of light that measures the guest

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

## The size it has on the guest, wherever it is; see also RobotArm.twist().
func hang(one: Gadget, peg: int) -> void:
	one.worn()
	one.scale *= guest.size
	one.position = docked(one, peg) - one.scale * one.middle()
	one.rotation = Vector3.ZERO

## Where the middle of a module is while it floats in a dock.
func docked(one: Gadget, peg: int) -> Vector3: return pegs[peg] + Vector3(0, 0.0 if one.is_claw() else -0.02, 0)

func furnish() -> void:
	for entry in [["case", Vector3(-2.25, 0, -0.75), 0.35, 0.80], ["case", Vector3(2.35, 0, -0.95), -0.3, 0.80], ["can", Vector3(-1.75, 0, 0.75), 1.0, 0.7]]:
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
	board.position = (find_child("Screen", true, false) as Node3D).global_position
	add_child(board)
	board.show_module(guest.gadgets.claw.kind, 1.0)
	add_child(scan)
	torch.jump(torch.rest)
	grip.jump(grip.rest)

## Dim water outside, cold light from the beam and pink from the side: machines first, colours second.
func light() -> void:
	stage.sun.light_energy = 0.7
	stage.sun.rotation_degrees = Vector3(-38, -150, 0)
	stage.environment.ambient_light_energy = 0.42
	stage.environment.adjustment_contrast = 1.14
	for x in [-1.4, 1.4]:
		var lamp := SpotLight3D.new()
		lamp.position = LIFT + Vector3(x, 3.15, -1.6)
		lamp.light_color = Color("cfe4ff")
		lamp.light_energy = 5.0
		lamp.spot_range = 5.5
		lamp.spot_angle = 58.0
		add_child(lamp)
		lamp.look_at(LIFT + Vector3(x * 0.5, 0.2, -0.7))
	for tube in [[Vector3(-2.3, 1.6, -0.6), "ff2a88", 1.5], [Vector3(2.5, 1.5, -0.5), "ff2a88", 1.3], [Vector3(0, 0.35, 1.65), "26d8ff", 1.1]]:
		var glow := OmniLight3D.new()
		glow.position = LIFT + tube[0]
		glow.light_color = Color(tube[1])
		glow.light_energy = tube[2]
		glow.omni_range = 3.2
		glow.light_specular = 0.0
		add_child(glow)
	var key := SpotLight3D.new()
	key.position = LIFT + Vector3(-1.6, 3.6, 3.6)
	key.light_color = Color("fff4ea")
	key.light_energy = 6.0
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
			fx.light(torch.tip(), Color(0.62, 0.84, 1.0), randf_range(3, 6), 2.2, 0.09)
			await pause(0.07)
			if not is_inside_tree(): return
		fx.bubbles(torch.tip(), 6, 0.6)
		if randf() < 0.5: await torch.reach(torch.rest, 0.7).finished
		if not is_inside_tree(): return

## A ring of light goes up around the guest and down again.
func measure(time := 1.5) -> void:
	if scan.mesh == null:
		var tube := CylinderMesh.new()
		tube.top_radius = 1.12
		tube.bottom_radius = 1.12
		tube.height = 0.16
		tube.radial_segments = 6
		tube.cap_top = false
		tube.cap_bottom = false
		scan.mesh = tube
		scan.material_override = WorkBoard.beam()
		scan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scan.visible = true
	var move := create_tween()
	move.tween_method(func(t: float): scan.position = LIFT + Vector3(0, FLOOR + 0.08 + 1.05 * sin(t * PI), 0), 0.0, 1.0, time)
	move.tween_callback(func(): scan.visible = false)

## Along with the arm: true while the workshop still stands.
func grasp(to: Vector3, time: float) -> bool:
	Sfx.play("motor", 0.07, -16.0)
	await grip.reach(to, time).finished
	return is_inside_tree()

## The other arm keeps trying what suits the guest: old module off, new one on. Three docks, one of them is always free.
func tune() -> void:
	var turn := randi() % 2
	var place := [1, 2]
	var empty := 3
	var up := Vector3(0, 0.12, 0)
	var gate := LIFT + Vector3(0.7, 2.1, -0.6)       # over the guest, clear of everything
	while true:
		await pause(2.6)
		if not is_inside_tree(): return
		var slot: String = ["claw", "back"][turn]
		var old: Gadget = guest.gadgets[slot]
		var fresh := spares[turn]
		board.show_module(fresh.kind, 0.0)
		if not await grasp(guest.gadget_point(slot) + up, 0.8): return
		guest.drop(slot, self)
		grip.hold(old)
		Sfx.play("pop", 0.05, -16.0)
		guest.recoil(Vector3(0, 0, 1))
		fx.sparks(guest.mount_point(slot), Vector3.UP, 14, 0.15)
		board.fill(0.35)
		if not await grasp(gate, 0.45): return
		grip.twist(Quaternion.IDENTITY, 0.7)
		if not await grasp(docked(old, empty) - grip.offset, 0.8): return
		grip.let_go(self)
		if not await grasp(docked(fresh, place[turn]) + up, 0.6): return
		grip.hold(fresh)
		board.fill(0.7)
		if not await grasp(gate, 0.6): return
		grip.twist(guest.mounts[slot].global_basis.get_rotation_quaternion(), 0.55)
		if not await grasp(guest.gadget_point(slot) + up, 0.6): return
		grip.let_go(self)
		# The last bit it clicks in by itself, from wherever the arm has let go.
		var from := (guest.mounts[slot] as Node3D).global_transform.affine_inverse() * fresh.global_transform
		guest.wear(slot, fresh)
		var there := fresh.transform
		fresh.transform = from
		create_tween().tween_property(fresh, "transform", there, 0.12)
		fresh.flash(Color(0.6, 0.95, 1.0), 1.0)
		Sfx.play("snap", 0.04, -13.0)
		fx.sparks(guest.gadget_point(slot), Vector3.UP, 30, 0.2)
		stage.shake(0.12)
		board.fill(1.0)
		var freed: int = place[turn]
		place[turn] = empty
		empty = freed
		spares[turn] = old
		measure()
		if not await grasp(grip.rest, 0.8): return
		# And the guest tries it at once.
		guest.strike(fresh.kind) if slot == "claw" else guest.cheer()
		turn = 1 - turn

## The screen over the docks: what is being fitted and how far it is.
class WorkBoard extends Node3D:
	const WIDE := 1.80
	const TALL := 0.56
	const LINE := Color(0.20, 0.85, 1.0)
	var glass := MeshInstance3D.new()
	var name_of := Label3D.new()
	var icon := Sprite3D.new()
	var look := ShaderMaterial.new()
	var level := 0.0
	func _init() -> void:
		look.shader = Shader.new()
		look.shader.code = """shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform float level = 0.0; uniform vec3 line : source_color = vec3(0.2, 0.85, 1.0);
void fragment() { vec2 p = UV * vec2(1.80, 0.56);
	float grid = max(step(0.96, fract(p.x / 0.08)), step(0.96, fract(p.y / 0.08))) * 0.05;
	float scan = 0.03 + 0.02 * sin(UV.y * 260.0) + 0.05 * smoothstep(0.92, 1.0, fract(-UV.y + TIME * 0.22));
	vec2 bar = (p - vec2(0.62, 0.40)) / vec2(1.08, 0.055);
	float inside = step(0.0, bar.x) * step(bar.x, 1.0) * step(0.0, bar.y) * step(bar.y, 1.0);
	float cell = step(0.18, fract(bar.x * 16.0));
	float lit = inside * cell * (bar.x < level ? 1.0 : 0.14);
	ALBEDO = line * (grid + scan + lit * 1.1); }"""
		var quad := QuadMesh.new()
		quad.size = Vector2(WIDE, TALL)
		glass.mesh = quad
		glass.material_override = look
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(glass)
		icon.position = Vector3(-0.60, 0, 0.01)
		icon.shaded = false
		add_child(icon)
		name_of.position = Vector3(-0.28, 0.07, 0.01)
		name_of.font = Ui.font("head")
		name_of.font_size = 96
		name_of.pixel_size = 0.0021
		name_of.outline_size = 0
		name_of.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_of.modulate = Color("d8f6ff")
		add_child(name_of)
	func show_module(kind: String, part: float) -> void:
		icon.texture = Portraits.of(kind)       # none before the pictures are taken, then the name is enough
		if icon.texture != null: icon.pixel_size = 0.50 / icon.texture.get_height()
		name_of.text = (Words.SHORT[kind] as String).to_upper()
		level = part
		look.set_shader_parameter("level", part)
	func fill(part: float) -> void:
		create_tween().tween_method(func(v: float):
			level = v
			look.set_shader_parameter("level", v), level, part, 0.5)
	static func beam() -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = """shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
void fragment() { float edge = smoothstep(0.42, 0.5, UV.y) * smoothstep(0.54, 0.5, UV.y); ALBEDO = vec3(0.2, 0.85, 1.0) * (edge * 1.2 + 0.10 * (1.0 - abs(UV.y - 0.5) * 2.0)); }"""
		return m

class MenuFace extends Control:
	var menu: MenuScreen
	var news: Chip           # a newer version is out
	func _process(_delta: float) -> void:
		if menu.cheat_until > 0:
			if Time.get_ticks_msec() >= menu.cheat_until: menu.cheat_until = 0
			queue_redraw()
		if news != null or Updates.fresh == "": return
		news = Chip.new(Words.MENU.fresh % Updates.fresh, Vector2.ZERO, Vector2(400, 88), "solid")
		news.sub = Words.MENU.fresh_sub
		news.pressed.connect(func(): OS.shell_open(Updates.PAGE))
		add_child(news)
		arrange()
	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		var y := [24.0]          # from the middle of the window down
		var place := func(chip: Chip, letters: int, action: Callable):
			chip.font_size = letters
			chip.pressed.connect(action)
			chip.set_meta("drop", chip.position.y)
			add_child(chip)
		var add := func(label: String, sub: String, action: Callable):
			var chip := Chip.new(label, Vector2(Ui.EDGE, y[0]), Vector2(460, 104), "solid")
			chip.sub = sub
			chip.hot = get_child_count() == 0
			y[0] += 116.0
			place.call(chip, 48, action)
		var sub: String = Words.MENU.campaign_sub
		if Campaign.exists():
			var begun := Campaign.restore()
			if menu.mission != "": sub = Words.MENU.campaign_on % Story.MISSIONS[menu.mission][0]
			elif not begun.done.is_empty() and not begun.open().is_empty(): sub = Words.MENU.campaign_on % Story.MISSIONS[begun.open()[0]][0]
		# What was left half done comes first.
		if menu.kept != "": add.call(Words.MENU.resume, menu.kept, func(): menu.resume.emit())
		add.call(Words.MENU.campaign, sub, func(): menu.campaign.emit())
		if menu.fresh:
			var learn := Chip.new(Words.MENU.learn, Vector2(Ui.EDGE, y[0]), Vector2(460, 56), "solid")
			y[0] += 68.0
			place.call(learn, 28, func(): menu.learn.emit())
		if menu.kept == "": add.call(Words.MENU.play, Words.MENU.play_sub, func(): menu.play.emit())
		# The rest in pairs.
		var anew := [Words.MENU.anew, func(): menu.play.emit(), 0.5]
		var train := [Words.DRILL.menu, func(): menu.train.emit(), 0.5]
		var net := [Words.MENU.net, func(): menu.net.emit(), 0.5]
		var finds := [Words.FINDS.link % [menu.found, Toy.KINDS.size()], func(): menu.finds.emit(), 0.5]
		var feats := [Words.FEATS.link, func(): menu.feats.emit(), 0.5]
		var help := [Words.MENU.help, func(): menu.settings.emit(), 0.66]
		var quit := [Words.MENU.quit, func(): get_tree().quit(), 0.34]
		var rows := [[train, net], [finds, feats], [help, quit]]
		if menu.kept != "":
			rows = [[anew, net], [train, finds, feats], [help, quit]]
			# Three in a row share what their words leave.
			var words: Array = rows[1].map(func(one): return Ui.wide(one[0], 28, "head"))
			var rest: float = (436.0 - words[0] - words[1] - words[2]) / 3.0
			for i in 3: rows[1][i] = [rows[1][i][0], rows[1][i][1], (words[i] + rest) / 436.0]
		elif menu.fresh: rows = [[train, net], [help, quit]]
		for row in rows:
			var x := Ui.EDGE
			for one in row:
				var wide: float = roundf((460.0 - 12.0 * (row.size() - 1)) * one[2])
				place.call(Chip.new(one[0], Vector2(x, y[0]), Vector2(wide, 56), "quiet"), 28, one[1])
				x += wide + 12.0
			y[0] += 68.0
		arrange()
		resized.connect(arrange)
	func arrange() -> void:
		if news != null: news.position = Vector2(size.x - Ui.EDGE - news.size.x, 56)
		for chip in get_children().filter(func(c): return c != news): chip.position.y = roundf(size.y * 0.5) + chip.get_meta("drop")
		queue_redraw()
	func _draw() -> void:
		Ui.shade(self, Vector2(120, size.y * 0.5), Vector2(980, size.y * 0.95), 0.9)
		var base := roundf(size.y * 0.5) - 62.0
		Ui.logo(self, Vector2(Ui.EDGE - 52, base - 440), 880)
		Ui.text(self, Vector2(Ui.EDGE, base + 40), Words.MOTTO, 28, Ui.PAPER)
		if menu.cheat_until > 0:
			var notice := Rect2(size.x - Ui.EDGE - 580, 150, 580, 148)
			Ui.plate(self, notice, Ui.PANEL, Ui.GOLD, true, 3.0)
			Ui.badge(self, menu.cheated, Rect2(notice.position + Vector2(10, 10), Vector2(128, 128)), 0)
			Ui.text(self, notice.position + Vector2(145, 55), Words.CREW[menu.cheated + "_cheat"], Chip.fit(Words.CREW[menu.cheated + "_cheat"], 36, 420, "head"), Ui.GOLD, "head")
			Ui.block(self, notice.position + Vector2(145, 94), Words.CREW.giant_temporary, 420, 26, Ui.PAPER)
		# Who is being worked on, and what they have on right now.
		var x := size.x - Ui.EDGE
		var y := size.y - 70.0
		Ui.shade(self, Vector2(x - 60, y - 10), Vector2(420, 190), 0.8)
		Ui.text(self, Vector2(x - 500, y - 26), Words.MENU.lift, 24, Ui.MUTED, "body", HORIZONTAL_ALIGNMENT_RIGHT, 500)
		Ui.icon(self, Ui.MARKS[menu.guest.side], Vector2(x - Ui.wide(Words.NAMES[menu.guest.kind], 36, "head") - 30, y - 2), 15, Ui.SIDES[menu.guest.side])
		Ui.text(self, Vector2(x - 500, y + 10), Words.NAMES[menu.guest.kind], 36, Ui.GOLD if menu.guest.side == 0 else Ui.SKY, "head", HORIZONTAL_ALIGNMENT_RIGHT, 500)
