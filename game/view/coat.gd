class_name Coat
## What everything is made of. One shader, different numbers; see shaders/borg.gdshader.

const SHADER := preload("res://game/shaders/borg.gdshader")
const REEF := preload("res://game/shaders/reef.gdshader")
const TEAM := [Color("d18406"), Color("17529c")]          # boat paint
const LIGHT := [Color("ffb020"), Color("38a8ff")]         # lamps and lenses
## The animal under the paint: limb, its mottling, the ends of its claws.
const NATURE := {
	"crab": {"base": "7c3a26", "second": "3a1913", "tip": "120b0a", "bands": 0.0, "belly": "d9b48a"},
	"lobster": {"base": "66190f", "second": "250b09", "tip": "b8ab98", "bands": 0.0, "belly": "c98a5c"},
	"shrimp": {"base": "9a6a4e", "second": "4a2219", "tip": "c9c0ae", "bands": 2.5, "belly": "e8c9a4"},
	"hermit": {"base": "7a4526", "second": "2e1a14", "tip": "15100e", "bands": 0.0, "belly": "d8a684"},
	"boxer": {"base": "2f4a35", "second": "14231c", "tip": "b9a24a", "bands": 3.0, "belly": "c8bd8a"},
}
const LOOK := {
	"Steel": {"base": "8a8f92", "second": "5a5f60", "mottle": 0.6, "metal": 0.9, "rough": 0.38, "rust": 0.46, "wet": 0.25, "bump": 0.12, "bump_scale": 40.0},
	"Edge": {"base": "c9ced0", "second": "8d9294", "mottle": 0.4, "metal": 0.95, "rough": 0.26, "rust": 0.30, "wet": 0.3, "bump": 0.06, "bump_scale": 40.0},
	"Iron": {"base": "3a3b3e", "second": "232427", "mottle": 0.7, "metal": 0.75, "rough": 0.55, "rust": 0.56, "wet": 0.25, "bump": 0.5, "bump_scale": 30.0},
	"Rust": {"base": "6d5a4a", "second": "3a2a20", "mottle": 0.8, "metal": 0.6, "rough": 0.7, "rust": 0.80, "wet": 0.15, "bump": 0.7, "bump_scale": 26.0},
	"Brass": {"base": "b98a35", "second": "7a5a22", "mottle": 0.6, "metal": 0.9, "rough": 0.34, "wet": 0.3, "bump": 0.10, "bump_scale": 36.0, "dirt": 0.9},
	"Plastic": {"base": "b8410e", "second": "7c2a08", "mottle": 0.35, "wear": 0.42, "under": "5a5350", "under_metal": 0.6, "rough": 0.42, "wet": 0.5, "bump": 0.05, "bump_scale": 50.0},
	"Red": {"base": "8e1510", "second": "560a08", "mottle": 0.4, "rough": 0.45, "wet": 0.5, "bump": 0.05},
	"Dark": {"base": "1b1c1f", "second": "0f1012", "mottle": 0.5, "rough": 0.55, "wet": 0.4, "bump": 0.12, "bump_scale": 44.0},
	"Rubber": {"base": "191a1c", "second": "0c0d0e", "mottle": 0.4, "rough": 0.7, "wet": 0.35, "bump": 0.15, "bump_scale": 40.0},
	"Rope": {"base": "b89a66", "second": "6f5630", "mottle": 0.8, "rough": 0.9, "wet": 0.2, "bump": 0.8, "bump_scale": 50.0},
	"Wood": {"base": "8a5f38", "second": "4f3219", "mottle": 0.9, "mottle_scale": 9.0, "rough": 0.85, "wet": 0.25, "bump": 0.6, "bump_scale": 24.0},
	"Concrete": {"base": "77776e", "second": "4c4d45", "mottle": 0.8, "rough": 0.92, "wet": 0.1, "bump": 0.9, "bump_scale": 24.0, "dirt": 0.9},
	"Barnacle": {"base": "a8a08a", "second": "5e5a48", "mottle": 0.9, "mottle_scale": 20.0, "rough": 0.85, "wet": 0.15, "bump": 0.8, "bump_scale": 46.0},
	"Flesh": {"base": "5c3a34", "second": "2c1a18", "mottle": 0.6, "rough": 0.38, "wet": 0.9, "bump": 0.10, "bump_scale": 16.0, "dirt": 0.3, "skin": 0.8},
	"Horn": {"base": "e8d6b0", "second": "b08a5c", "mottle": 0.6, "rough": 0.35, "wet": 0.7, "bump": 0.1},
	"Hair": {"base": "7a5230", "second": "4a2e18", "mottle": 0.3, "rough": 0.8, "wet": 0.2, "bump": 0.0},
	"Eye": {"base": "070608", "second": "150f10", "mottle": 0.4, "rough": 0.06, "wet": 1.0, "bump": 0.0, "dirt": 0.0},
	"Cloth": {"base": "1f2123", "second": "0e0f10", "mottle": 0.6, "rough": 0.8, "wet": 0.3, "bump": 0.5, "bump_scale": 60.0, "dirt": 0.6},
	"Stone": {"base": "505753", "second": "232a2a", "mottle": 0.95, "mottle_scale": 3.4, "speckle": 0.5, "rough": 1.0, "wet": 0.0, "bump": 1.0, "bump_scale": 13.0, "dirt": 1.0},
	"Coral": {"base": "86352f", "second": "4a1820", "tip": "a88674", "mottle": 0.6, "rough": 0.8, "wet": 0.25, "bump": 0.9, "bump_scale": 34.0, "skin": 0.4},
	"CoralC": {"base": "84581f", "second": "4c2a12", "tip": "a3966a", "mottle": 0.6, "rough": 0.8, "wet": 0.25, "bump": 0.9, "bump_scale": 34.0, "skin": 0.4},
	"CoralB": {"base": "4e5a3a", "second": "2c3826", "mottle": 0.5, "rough": 0.8, "wet": 0.3, "bump": 0.4, "bump_scale": 40.0},
	"Basalt": {"base": "20242a", "second": "0f1114", "mottle": 0.6, "rough": 0.85, "wet": 0.25, "bump": 0.8, "bump_scale": 14.0, "dirt": 0.3},
	"Fleshy": {"base": "5a2338", "second": "2c1020", "mottle": 0.7, "rough": 0.5, "wet": 0.8, "bump": 0.4, "bump_scale": 26.0, "skin": 0.6},
	"Soap": {"base": "5fb8b0", "second": "2f7f86", "mottle": 0.6, "rough": 0.12, "wet": 1.0, "bump": 0.0, "dirt": 0.0, "glow_color": "58e0d0", "glow_power": 0.45},
	"Film": {"base": "8fd8e0", "second": "d890d0", "mottle": 0.9, "mottle_scale": 9.0, "rough": 0.05, "wet": 1.0, "bump": 0.0, "dirt": 0.0, "glow_color": "7fd6e8", "glow_power": 0.35},
	"Ember": {"base": "3a0d04", "second": "180502", "mottle": 0.6, "rough": 0.7, "wet": 0.0, "bump": 0.2, "dirt": 0.0, "glow_color": "ff5a14", "glow_power": 2.6},
	"Sponge": {"base": "4a3560", "second": "241a34", "mottle": 0.6, "rough": 0.9, "wet": 0.15, "bump": 1.0, "bump_scale": 30.0, "skin": 0.4},
	"Pearl": {"base": "e6cdb6", "second": "b8705a", "mottle": 0.7, "mottle_scale": 7.0, "rough": 0.42, "wet": 0.5, "bump": 0.2},
	"Star": {"base": "8a4320", "second": "56200f", "mottle": 0.6, "rough": 0.75, "wet": 0.3, "bump": 1.0, "bump_scale": 30.0},
}
static var cache := {}
static var block: ImageTexture3D

