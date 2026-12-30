class_name BoardTerrain
extends Node3D
## The sea floor: sand inside a ring of reef, the abyss, whatever grows and lies around, and overlays.

const HALF := Vector2(17.0, 13.0)
const RES := 0.095
const DEPTH := 3.6

var battle: Battle
var warp := FastNoiseLite.new()
var rough := FastNoiseLite.new()
var material := ShaderMaterial.new()
var map_image := Image.create(32, 16, false, Image.FORMAT_RGBA8)
var mark_image := Image.create(32, 16, false, Image.FORMAT_RGBA8)
var map_texture: ImageTexture
var mark_texture: ImageTexture
var heights := PackedFloat32Array()
var columns := 0
var rows := 0
var sampled := []
var level_cache := {}
var lines := BoardLines.new()
var stands := false               # room for a crowd, see Crowd; what grows there gives way
var benches: Array[Vector2] = []
var town: Town                    # around the tunnels
var calm := false                 # a scene without a board: no grid, no landmarks in the way

## What every floor looks like: ground colours, what stands for a rock, what grows close and far away.
const LOOKS := {
	"reef": {"rock": ["reef"], "ground": {},
		"near": ["stone_a", "coral_a", "coral_b", "coral_brain", "sponge", "polyps", "ruffle", "seagrass", "pebble", "pebble", "starfish", "scallop"],
		"far": [["stone_a", 0.05, 1.3], ["stone_b", 0.05, 1.3], ["stone_c", 0.05, 1.3], ["polyps", 0.14, 1.15], ["fan", 0.09, 1.0], ["ruffle", 0.10, 1.1], ["coral_a", 0.09, 1.05], ["coral_b", 0.09, 1.05], ["coral_brain", 0.05, 1.1], ["sponge", 0.07, 1.0], ["kelp", 0.10, 0.95], ["seagrass", 0.12, 1.05]],
		"props": []},
	"vents": {"rock": ["basalt"], "ground": {"sand_dark": Vector3(0.046, 0.042, 0.054), "sand_light": Vector3(0.128, 0.112, 0.118), "stone_tint": Vector3(0.32, 0.28, 0.46), "growth": Vector3(0.085, 0.075, 0.045), "crust": Vector3(0.10, 0.075, 0.07), "ember": 0.75},
		"near": ["basalt", "basalt", "pebble", "pebble", "sponge"],
		"far": [["basalt", 0.16, 1.1], ["basalt_b", 0.20, 1.1], ["sponge", 0.05, 0.9], ["polyps", 0.05, 0.9], ["fan", 0.06, 1.0], ["vent", 0.03, 1.2]],
		"props": [["vent", Vector2(-8.8, -4.6), 1.7], ["vent", Vector2(9.0, -5.2), 1.9]]},
	"garden": {"rock": ["reef"], "ground": {"sand_dark": Vector3(0.108, 0.086, 0.088), "sand_light": Vector3(0.212, 0.166, 0.152), "stone_tint": Vector3(0.70, 0.56, 1.02), "growth": Vector3(0.05, 0.12, 0.16), "crust": Vector3(0.38, 0.06, 0.26)},
		"near": ["coral_a", "coral_b", "polyps", "polyps", "ruffle", "sponge", "seagrass", "seagrass", "starfish", "scallop", "pebble"],
		"far": [["anemone", 0.05, 1.2], ["polyps", 0.20, 1.2], ["fan", 0.12, 1.1], ["ruffle", 0.14, 1.2], ["coral_a", 0.11, 1.15], ["coral_b", 0.11, 1.15], ["coral_brain", 0.05, 1.2], ["sponge", 0.07, 1.1], ["seagrass", 0.12, 1.2], ["stone_b", 0.03, 1.2]],
		"props": [["anemone", Vector2(-8.9, -4.6), 2.0], ["anemone", Vector2(9.0, -4.8), 1.8]]},
	"wreck": {"rock": ["engine", "drums"], "ground": {"sand_dark": Vector3(0.092, 0.102, 0.108), "sand_light": Vector3(0.205, 0.200, 0.172), "stone_tint": Vector3(0.56, 0.74, 0.76), "growth": Vector3(0.14, 0.065, 0.025)},
		"near": ["pebble", "pebble", "stone_a", "seagrass", "drums", "crate", "scallop", "sponge"],
		"far": [["drums", 0.05, 0.95], ["engine", 0.03, 1.2], ["crate", 0.06, 0.9], ["kelp", 0.16, 1.05], ["seagrass", 0.16, 1.1], ["stone_a", 0.08, 1.3], ["stone_c", 0.07, 1.3], ["polyps", 0.07, 1.0], ["ruffle", 0.05, 1.0], ["fan", 0.05, 1.0]],
		"props": [["ribs", Vector2(-9.4, -4.4), 1.35], ["ribs", Vector2(-2.6, -8.6), 1.5], ["ribs", Vector2(9.2, -5.4), 1.4], ["ribs", Vector2(-10.6, 2.0), 1.1]]},
	# A town at night: the board lies in it like a square, and everything that shines stays around.
	"mud": {"rock": ["ore"], "ground": {"sand_dark": Vector3(0.062, 0.067, 0.070), "sand_light": Vector3(0.134, 0.140, 0.140), "stone_tint": Vector3(0.30, 0.50, 0.56), "growth": Vector3(0.018, 0.070, 0.075), "crust": Vector3(0.03, 0.05, 0.07)},
		"near": ["pebble", "pebble", "seagrass"],
		"far": [["seagrass", 0.05, 0.9]],
		"town": true,
		"props": []},
}
const FLAT := ["pebble", "starfish", "scallop", "seagrass", "can"]
var smokers := {}                 # cell -> {glow, smoke, heat} of the vents

