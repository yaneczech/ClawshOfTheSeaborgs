class_name Town
extends Node3D
## The night town around the tunnels: four quarters with dark rock between them, each of one colour, and cables from one to another.
## Most of it is dark. What shines most is the repair shop with the crab on the roof, and it is always where the cards leave it free.

const HIGH := {"tower": 2.9, "spire": 3.6, "block": 2.45, "reactor": 1.85, "lair": 1.15, "diner": 2.2, "sign": 1.45, "sign_b": 1.75, "sign_c": 1.7}
const REACH := {"tower": 0.76, "spire": 0.50, "block": 0.66, "reactor": 1.0, "lair": 0.72, "diner": 1.75, "sign": 0.5, "sign_b": 0.35, "sign_c": 0.42}
const TONES := {"P": Color("ff2a88"), "C": Color("18c8ff")}
const DOOR := Color("ffb070")
## [colour, middle, how far it spreads, what stands there]; written for the crab on the right, otherwise all of it is turned over.
## The first one has its own place. Pink is kept away from the board: the reach of the rivals is drawn in it.
const QUARTERS := [
	["P", Vector2(8.6, -5.9), Vector2(3.6, 2.2), ["diner", "tower", "spire", "sign_b", "lair", "block", "tower", "sign_c", "block", "spire", "lair"], Vector2(5.95, -6.0)],
	["C", Vector2(-8.4, -5.9), Vector2(3.6, 2.2), ["reactor", "tower", "spire", "sign_b", "block", "sign", "tower", "block", "spire", "lair", "sign_c"], Vector2(-5.9, -6.2)],
	["C", Vector2(10.2, 0.6), Vector2(2.5, 3.6), ["lair", "sign_c", "block", "sign_b", "lair", "tower", "sign", "lair", "spire", "block", "sign_b", "tower"], Vector2.INF],
	["P", Vector2(-10.4, 0.6), Vector2(2.5, 3.6), ["lair", "sign", "block", "sign_c", "lair", "tower", "sign_b", "lair", "spire", "block", "sign_b", "tower"], Vector2.INF],
]
const ROADS := [
	[Vector2(-5.4, -6.6), Vector2(-3.4, -7.25), Vector2(0.0, -7.35), Vector2(3.4, -7.25), Vector2(5.0, -6.8)],
	[Vector2(7.2, -5.2), Vector2(8.3, -3.9), Vector2(8.9, -2.4), Vector2(9.6, -0.6)],
	[Vector2(-6.9, -5.4), Vector2(-8.2, -3.9), Vector2(-9.0, -2.3), Vector2(-9.7, -0.5)],
]
const GLARE := 9.0
var terrain: BoardTerrain
var board: PackedVector2Array         # the middles of its fields
var side := 1.0                      # where the crab is
var houses := []                     # [kind, colour, where, size, how far it reaches]
var claw: Node3D
var cables: ShaderMaterial
var late := AudioServer.get_output_latency()      # slow to ask, so only once

func over(at: Vector2) -> Vector2: return Vector2(at.x * side, at.y)

## Would it hide a part of the board, however the camera turns around it?
func hides(at: Vector2, high: float, reach: float) -> bool:
	high += maxf(0.0, terrain.height_at(at.x, at.y))
	for orbit in [-70, -35, 0, 35, 70]:
		var back := -Vector2(sin(deg_to_rad(orbit)), cos(deg_to_rad(orbit)))
		for part in 5:
			var spot := at + back * high * 0.78 * part / 4.0
			var near := 0.80 + reach * (0.75 if part == 0 else 0.45)
			for cell in board: if cell.distance_squared_to(spot) < near * near: return true
	return false

func plan(ground: BoardTerrain, rng: RandomNumberGenerator, right: bool) -> void:
	terrain = ground
	board = PackedVector2Array(terrain.battle.cells.keys().map(func(c): return Hex.to_world(c)))
	side = 1.0 if right else -1.0
	for quarter in QUARTERS:
		var first := true
		for kind in quarter[3]:
			for tries in 90:
				var size := rng.randf_range(1.0, 1.35) * (1.0 - tries * 0.004)
				var at := over(quarter[1] + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * quarter[2])
				if first and quarter[4] != Vector2.INF:
					at = over(quarter[4])
					size = 1.0
				var reach: float = REACH[kind] * size
				if not (first and quarter[4] != Vector2.INF):
					if houses.any(func(h): return at.distance_to(h[2]) < h[4] + reach): continue
					if terrain.nooks.values().any(func(n): return terrain.crowds(at, n, size)): continue
					if hides(at, HIGH[kind] * size, reach): continue
				houses.append([kind, quarter[0], at, size, reach])
				break
			first = false

## The crowd sits neither in a house nor where it could not see over one.
func taken(at: Vector2, more := 0.2) -> bool:
	return houses.any(func(h): return absf(at.x - h[2].x) < h[4] + more and h[2].y - at.y > -h[4] - more and h[2].y - at.y < h[4] + more + HIGH[h[0]] * h[3] * 0.4)