## Random numbers for every shader that includes sea.gdshaderinc.
static func noise(shader: Shader) -> Shader:
	if block == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var slices: Array[Image] = []
		for z in 64:
			var bytes := PackedByteArray()
			bytes.resize(64 * 64)
			for i in 64 * 64: bytes[i] = rng.randi() & 255
			slices.append(Image.create_from_data(64, 64, false, Image.FORMAT_R8, bytes))
		block = ImageTexture3D.new()
		block.create(Image.FORMAT_R8, 64, 64, 64, false, slices)
	shader.set_default_texture_parameter("random_block", block)
	return shader

static func surface(label: String, kind := "", team := -1) -> Material:
	if label in ["Leaf", "Kelp", "Tentacle"]: return plant(label)
	var personal: bool = label in ["Paint", "Limb", "Belly", "Lamp", "Lens", "Glow", "Joint", "Flesh", "Guard"]
	var key := "%s/%s/%d" % [label, kind, team] if personal else label
	if cache.has(key): return cache[key]
	var m := ShaderMaterial.new()
	m.shader = noise(SHADER)
	var look: Dictionary = LOOK.get(label, {}).duplicate()
	var side := maxi(team, 0)
	var nature: Dictionary = NATURE.get(kind, NATURE.crab)
	match label:
		"Paint":
			look = {"base": TEAM[side], "second": TEAM[side].darkened(0.22), "under": "4b3a30", "under_metal": 0.55, "tip": "2a2422", "mottle": 0.35, "mottle_scale": 3.0, "wear": 0.53, "rough": 0.50, "wet": 0.28, "dirt": 1.0,
				"bump": 0.10, "bump_scale": 30.0, "hull": true, "plating": {"crab": 1, "lobster": 2, "shrimp": 2}.get(kind, 0), "axis": 0.55 if kind == "shrimp" else 0.45, "waterline": {"hermit": Vector2(0.50, 0.04), "boxer": Vector2(0.44, 0.04), "crab": Vector2(0.505, 0.035), "lobster": Vector2(0.36, 0.05), "shrimp": Vector2(0.47, 0.05)}.get(kind, Vector2(0.32, 0.05))}
			if not NATURE.has(kind): look.merge({"under": "6a6764", "under_metal": 0.8, "bump": 0.08, "wear": 0.52}, true)
		"Guard": look = {"base": TEAM[side], "second": TEAM[side].darkened(0.22), "under": "4b3a30", "under_metal": 0.55, "mottle": 0.35, "wear": 0.53, "rough": 0.50, "wet": 0.28, "bump": 0.08, "bump_scale": 30.0}
		"Limb": look = {"base": nature.base, "second": nature.second, "tip": nature.tip, "bands": nature.bands, "mottle": 0.9, "mottle_scale": 6.0, "speckle": 0.45, "rough": 0.44, "wet": 0.55, "bump": 0.40, "bump_scale": 34.0, "granular": 0.8}
		"Joint": look = {"base": Color(nature.belly).lerp(Color(nature.base), 0.55), "second": nature.second, "mottle": 0.7, "mottle_scale": 12.0, "rough": 0.45, "wet": 0.7, "bump": 0.3, "bump_scale": 40.0, "dirt": 1.0}
		"Belly": look = {"base": nature.belly, "second": nature.base, "mottle": 0.6, "rough": 0.5, "wet": 0.7, "bump": 0.3}
		"Lamp": look = {"base": LIGHT[side].darkened(0.4), "second": LIGHT[side].darkened(0.6), "rough": 0.2, "wet": 1.0, "bump": 0.0, "dirt": 0.2, "glow_color": LIGHT[side], "glow_power": 2.6}
		"Lens": look = {"base": "140406", "second": "300808", "rough": 0.05, "wet": 1.0, "bump": 0.0, "dirt": 0.0, "glow_color": "ff2a12", "glow_power": 1.7}
		"Glow": look = {"base": "2a8f4a", "second": "1c6a34", "rough": 0.3, "wet": 0.8, "bump": 0.0, "dirt": 0.1, "glow_color": "58ff8a", "glow_power": 2.4}
	for one in look:
		m.set_shader_parameter(one, Color(look[one]) if look[one] is String else look[one])
	cache[key] = m
	return m