static var texture_cache := {}

## Cached: 2D draw commands keep only the RID, so somebody has to own the texture.
static func load_texture(label: String) -> Texture2D:
	if texture_cache.has(label): return texture_cache[label]
	for ending in [".jpg", ".png"]:
		var path: String = "res://game/assets/textures/" + label + ending
		if ResourceLoader.exists(path):
			texture_cache[label] = load(path)
			return texture_cache[label]
	return null

func build(state: Battle, scenery_seed: int) -> void:
	battle = state
	warp.seed = scenery_seed
	warp.frequency = 0.55
	rough.seed = scenery_seed + 9
	rough.frequency = 0.9
	rough.fractal_octaves = 4
	material.shader = Coat.noise(preload("res://game/shaders/terrain.gdshader"))
	for label in ["soil_n", "cliff", "cliff_n"]: material.set_shader_parameter(label, load_texture(label))
	var tones: Dictionary = LOOKS[battle.biome].ground
	for key in tones: material.set_shader_parameter(key, tones[key])
	map_texture = ImageTexture.create_from_image(map_image)
	mark_texture = ImageTexture.create_from_image(mark_image)
	material.set_shader_parameter("board_map", map_texture)
	material.set_shader_parameter("board_mark", mark_texture)
	grow()
	if not calm: pick_nooks(scenery_seed)
	if town != null: town.queue_free()
	town = null
	if not calm and LOOKS[battle.biome].has("town"):
		town = Town.new()
		add_child(town)
		var rng := RandomNumberGenerator.new()
		rng.seed = scenery_seed + 31
		town.plan(self, rng, nooks.anchor.x < 0.0)      # the anchor is on the other side
	if stands: pick_benches(scenery_seed)
	decorate(scenery_seed)
	lines.terrain = self
	add_child(lines)
	clear_overlay()
	push_overlay()