func raise(put: Callable, rng: RandomNumberGenerator) -> void:
	var lit: Array[Vector2] = []
	for house in houses:
		var at: Vector2 = house[2]
		var facing := clampf(-at.x * 0.05, -0.55, 0.55) + rng.randf_range(-0.10, 0.10)
		if house[0] == "diner":
			facing = -side * 0.16
			add_child(shop(at, facing))
			shine(at, DOOR, Vector3(0, 0.7, 1.7), 3.0, 2.6)
		else: put.call(house[0] + ":" + house[1], at, house[3], 0.05, facing)
		if house[0] in ["sign", "lair"] or lit.any(func(l): return at.distance_to(l) < 3.6) or lit.size() == 7: continue
		lit.append(at)
		shine(at + Vector2(signf(at.x) * (1.6 if house[0] == "diner" else 0.3), 0), TONES[house[1]], Vector3(0, 0.9, 1.6), 4.6, GLARE)
	cables = ShaderMaterial.new()
	cables.shader = preload("res://game/shaders/wire.gdshader")
	for i in ROADS.size(): lay(ROADS[i].map(over), i)

func shop(at: Vector2, facing: float) -> Node3D:
	var node := Coat.model("diner")
	node.position = Vector3(at.x, terrain.height_at(at.x, at.y) - 0.05, at.y)
	node.rotation.y = facing
	for one: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in one.mesh.get_surface_count(): one.set_surface_override_material(i, paint(one.mesh.surface_get_material(i).resource_name, "P"))
	claw = node.find_child("Claw", true, false)
	terrain.tops.append([at, 1.0, node.position.y, BoardTerrain.outline(node.find_child("Body", true, false).mesh)])
	return node

## Signs and panes have the colour of their quarter.
static func paint(label: String, tone: String) -> Material: return Coat.scenery(label + tone if label in ["Sign", "Pane"] else label)

func shine(at: Vector2, tint: Color, off: Vector3, room: float, power: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = tint
	lamp.light_energy = power
	lamp.omni_range = room
	lamp.light_specular = 0.25          # tin roofs would go white
	lamp.position = Vector3(at.x, terrain.height_at(at.x, at.y), at.y) + off
	add_child(lamp)

## A bundle of cables over the rocks. UV.x is the way along, 0 to 1; UV.y goes around; COLOR says which one carries the light.
func lay(points: Array, number: int) -> void:
	var curve := Curve2D.new()
	for i in points.size():
		var bend: Vector2 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		curve.add_point(points[i], -bend, bend)
	var many := int(curve.get_baked_length() / 0.14)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strand in 3:
		var thick: float = [0.075, 0.095, 0.060][strand]
		var way: Array[Vector3] = []
		for i in many + 1:
			var at := curve.sample_baked(curve.get_baked_length() * i / many)
			var next := curve.sample_baked(minf(curve.get_baked_length(), curve.get_baked_length() * i / many + 0.1))
			at += (next - at).orthogonal().normalized() * ((strand - 1) * 0.20 + sin(i * 0.31 + strand * 2.0 + number) * 0.06)
			way.append(Vector3(at.x, maxf(terrain.height_at(at.x, at.y), (terrain.height_at(at.x - 0.15, at.y) + terrain.height_at(at.x + 0.15, at.y)) * 0.5) + thick * 0.6, at.y))
		for i in many:
			for k in 7:
				for corner in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					var j: int = i + corner[0]
					var ahead := (way[mini(j + 1, many)] - way[maxi(j - 1, 0)]).normalized()
					var across := ahead.cross(Vector3.UP).normalized()
					var angle: float = (k + corner[1]) * TAU / 7.0
					var out := across * cos(angle) + across.cross(ahead) * sin(angle)
					tool.set_normal(out)
					tool.set_uv(Vector2(float(j) / many, (k + corner[1]) / 7.0))
					tool.set_color(Color(1.0 if strand == 1 else 0.0, 0, 0))
					tool.add_vertex(way[j] + out * thick)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = cables
	add_child(node)

## The town keeps time with its song, 120 beats a minute: light runs through the cables once in a bar, and once in four the big claw of the crab cuts twice.
## Without the song, or for whoever wants a calm picture, nothing moves.
func _process(_delta: float) -> void:
	var now := -1.0
	if not Stage.calm and Sfx.me != null and Sfx.me.song == "music_mud" and Sfx.me.music.playing:
		now = maxf(0.0, Sfx.me.music.get_playback_position() + AudioServer.get_time_since_last_mix() - late)
	cables.set_shader_parameter("bar", now * 0.5)
	if claw == null: return
	var beat := fposmod(now, 8.0)
	var part := fmod(beat, 1.0)
	var gape := smoothstep(0.0, 0.7, part) * (1.0 - smoothstep(0.88, 1.0, part)) * 0.42 if now >= 0.0 and beat < 2.0 else 0.0
	claw.basis = Basis(Vector3(0, cos(deg_to_rad(34)), sin(deg_to_rad(34))), -gape)