static func plant(label: String) -> Material:
	if cache.has(label): return cache[label]
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/shaders/foliage.gdshader")
	m.set_shader_parameter("root", {"Leaf": Color("0c1f1a"), "Kelp": Color("2c2810"), "Tentacle": Color("4a1c3a")}[label])
	m.set_shader_parameter("tip", {"Leaf": Color("33604a"), "Kelp": Color("5c5a2c"), "Tentacle": Color("e08a5c")}[label])
	m.set_shader_parameter("sway", {"Leaf": 0.10, "Kelp": 0.035, "Tentacle": 0.45}[label])
	cache[label] = m
	return m

## Dresses every mesh of a loaded model and returns them.
static func dress(root: Node, kind := "", team := -1) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for index in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(index, surface(mesh.mesh.surface_get_material(index).resource_name, kind, team))
		result.append(mesh)
	return result

static func model(label: String) -> Node3D:
	return (load("res://game/assets/models/%s.glb" % label) as PackedScene).instantiate()

## The same surface for the reef around the board.
static func scenery(label: String) -> Material:
	var key := "scenery_" + label
	if not cache.has(key):
		var m := surface(label).duplicate() as Material
		if m is ShaderMaterial and m.shader == SHADER: m.shader = noise(REEF)
		cache[key] = m
	return cache[key]