## The reef around the board is what everybody crashes into; towards the camera it stays low.
func cell_height(cell: Vector2i) -> float:
	if battle.cells.has(cell): return 0.0
	var at := Hex.to_world(cell)
	var away := maxf(0.0, at.length() - 7.4)
	var back := clampf(-at.y * 0.16, -0.75, 0.9)
	return maxf(0.30, 0.85 + back + rough.get_noise_2d(at.x * 0.4, at.y * 0.4) * 1.3 - maxf(0.0, away - 3.0) * 0.14)

## Returns height, stone, current, nearness of the abyss, on the board.
func sample(x: float, z: float) -> Array:
	var p := Vector2(x + warp.get_noise_2d(x, z) * 0.13, z + warp.get_noise_2d(x + 40.0, z) * 0.13)
	var home := Hex.from_world(p)
	var total := 0.0
	var h := 0.0
	var stone := 0.0
	var stream := 0.0
	var hole := 0.0
	var on := 0.0
	for index in 7:
		var cell := home if index == 6 else home + Hex.DIRS[index]
		var weight := exp(-7.5 * p.distance_to(Hex.to_world(cell)))
		weight *= weight
		total += weight
		h += level_cache.get(cell, 0.4) * weight
		if battle.cells.has(cell):
			on += weight
			var data: Dictionary = battle.cells[cell]
			if data.t == "abyss": hole += weight
			elif data.t == "rock": stone += weight
			if data.flow >= 0: stream += weight
		else: stone += weight
	h /= total
	stone /= total
	stream /= total
	hole /= total
	on /= total
	h += rough.get_noise_2d(x * 1.6, z * 1.6) * (0.05 + stone * 0.26) + rough.get_noise_2d(x * 5.0, z * 5.0) * stone * 0.10 - stream * 0.05
	h -= smoothstep(0.34, 0.86, hole) * (DEPTH + rough.get_noise_2d(x * 2.0, z * 2.0) * 0.8)
	return [h, clampf(stone + smoothstep(0.2, 0.5, hole), 0.0, 1.0), stream, smoothstep(0.05, 0.5, hole), on]

## One row of the floor. Rows are independent, so all cores work on them.
func sample_row(j: int) -> void:
	var high := PackedFloat32Array()
	var points := PackedVector3Array()
	var tints := PackedColorArray()
	high.resize(columns)
	points.resize(columns)
	tints.resize(columns)
	for i in columns:
		var s := sample(i * RES - HALF.x, j * RES - HALF.y)
		high[i] = s[0]
		points[i] = Vector3(i * RES - HALF.x, s[0], j * RES - HALF.y)
		tints[i] = Color(s[1], s[2], s[3], s[4])
	sampled[j] = [high, points, tints]

func slope_row(j: int) -> void:
	var row := PackedVector3Array()
	row.resize(columns)
	for i in columns:
		var k := j * columns + i
		var left := heights[k - 1] if i > 0 else heights[k]
		var right := heights[k + 1] if i < columns - 1 else heights[k]
		var up := heights[k - columns] if j > 0 else heights[k]
		var down := heights[k + columns] if j < rows - 1 else heights[k]
		row[i] = Vector3(left - right, RES * 2.0, up - down).normalized()
	sampled[j] = row

func index_row(j: int) -> void:
	var row := PackedInt32Array()
	if j < rows - 1:
		for i in columns - 1:
			var k := j * columns + i
			row.append_array([k, k + 1, k + columns, k + 1, k + columns + 1, k + columns])
	sampled[j] = row

func on_all_cores(job: Callable) -> void:
	sampled.resize(rows)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(job, rows, -1, true))

static var net := PackedInt32Array()           # which points make triangles: the same for every floor
static var along := PackedFloat32Array()       # and the tangents

