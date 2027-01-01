class_name Crowd
extends Node3D
## Whoever came to look. They sit on the reef behind the board and to its sides, each half in the colour of its team,
## jump when things go well for theirs, and never touch the rules. They may be sent home in the settings of the picture.

const KINDS := ["fan_crab", "fan_eel", "fan_snail"]
const SHADER := preload("res://game/shaders/crowd.gdshader")
const FLOOR := {"Dark": Color("0c0b14"), "Bone": Color("6f6a78"), "Fan": Color("15131f"), "FanLight": Color.BLACK}
var materials: Array[ShaderMaterial] = []
var cheer := [0.0, 0.0, 0.0, 0.0]   # what they feel now
var target := [0.0, 0.0, 0.0, 0.0]  # and what they are getting to
var left := [0.0, 0.0, 0.0, 0.0]    # how long it lasts
var boards: Array = []              # [sign, team, its height, own beat]
var say: Callable
var quiet := 14.0                   # nobody shouts before this passes
var many := 0
var free := func() -> bool: return quiet <= 0.0     # may anybody shout; over the network the match decides
var chance := func(_about: String) -> float: return randf()

func setup(terrain: BoardTerrain, battle: Battle, speak: Callable) -> void:
	say = speak
	add_to_group("crowds")
	visible = Picture.now.fans > 0
	if terrain.benches.is_empty(): return
	var rng := RandomNumberGenerator.new()
	rng.seed = terrain.warp.seed + 77
	var homes := camps(battle)
	var seats := {}
	var signs := {}
	for at in terrain.benches:
		var high := terrain.height_at(at.x, at.y)
		var team := nearest(homes, at)
		var kind: String = KINDS[rng.randi() % KINDS.size()]
		if not seats.has(kind): seats[kind] = []
		var size := rng.randf_range(0.80, 1.08)
		# They look at the middle of the board, more or less.
		var turn := atan2(at.y, -at.x) + rng.randf_range(-0.35, 0.35)
		seats[kind].append([Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(at.x, high - 0.02, at.y)), team, rng.randf(), rng.randf_range(0.10, 0.30)])
		terrain.tops.append([at, 1.0, high, PackedFloat32Array([1.0, 1.0, 0.9])])
		if signs.get(team, 0) < 3 and at.y < -1.0 and rng.randf() < 0.30:
			signs[team] = signs.get(team, 0) + 1
			hold(Vector3(at.x, high, at.y), team, rng.randf())
	many = terrain.benches.size()
	for kind in seats: fill(kind, seats[kind])

## Where each team starts: that is where its people sit.
static func camps(battle: Battle) -> Array:
	var result := []
	for team in battle.teams:
		var sum := Vector2.ZERO
		var crew: Array = battle.units.filter(func(u): return u.team == team)
		for unit in crew: sum += Hex.to_world(unit.pos)
		result.append(sum / maxi(1, crew.size()))
	return result

static func nearest(homes: Array, at: Vector2) -> int:
	var best := 0
	for team in homes.size(): if homes[team].distance_to(at) < homes[best].distance_to(at): best = team
	return best

func fill(kind: String, seats: Array) -> void:
	var scene := Coat.model(kind)
	var mesh := (scene.find_child("Body", true, false) as MeshInstance3D).mesh.duplicate() as ArrayMesh
	scene.free()
	for index in mesh.get_surface_count():
		var label := mesh.surface_get_material(index).resource_name
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("base", FLOOR[label])
		m.set_shader_parameter("team", 1.0 if label == "Fan" else 0.0)
		m.set_shader_parameter("lit", 1.0 if label == "FanLight" else 0.0)
		mesh.surface_set_material(index, m)
		materials.append(m)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = mesh
	multi.instance_count = seats.size()
	for index in seats.size():
		var one: Array = seats[index]
		multi.set_instance_transform(index, one[0])
		multi.set_instance_color(index, Ui.SIDES[one[1]].srgb_to_linear())
		multi.set_instance_custom_data(index, Color(one[1], one[2], one[3], 0.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.lod_bias = 0.5
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

## A sign of light over somebody's head.
func hold(at: Vector3, team: int, own: float) -> void:
	var one := Sprite3D.new()
	one.texture = Coat.MARKS[Ui.flags[team]]
	one.pixel_size = 0.62 / one.texture.get_width()
	one.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	one.shaded = false
	one.modulate = Color(Ui.SIDES[team], 0.85)
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(one)
	one.position = at + Vector3(0, 1.15, 0)
	boards.append([one, team, one.position.y, own])

func feel(team: int, what: float, seconds: float) -> void:
	if team < 0 or team >= 4: return
	# Joy does not end because of a scratch.
	if left[team] > 0.0 and absf(what) < absf(target[team]): return
	target[team] = what
	left[team] = seconds

## What just happened to `loser`; everybody else likes it.
func rouse(loser: int, teams: int, much: float) -> void:
	for team in teams: feel(team, -much if team == loser else much, 0.9 + 1.3 * much)
	if much < 0.7 or not free.call() or boards.is_empty() or not visible: return
	# The mood first: whoever came back in the middle has other people on the benches.
	var joy: bool = chance.call("mood") * teams >= 1.0
	var fitting := boards.filter(func(b): return (b[1] != loser) == joy)
	if fitting.is_empty(): return
	quiet = randf_range(22.0, 40.0)
	say.call(fitting[mini(int(chance.call("fan") * fitting.size()), fitting.size() - 1)][0], joy)

func watch(event: Dictionary, battle: Battle) -> void:
	var teams := battle.teams
	var whose := func(id: int) -> int:
		var unit := battle.by_id(id)
		return unit.team if unit != null else -1
	match event.type:
		"hurt": rouse(whose.call(event.id), teams, clampf(0.25 + 0.2 * event.amount, 0.0, 0.8))
		"tear": rouse(whose.call(event.id), teams, 0.85)
		"attract": rouse(whose.call(event.victim), teams, 0.7)
		"out", "fall": rouse(whose.call(event.id), teams, 1.0)
		"turn": feel(event.side, 0.35, 1.2)

## The end: the winners do not sit down any more.
func party(winner: int) -> void:
	for team in 4:
		target[team] = 1.0 if team == winner else -0.8
		left[team] = 60.0

func _process(delta: float) -> void:
	if not visible or many == 0: return
	quiet -= delta
	for team in 4:
		left[team] -= delta
		if left[team] <= 0.0: target[team] = 0.0
		cheer[team] = lerpf(cheer[team], target[team], 1.0 - exp(-delta * (9.0 if left[team] > 0.0 else 2.5)))
	var now := Vector4(cheer[0], cheer[1], cheer[2], cheer[3])
	for m in materials: m.set_shader_parameter("cheer", now)
	var time := Time.get_ticks_msec() * 0.001
	for one in boards:
		var joy: float = maxf(0.0, cheer[one[1]])
		one[0].position.y = one[2] + 0.30 * joy * absf(sin(time * 6.0 + one[3] * 6.0)) - 0.35 * maxf(0.0, -cheer[one[1]])
		one[0].modulate.a = 0.62 + 0.38 * joy