func grow() -> void:
	columns = int(HALF.x * 2.0 / RES) + 1
	rows = int(HALF.y * 2.0 / RES) + 1
	for r in range(-16, 17):
		for q in range(-26, 27): level_cache[Vector2i(q, r)] = cell_height(Vector2i(q, r))
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	on_all_cores(sample_row)
	for row in sampled:
		heights.append_array(row[0])
		vertices.append_array(row[1])
		colors.append_array(row[2])
	on_all_cores(slope_row)
	for row in sampled: normals.append_array(row)
	if net.is_empty():
		on_all_cores(index_row)
		for row in sampled: net.append_array(row)
		var row := PackedFloat32Array()
		for i in columns: row.append_array([1.0, 0.0, 0.0, 1.0])
		for j in rows: along.append_array(row)
	sampled.clear()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = along
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = net
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	add_child(instance)

func height_at(x: float, z: float) -> float:
	var u := clampf((x + HALF.x) / RES, 0.0, columns - 1.001)
	var v := clampf((z + HALF.y) / RES, 0.0, rows - 1.001)
	var i := int(u)
	var j := int(v)
	var k := j * columns + i
	return lerpf(lerpf(heights[k], heights[k + 1], u - i), lerpf(heights[k + columns], heights[k + columns + 1], u - i), v - j)

## Where feet and shadows go; nobody stands in the abyss, they only fly over it.
func stand_height(x: float, z: float) -> float: return maxf(height_at(x, z), -0.08)

# --- places for toys ------------------------------------------------------------

## Parts of the reef that neither the board nor the panels cover when the whole board is seen.
const NOOKS := [Rect2(-7.4, -5.6, 1.9, 2.2), Rect2(5.5, -5.6, 1.9, 2.2), Rect2(-10.2, -2.0, 1.7, 3.2), Rect2(8.5, -2.0, 1.7, 3.2), Rect2(-6.2, 3.4, 0.9, 1.0), Rect2(5.3, 3.4, 1.3, 1.0)]
var nooks := {}                   # toy -> where it is

func pick_nooks(scenery_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = scenery_seed + 5
	var kinds := ["shell", "can", "star", "tire", "urchin"]
	var left := [2, 3, 4, 5]
	# The anchor is tall, so it stands behind; one of the others gets the second place there.
	var back := rng.randi() % 2
	left.append(1 - back)
	nooks.anchor = flattest(NOOKS[back], rng)
	for kind in kinds:
		var place: int = left.pop_at(rng.randi() % left.size())
		var area: Rect2 = NOOKS[place]
		if place < 2 and LOOKS[battle.biome].has("town"): area.position.x += 2.3 * signf(area.position.x)      # the crab has its shop here
		nooks[kind] = flattest(area, rng)

## Where somebody can sit and see: one row away from the board, on ground that is not too steep, not in front of a toy.
const FANS := 84
func pick_benches(scenery_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = scenery_seed + 77
	for tries in 4000:
		if benches.size() >= FANS: break
		var at := Vector2(rng.randf_range(-11.8, 11.8), rng.randf_range(-8.8, 3.4))
		var least := INF
		for cell in battle.cells: least = minf(least, Hex.to_world(cell).distance_squared_to(at))
		if least < 1.9 or least > 17.0 or is_board(at): continue
		if nooks.values().any(func(n): return n.distance_to(at) < 1.1 or crowds(at, n, 0.5)): continue
		if benches.any(func(other): return other.distance_to(at) < 0.62): continue
		if town != null and town.taken(at): continue
		var high := height_at(at.x, at.y)
		if range(6).any(func(i): return absf(height_at(at.x + cos(i * TAU / 6.0) * 0.2, at.y + sin(i * TAU / 6.0) * 0.2) - high) > 0.20): continue
		benches.append(at)

func flattest(area: Rect2, rng: RandomNumberGenerator) -> Vector2:
	var best := area.get_center()
	var least := INF
	for tries in 60:
		var at := area.position + Vector2(rng.randf(), rng.randf()) * area.size
		var middle := height_at(at.x, at.y)
		var steep := 0.0
		for i in 8:
			var beside := at + Vector2.from_angle(i * TAU / 8.0) * 0.55
			steep = maxf(steep, absf(height_at(beside.x, beside.y) - middle) + (9.0 if battle.cells.has(Hex.from_world(beside)) else 0.0))
		if steep < least:
			least = steep
			best = at
	return best

## Would it stand in the way of a toy? More room is needed in front of it, where the camera looks from.
func crowds(at: Vector2, nook: Vector2, size: float) -> bool:
	var off := at - nook
	return absf(off.x) < 0.65 + size * 0.45 and off.y > -0.60 - size * 0.4 and off.y < 0.95 + size * 0.75

var tops := []                    # what stands around: [where, size, foot, outline]

## The highest thing around a place. Whoever swims above it hits nothing.
func roof(at: Vector2, room: float) -> float:
	var high := height_at(at.x, at.y)
	for i in 8:
		var beside := at + Vector2.from_angle(i * TAU / 8.0) * room
		high = maxf(high, height_at(beside.x, beside.y))
	for one in tops:
		var ring := int(maxf(0.0, at.distance_to(one[0]) - room) / one[1] / RING)
		if ring < one[3].size(): high = maxf(high, one[2] + one[3][ring] * one[1])
	return high

func is_board(at: Vector2) -> bool: return battle.cells.has(Hex.from_world(at))

## How high a shape reaches this far from its middle and beyond: a kelp is tall but thin.
const RING := 0.12
static func outline(mesh: ArrayMesh) -> PackedFloat32Array:
	var rings := PackedFloat32Array()
	for index in mesh.get_surface_count():
		for spot: Vector3 in mesh.surface_get_arrays(index)[Mesh.ARRAY_VERTEX]:
			var ring := int(Vector2(spot.x, spot.z).length() / RING)
			while rings.size() <= ring: rings.append(0.0)
			rings[ring] = maxf(rings[ring], spot.y)
	for ring in range(rings.size() - 2, -1, -1): rings[ring] = maxf(rings[ring], rings[ring + 1])
	return rings

func decorate(scenery_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = scenery_seed
	var look: Dictionary = LOOKS[battle.biome]
	var batches := {}
	var put := func(label: String, at: Vector2, size: float, sunk := 0.04, facing := INF) -> bool:
		if not battle.cells.has(Hex.from_world(at)) and nooks.values().any(func(n): return crowds(at, n, size)): return false
		if not benches.is_empty() and benches.any(func(b): return absf(b.x - at.x) < 0.22 + size * 0.36 and at.y - b.y > -0.2 - size * 0.3 and at.y - b.y < 0.35 + size * 0.55): return false
		if not batches.has(label): batches[label] = []
		batches[label].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU if facing == INF else facing).scaled(Vector3.ONE * size), Vector3(at.x, height_at(at.x, at.y) - sunk * size, at.y)))
		return true
	for cell in battle.cells:
		if battle.has(cell, "vent"): add_vent(cell)
		elif battle.cells[cell].t == "rock": put.call(look.rock[rng.randi() % look.rock.size()], Hex.to_world(cell), rng.randf_range(0.92, 1.0), 0.10)
		if battle.has(cell, "anemone"): put.call("anemone", Hex.to_world(cell), 1.0, -0.05)
		if battle.has(cell, "hole"): put.call("den", Hex.to_world(cell), 1.0, 0.0)
	if town != null: town.raise(put, rng)
	for tries in 1500:
		var at := Vector2(rng.randf_range(-16, 16), rng.randf_range(-12.4, 11))
		var cell := Hex.from_world(at)
		if battle.cells.has(cell):
			# Only small things, and only in the corners of cells: the board has to stay readable.
			if battle.cells[cell].t != "sand" or battle.has(cell, "anemone") or battle.has(cell, "hole") or battle.cells[cell].flow >= 0 or at.distance_to(Hex.to_world(cell)) < 0.72 or rng.randf() < 0.72: continue
			var roll := rng.randf()
			put.call("pebble" if roll < 0.55 else ("seagrass" if roll < 0.80 else ("scallop" if roll < 0.92 else "starfish")), at, rng.randf_range(0.14, 0.26))
			continue
		if town != null and town.houses.any(func(h): return at.distance_to(h[2]) < h[4] + 0.35): continue
		var edge := range(6).any(func(d): return battle.cells.has(Hex.neighbor(cell, d)))
		var near := at.y > 5.5            # between the camera and the board
		var roll := rng.randf()
		if edge or near:
			var pick: String = look.near[rng.randi() % look.near.size()]
			var size := rng.randf_range(0.35, 0.72)
			if near: size *= 0.8
			if pick in ["pebble", "starfish", "scallop"]: size *= 0.8
			put.call(pick, at, size)
		else:
			for one in look.far:
				roll -= one[1]
				if roll > 0.0: continue
				if one[0] != "kelp" or at.y < -4.0: put.call(one[0], at, one[2] * rng.randf_range(0.65, 1.38), 0.12)
				break
	if not calm:
		for one in look.props: put.call(one[0], one[1], one[2], 0.2 if one[0] in ["anchor", "ribs"] else 0.04)
	# The toys jump up now and then.
	for kind in nooks: tops.append([nooks[kind], 1.0, height_at(nooks[kind].x, nooks[kind].y), PackedFloat32Array([1.3, 1.3, 1.3, 1.3, 1.3, 1.3])])
	for label in batches:
		var tone: String = label.get_slice(":", 1) if ":" in label else ""
		var scene := Coat.model(label.get_slice(":", 0))
		var source := scene.find_child("Body", true, false) as MeshInstance3D
		var mesh := source.mesh.duplicate() as ArrayMesh
		for index in mesh.get_surface_count(): mesh.surface_set_material(index, Town.paint(mesh.surface_get_material(index).resource_name, tone))
		var shape := outline(mesh)
		for place: Transform3D in batches[label]:
			# Only what stands around the board; the duck never comes elsewhere.
			if place.origin.z < 3.0: tops.append([Vector2(place.origin.x, place.origin.z), place.basis.get_scale().x, place.origin.y, shape])
		scatter(mesh, batches[label], label not in FLAT)
		scene.free()

## One batch is drawn whole and all of it equally fine. So the sea floor is cut into squares, large pieces apart from small ones:
## what is out of the picture is left out, and what is small on the screen gets fewer triangles.
const SQUARE := 7.0
func scatter(mesh: ArrayMesh, places: Array, shadow: bool) -> void:
	var squares := {}
	for place: Transform3D in places:
		var key := Vector3i(floori(place.origin.x / SQUARE), floori(place.origin.z / SQUARE), 0 if place.basis.get_scale().x < 0.6 else 1)
		if not squares.has(key): squares[key] = []
		squares[key].append(place)
	for key in squares:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = squares[key].size()
		var largest := 0.0
		for index in squares[key].size():
			multi.set_instance_transform(index, squares[key][index])
			largest = maxf(largest, squares[key][index].basis.get_scale().x)
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.lod_bias = 0.3 * minf(1.0, largest)
		if not shadow: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

# --- vents -------------------------------------------------------------------

func add_vent(cell: Vector2i) -> void:
	var at := Hex.to_world(cell)
	var rock := Coat.model("vent")
	add_child(rock)
	rock.position = Vector3(at.x, 0.0, at.y)
	rock.rotation.y = cell.x * 1.3 + cell.y
	var smoke := GPUParticles3D.new()
	smoke.amount = 70
	smoke.lifetime = 2.6
	smoke.preprocess = 2.6
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 9.0
	m.initial_velocity_min = 0.7
	m.initial_velocity_max = 1.4
	m.gravity = Vector3(0.10, 0.35, 0)
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.20
	smoke.process_material = m
	smoke.draw_pass_1 = Fx.bubble_mesh(0.15)
	smoke.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 7, 4))
	smoke.position = rock.position + Vector3(0, 0.95, 0)
	add_child(smoke)
	var heat := OmniLight3D.new()
	heat.light_color = Color("ff6a22")
	heat.omni_range = 2.6
	heat.position = rock.position + Vector3(0, 1.25, 0)
	add_child(heat)
	smokers[cell] = {"glow": Coat.dress(rock), "smoke": smoke, "heat": heat, "power": 0.0}

## A round before the blow the vents bubble and glow.
func _process(delta: float) -> void:
	for cell in smokers:
		var one: Dictionary = smokers[cell]
		one.power = move_toward(one.power, 1.0 if battle.rumbling() else 0.0, delta * 1.5)
		var beat := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.007)
		one.smoke.amount_ratio = 0.10 + 0.90 * one.power
		one.heat.light_energy = 0.4 + 3.2 * one.power * beat
		for mesh in one.glow: mesh.set_instance_shader_parameter("glow", 0.25 + 1.3 * one.power * beat)

func erupt(cell: Vector2i, fx: Fx) -> void:
	var at: Vector3 = smokers[cell].heat.position
	fx.light(at, Color(1.0, 0.55, 0.2), 14, 7, 0.6)
	fx.sparks(at, Vector3.UP, 120, 0.6)
	fx.bubbles(at, 90, 2.6, 0.24)
	fx.dust(at - Vector3(0, 0.9, 0), 30, 2.0)
	fx.wave(at - Vector3(0, 1.1, 0), Color(1.0, 0.65, 0.35, 0.9), 2.7, 0.5)

## Everything the next blow would reach.
func blown() -> Array:
	var result := []
	if battle.rumbling():
		for cell in smokers:
			for dir in 6:
				var to := Hex.neighbor(cell, dir)
				if battle.walkable(to) and to not in result: result.append(to)
	return result

# --- overlays ----------------------------------------------------------------

func pixel(cell: Vector2i) -> Vector2i: return cell + Vector2i(16, 8)

func clear_overlay() -> void:
	map_image.fill(Color(0, 0, 0, 0))
	mark_image.fill(Color(0, 0, 0, 0))
	if calm: return
	for cell in battle.cells:
		var data: Dictionary = battle.cells[cell]
		mark_image.set_pixelv(pixel(cell), Color(1 if data.t != "abyss" else 0, 0, (data.flow + 1) * 0.1, 0))

func mark(cells: Array, channel: int, on_marks := false, value := 1.0) -> void:
	var image := mark_image if on_marks else map_image
	for cell in cells:
		if battle.cells.has(cell):
			var at := pixel(cell)
			var color := image.get_pixelv(at)
			color[channel] = value
			image.set_pixelv(at, color)

func push_overlay() -> void:
	lines.clear()
	var hot := blown()
	mark(hot, 2, false, 0.55)
	lines.outline("blown", hot, 0.05, 0.07, Color("ff8a2a"), 0.85)
	if not calm: lines.outline("abyss", battle.cells.keys().filter(func(c): return battle.cells[c].t == "abyss"), 0.02, 0.07, Color("ff7a3c"), 0.75)
	if not calm:
		var ring := battle.next_boil()
		lines.outline("soon", battle.cells.keys().filter(func(c): return ring > 0 and Hex.distance(c, Vector2i.ZERO) == ring + 1), 0.06, 0.06, Color("ff8a2a"), 0.7)
		lines.outline("boil", battle.cells.keys().filter(battle.boiling), 0.03, 0.10, Color("ff3d1f"), 1.0)
		lines.outline("hill", battle.hill, 0.03, 0.11, Color("ffe08a"), 0.9)
		lines.outline("exit", battle.exits, 0.06, 0.11, Color("7dffb0"), 1.0)
	map_texture.update(map_image)
	mark_texture.update(mark_image)

func fade_overlay(strength: float) -> void:
	lines.fade(strength)
	material.set_shader_parameter("overlay_strength", strength)
