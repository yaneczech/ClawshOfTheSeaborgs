class_name Coat
## What everything is made of. One shader, different numbers; see shaders/borg.gdshader.

const SHADER := preload("res://game/shaders/borg.gdshader")
const REEF := preload("res://game/shaders/reef.gdshader")
const DECAL := preload("res://game/shaders/decal.gdshader")
const SHEET := preload("res://game/assets/textures/borg_sheet.png")       # red: seams, green: scratches, blue: warts
const GUTS := preload("res://game/assets/textures/borg_guts.png")
const WAVES := preload("res://game/assets/textures/waves.png")
const PRINTS := preload("res://game/assets/textures/borg_decals.png")
const TEAM := [Color("f56400"), Color("1458ea"), Color("8a22e8"), Color("08a857")]          # lacquer of the armour
const TIP := [Color("f0224a"), Color("12d8d0"), Color("ff4fc0"), Color("c8e830")]           # what it fades into towards the ends of claws and fins
const PALE := [Color("a19a8d"), Color("8f9dac"), Color("a096ae"), Color("93a596")]          # composite all sides share, warm and cool
const LIGHT := [Color("ffb020"), Color("38a8ff"), Color("c070ff"), Color("50f090")]         # lamps and lenses
## The skeleton under the armour: dark anodised metal with a breath of the living animal.
const NATURE := {
	"crab": {"base": "3b2622", "second": "1c1312"},
	"lobster": {"base": "23262f", "second": "11131a"},
	"shrimp": {"base": "2f2b33", "second": "17151b"},
	"hermit": {"base": "38302a", "second": "1b1714"},
	"boxer": {"base": "1f302b", "second": "0f1816"},
	"fiddler": {"base": "2b2438", "second": "14111c"},
	"crayfish": {"base": "33291c", "second": "18130c"},
	"isopod": {"base": "35303c", "second": "19161e"},
	"spiny": {"base": "3a1f26", "second": "1a0e14"},
	"scampi": {"base": "3d2620", "second": "1c100d"},
	"giant": {"base": "3a1a1e", "second": "180a10"},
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
	"Alloy": {"base": "50555c", "second": "303439", "mottle": 0.4, "metal": 0.6, "rough": 0.40, "wet": 0.3, "bump": 0.0, "dirt": 0.4, "shagreen": 0.15, "etched_scale": 3.0},
	"Chrome": {"base": "b4bac2", "second": "7c828a", "mottle": 0.3, "metal": 0.70, "rough": 0.22, "wet": 0.4, "bump": 0.0, "dirt": 0.35},
	"Module": {"base": "b2ee00", "second": "8cc800", "under": "25282a", "under_metal": 0.7, "tip": "e8f4c0", "mottle": 0.25, "wear": 0.29, "rough": 0.34, "wet": 0.7, "bump": 0.0, "dirt": 0.55, "etched": 0.9, "etched_scale": 1.9},
	"Supply": {"base": "a9a4c4", "second": "857da8", "under": "3a3548", "under_metal": 0.6, "tip": "d8d4ec", "mottle": 0.25, "wear": 0.16, "rough": 0.30, "wet": 0.8, "bump": 0.0, "dirt": 0.35, "etched": 0.4, "etched_scale": 1.9},
	"Pulse": {"base": "5a0f34", "second": "3a0820", "rough": 0.2, "wet": 1.0, "bump": 0.0, "dirt": 0.0, "glow_color": "ff1f78", "glow_power": 1.5},
	"Neon": {"base": "d01468", "second": "b00a54", "rough": 0.5, "wet": 0.2, "bump": 0.0, "dirt": 0.0, "glow_color": "ff2a88", "glow_power": 1.7},
	"Gold": {"base": "f0b440", "second": "b87818", "mottle": 0.3, "metal": 0.75, "rough": 0.28, "wet": 0.5, "bump": 0.0, "dirt": 0.15, "glow_color": "c87818", "glow_power": 0.18},
	"Paper": {"base": "e8482a", "second": "b8280f", "mottle": 0.3, "rough": 0.8, "wet": 0.0, "bump": 0.1, "bump_scale": 30.0, "dirt": 0.1, "glow_color": "ff5a20", "glow_power": 1.3},
	"Guts": {"base": "8f949a", "works": true, "rough": 0.5, "wet": 0.35, "bump": 0.0, "dirt": 0.25},
	"Membrane": {"base": "2b2b30", "second": "222226", "mottle": 0.5, "rough": 0.96, "wet": 0.0, "bump": 0.10, "bump_scale": 90.0},      # cones of loudspeakers
	"Bell": {"base": "d3200c", "second": "a01406", "mottle": 0.35, "rough": 0.42, "wet": 0.5, "bump": 0.05, "bump_scale": 40.0, "dirt": 0.35},      # of the plunger
	"China": {"base": "d8d2c6", "second": "c8c0b2", "mottle": 0.15, "rough": 0.12, "wet": 1.0, "bump": 0.0, "dirt": 0.12},      # of the espresso
	"Crema": {"base": "6e3512", "second": "2e1204", "mottle": 0.9, "mottle_scale": 7.0, "rough": 0.45, "wet": 0.4, "bump": 0.05, "bump_scale": 60.0, "dirt": 0.0},
	"Rubber": {"base": "191a1c", "second": "0c0d0e", "mottle": 0.4, "rough": 0.7, "wet": 0.35, "bump": 0.15, "bump_scale": 40.0},
	"Lens": {"base": "06070a", "second": "101318", "rough": 0.03, "wet": 1.0, "bump": 0.0, "dirt": 0.0},
	"Rope": {"base": "b89a66", "second": "6f5630", "mottle": 0.8, "rough": 0.9, "wet": 0.2, "bump": 0.8, "bump_scale": 50.0},
	"Wood": {"base": "8a5f38", "second": "4f3219", "mottle": 0.9, "mottle_scale": 9.0, "rough": 0.85, "wet": 0.25, "bump": 0.6, "bump_scale": 24.0},
	"Concrete": {"base": "77776e", "second": "4c4d45", "mottle": 0.8, "rough": 0.92, "wet": 0.1, "bump": 0.9, "bump_scale": 24.0, "dirt": 0.9},
	"Barnacle": {"base": "a8a08a", "second": "5e5a48", "mottle": 0.9, "mottle_scale": 20.0, "rough": 0.85, "wet": 0.15, "bump": 0.8, "bump_scale": 46.0},
	"Flesh": {"base": "5c3a34", "second": "2c1a18", "mottle": 0.6, "rough": 0.38, "wet": 0.9, "bump": 0.10, "bump_scale": 16.0, "dirt": 0.3, "skin": 0.8},
	"Horn": {"base": "e8d6b0", "second": "b08a5c", "mottle": 0.6, "rough": 0.35, "wet": 0.7, "bump": 0.1},
	"Hair": {"base": "7a5230", "second": "4a2e18", "mottle": 0.3, "rough": 0.8, "wet": 0.2, "bump": 0.0},
	"Eye": {"base": "070608", "second": "150f10", "mottle": 0.4, "rough": 0.06, "wet": 1.0, "bump": 0.0, "dirt": 0.0},
	"Cloth": {"base": "1f2123", "second": "0e0f10", "mottle": 0.6, "rough": 0.8, "wet": 0.3, "bump": 0.5, "bump_scale": 60.0, "dirt": 0.6},
	"Stone": {"base": "56526c", "second": "242236", "mottle": 0.95, "mottle_scale": 3.4, "speckle": 0.5, "rough": 1.0, "wet": 0.0, "bump": 1.0, "bump_scale": 13.0, "dirt": 1.0},
	"Coral": {"base": "c22a7c", "second": "5c1060", "tip": "ff9ad0", "mottle": 0.6, "rough": 0.8, "wet": 0.25, "bump": 0.9, "bump_scale": 34.0, "skin": 0.4, "glow_color": "ff2f9a", "glow_power": 0.1, "vary": 0.12},
	"CoralC": {"base": "e2761c", "second": "8a2a20", "tip": "ffd27a", "mottle": 0.6, "rough": 0.8, "wet": 0.25, "bump": 0.9, "bump_scale": 34.0, "skin": 0.4, "glow_color": "ff7a1a", "glow_power": 0.08, "vary": 0.1},
	"CoralB": {"base": "2f9a62", "second": "123f5a", "mottle": 0.5, "rough": 0.8, "wet": 0.3, "bump": 0.4, "bump_scale": 40.0, "glow_color": "2affa0", "glow_power": 0.07, "vary": 0.22},
	"Basalt": {"base": "252440", "second": "100f20", "mottle": 0.6, "rough": 0.85, "wet": 0.25, "bump": 0.8, "bump_scale": 14.0, "dirt": 0.3},
	"Fleshy": {"base": "8a2470", "second": "3a0c48", "mottle": 0.7, "rough": 0.5, "wet": 0.8, "bump": 0.4, "bump_scale": 26.0, "skin": 0.6},
	"Soap": {"base": "5fb8b0", "second": "2f7f86", "mottle": 0.6, "rough": 0.12, "wet": 1.0, "bump": 0.0, "dirt": 0.0, "glow_color": "58e0d0", "glow_power": 0.45},
	"Film": {"base": "2f8f98", "second": "9a4a98", "mottle": 0.9, "mottle_scale": 9.0, "rough": 0.05, "wet": 1.0, "bump": 0.0, "dirt": 0.0, "glow_color": "58c8e0", "glow_power": 0.20},
	"Ember": {"base": "3a0d04", "second": "180502", "mottle": 0.6, "rough": 0.7, "wet": 0.0, "bump": 0.2, "dirt": 0.0, "glow_color": "ff5a14", "glow_power": 2.6},
	"Sponge": {"base": "6a38c8", "second": "2c1670", "mottle": 0.6, "rough": 0.9, "wet": 0.15, "bump": 1.0, "bump_scale": 30.0, "skin": 0.4, "glow_color": "7a3aff", "glow_power": 0.1, "vary": 0.25},
	"Polyp": {"base": "8a2a78", "second": "4a1450", "tip": "ffa6a0", "mottle": 0.4, "rough": 0.45, "wet": 0.7, "bump": 0.0, "dirt": 0.0, "skin": 0.6, "vary": 0.72},
	"Fan": {"base": "ff7a1c", "second": "d84812", "tip": "ffc060", "mottle": 0.4, "rough": 0.7, "wet": 0.2, "bump": 0.0, "dirt": 0.0, "skin": 0.5, "vary": 0.16},
	"Ruffle": {"base": "e8702c", "second": "a82a50", "tip": "ffc8e0", "mottle": 0.5, "mottle_scale": 6.0, "rough": 0.5, "wet": 0.6, "bump": 0.2, "bump_scale": 40.0, "dirt": 0.0, "skin": 0.6, "vary": 0.60},
	"Pearl": {"base": "e6cdb6", "second": "b8705a", "mottle": 0.7, "mottle_scale": 7.0, "rough": 0.42, "wet": 0.5, "bump": 0.2},
	"Star": {"base": "e0501c", "second": "7a1838", "mottle": 0.6, "rough": 0.75, "wet": 0.3, "bump": 1.0, "bump_scale": 30.0},
	# The workshop: composite, dark panels and tubes of light.
	"Casing": {"base": "aab2c0", "second": "868e9e", "under": "24272c", "under_metal": 0.7, "mottle": 0.2, "wear": 0.17, "rough": 0.34, "wet": 0.6, "bump": 0.0, "dirt": 0.5, "etched": 0.8, "etched_scale": 1.7},
	"Hull": {"base": "30333f", "second": "20222c", "under": "4a5060", "under_metal": 0.8, "mottle": 0.3, "wear": 0.12, "metal": 0.35, "rough": 0.34, "wet": 0.5, "bump": 0.0, "dirt": 0.35, "etched": 1.0, "etched_scale": 1.1},
	"Deck": {"base": "1c1e25", "second": "121318", "under": "5a606c", "under_metal": 0.8, "mottle": 0.4, "wear": 0.2, "metal": 0.2, "rough": 0.62, "wet": 0.12, "bump": 0.0, "dirt": 0.4, "etched": 0.8, "etched_scale": 1.6, "shagreen": 0.2},
	"Frame": {"base": "2b2e38", "second": "1a1c24", "mottle": 0.4, "metal": 0.7, "rough": 0.42, "wet": 0.3, "bump": 0.0, "dirt": 0.4, "shagreen": 0.12},
	"Ion": {"base": "0c4650", "second": "083038", "rough": 0.2, "wet": 0.8, "bump": 0.0, "dirt": 0.0, "glow_color": "12d8ff", "glow_power": 1.15},      # cold light, the same on every side: it stands out on any lacquer
	"Titan": {"base": "c8d2dc", "second": "8a98a8", "mottle": 0.15, "metal": 0.95, "rough": 0.20, "wet": 0.5, "bump": 0.0, "dirt": 0.05},
	"Strip": {"base": "0a4a58", "second": "083a48", "rough": 0.3, "wet": 0.5, "bump": 0.0, "dirt": 0.0, "glow_color": "0a9cff", "glow_power": 1.5},
	"Bar": {"base": "8a94a0", "second": "7a8490", "rough": 0.3, "wet": 0.5, "bump": 0.0, "dirt": 0.0, "glow_color": "bcd8ff", "glow_power": 1.3},
	# The town in the mud: tubes and large panes in the two colours of its quarters, and what is lit at home.
	"SignP": {"base": "5a0f34", "second": "4a0c2a", "rough": 0.4, "wet": 0.3, "bump": 0.0, "dirt": 0.0, "glow_color": "ff2a88", "glow_power": 1.7},
	"SignC": {"base": "0a4858", "second": "083a48", "rough": 0.4, "wet": 0.3, "bump": 0.0, "dirt": 0.0, "glow_color": "18c8ff", "glow_power": 1.4},
	"PaneP": {"base": "6a2046", "second": "5a183a", "rough": 0.7, "wet": 0.1, "bump": 0.0, "dirt": 0.0, "glow_color": "ae326e", "glow_power": 0.75},
	"PaneC": {"base": "1a5060", "second": "144452", "rough": 0.7, "wet": 0.1, "bump": 0.0, "dirt": 0.0, "glow_color": "268fad", "glow_power": 0.75},
	"Wine": {"base": "6a1f30", "second": "3a0f1b", "mottle": 0.4, "metal": 0.5, "rough": 0.42, "wet": 0.3, "bump": 0.0, "dirt": 0.4, "shagreen": 0.12},
	"Wall": {"base": "20232c", "second": "14161d", "mottle": 0.5, "rough": 0.88, "wet": 0.05, "bump": 0.2, "bump_scale": 30.0, "dirt": 0.3},
	"Tin": {"base": "343943", "second": "20242c", "mottle": 0.6, "rough": 0.85, "wet": 0.05, "bump": 0.2, "bump_scale": 30.0, "dirt": 0.4},
	"Door": {"base": "8a6a48", "second": "7a5a3c", "rough": 0.6, "wet": 0.1, "bump": 0.0, "dirt": 0.0, "glow_color": "ffa850", "glow_power": 0.95},
	"Window": {"base": "6a4420", "second": "4a2c14", "rough": 0.3, "wet": 0.5, "bump": 0.0, "dirt": 0.0, "glow_color": "ffa04c", "glow_power": 1.0},
	"Coolant": {"base": "0a4a30", "second": "083a24", "mottle": 0.6, "rough": 0.12, "wet": 1.0, "bump": 0.0, "dirt": 0.0, "glow_color": "10e070", "glow_power": 0.55},
	# Lacquer and lamps of the small things in the reef; see source/toys.py.
	"Rosy": {"base": "d8386e", "second": "8a1c58", "under": "1f2226", "under_metal": 0.7, "tip": "d8386e", "mottle": 0.3, "mottle_scale": 5.0, "wear": 0.26, "rough": 0.32, "wet": 0.7, "bump": 0.0, "dirt": 0.45, "etched": 0.8, "etched_scale": 2.4},
	"Crabby": {"base": "e8541c", "second": "9a2a10", "under": "1f2226", "under_metal": 0.7, "tip": "e8541c", "mottle": 0.3, "mottle_scale": 5.0, "wear": 0.26, "rough": 0.32, "wet": 0.7, "bump": 0.0, "dirt": 0.45, "etched": 0.8, "etched_scale": 2.4},
	"Starry": {"base": "d84420", "second": "7a1838", "under": "1f2226", "under_metal": 0.7, "tip": "d84420", "mottle": 0.3, "mottle_scale": 5.0, "wear": 0.26, "rough": 0.32, "wet": 0.7, "bump": 0.0, "dirt": 0.45, "etched": 0.8, "etched_scale": 2.4},
	"Teal": {"base": "1c8a8c", "second": "0e4a5a", "under": "1f2226", "under_metal": 0.7, "tip": "1c8a8c", "mottle": 0.3, "mottle_scale": 5.0, "wear": 0.26, "rough": 0.32, "wet": 0.7, "bump": 0.0, "dirt": 0.45, "etched": 0.8, "etched_scale": 2.4},
	"Goldy": {"base": "f0a010", "second": "c06a08", "under": "1f2226", "under_metal": 0.7, "tip": "f0a010", "mottle": 0.3, "mottle_scale": 5.0, "wear": 0.26, "rough": 0.32, "wet": 0.7, "bump": 0.0, "dirt": 0.45, "etched": 0.8, "etched_scale": 2.4},
	"Violet": {"base": "7a30c0", "second": "401470", "under": "1f2226", "under_metal": 0.7, "tip": "7a30c0", "mottle": 0.3, "mottle_scale": 5.0, "wear": 0.26, "rough": 0.32, "wet": 0.7, "bump": 0.0, "dirt": 0.45, "etched": 0.8, "etched_scale": 2.4},
	"Duck": {"base": "ffb400", "second": "f08a00", "mottle": 0.2, "rough": 0.24, "wet": 0.9, "bump": 0.0, "dirt": 0.15, "skin": 0.4, "glow_color": "ff7a00", "glow_power": 0.16},
	"Bill": {"base": "ff4a14", "second": "c82a08", "mottle": 0.2, "rough": 0.26, "wet": 0.9, "bump": 0.0, "dirt": 0.15, "glow_color": "ff2a00", "glow_power": 0.15},
	"Iris": {"base": "0a4a5a", "second": "06303c", "rough": 0.2, "wet": 1.0, "bump": 0.0, "dirt": 0.0, "glow_color": "38f0ff", "glow_power": 2.0},
}
static var cache := {}
static var blocks: Array[ImageTexture3D] = []

## Random numbers for every shader that includes sea.gdshaderinc.
static func noise(shader: Shader) -> Shader:
	if blocks.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		blocks.append(random_block(Image.FORMAT_R8, func():
			var bytes := PackedByteArray()
			bytes.resize(64 * 64)
			for i in 64 * 64: bytes[i] = rng.randi() & 255
			return bytes))
		blocks.append(random_block(Image.FORMAT_RGBA8, func():
			var numbers := PackedInt32Array()
			numbers.resize(64 * 64)
			for i in 64 * 64: numbers[i] = rng.randi()
			return numbers.to_byte_array()))
	shader.set_default_texture_parameter("random_block", blocks[0])
	shader.set_default_texture_parameter("random_trio", blocks[1])
	return shader

static func random_block(format: Image.Format, slice: Callable) -> ImageTexture3D:
	var slices: Array[Image] = []
	for z in 64: slices.append(Image.create_from_data(64, 64, false, format, slice.call()))
	var block := ImageTexture3D.new()
	block.create(format, 64, 64, 64, false, slices)
	return block

## The sign of each faction and how it is sprayed on: soot on a pale disc, chalk on blue.
const MARKS := [preload("res://game/assets/icons/wreckers.svg"), preload("res://game/assets/icons/abyss.svg"), preload("res://game/assets/icons/jelly.svg"), preload("res://game/assets/icons/kelp.svg")]
const MARK_COLOR := [Color("0d0b09"), Color("e6e4d8"), Color("e6e4d8"), Color("0d0b09")]
## way, place (see borg.gdshaderinc), middle of the body
const MARK := {
	"crab": [4, Vector4(-0.03, 0.47, 0.40, 0.0), 0.0],
	"lobster": [2, Vector4(-0.20, 0.98, 0.32, 0.30), 0.44],
	"shrimp": [2, Vector4(-0.16, 1.05, 0.30, 0.24), 0.58],
	"hermit": [1, Vector4(-0.09, -0.10, 0.27, 0.0), 0.0],
	"boxer": [2, Vector4(0.10, 1.15, 0.24, 0.18), 0.62],
	"fiddler": [4, Vector4(-0.03, 0.29, 0.30, 0.0), 0.0],
	"crayfish": [2, Vector4(-0.12, 0.98, 0.32, 0.30), 0.46],
	"isopod": [4, Vector4(-0.06, 0.27, 0.23, 0.0), 0.0],
	"spiny": [2, Vector4(-0.20, 0.98, 0.32, 0.30), 0.45],
	"scampi": [2, Vector4(-0.20, 0.94, 0.28, 0.26), 0.45],
	"charger": [3, Vector4(0.66, 0.0, 0.23, 0.34), -0.16],
}

## Paint with the sign on it: for the shell and for the lid of the big claw.
static func marked(label: String, kind: String, side: int, way: int, place: Vector4, axis := 0.5, flag := -1, left := side % 2 == 1, skin := "") -> Material:
	if flag < 0: flag = side
	var key := "mark/%s/%s/%d/%d/%s/%s" % [label, kind, side, flag, left, skin]
	if cache.has(key): return cache[key]
	var m := surface(label, kind, side, skin).duplicate() as ShaderMaterial
	m.shader = noise(SHADER)
	m.set_shader_parameter("mark", MARKS[flag])
	m.set_shader_parameter("mark_color", MARK_COLOR[side])
	m.set_shader_parameter("mark_way", way)
	m.set_shader_parameter("mark_disc", 1.0 if side in [0, 3] else 0.0)
	m.set_shader_parameter("mark_at", place)
	m.set_shader_parameter("mark_axis", axis)
	# Upright for the camera while its owner faces the enemy.
	m.set_shader_parameter("mark_up", -1.0 if left else 1.0)
	cache[key] = m
	return m

## The boss had his armour painted: waves in pale ink over the lacquer of his side.
static func inked(m: ShaderMaterial, side: int) -> ShaderMaterial:
	m = m.duplicate()
	m.shader = noise(SHADER)
	for one in ["base", "second"]: m.set_shader_parameter(one, (m.get_shader_parameter(one) as Color).darkened(0.35))      # the ink lightens it again
	m.set_shader_parameter("waves", WAVES)
	m.set_shader_parameter("waves_scale", 0.62)
	m.set_shader_parameter("waves_color", PALE[side].lerp(TEAM[side].lightened(0.7), 0.6))
	return m

static func spray(mesh: MeshInstance3D, label: String, material: Material) -> void:
	for index in mesh.mesh.get_surface_count():
		if mesh.mesh.surface_get_material(index).resource_name == label: mesh.set_surface_override_material(index, material)

static func surface(label: String, kind := "", team := -1, skin := "") -> Material:
	if label in ["Leaf", "Kelp", "Tentacle"]: return plant(label)
	var personal: bool = label in ["Paint", "Limb", "Lamp", "Glow", "Guard", "Bone", "Tint", "Wire", "Decal"]
	var key := "%s/%s/%d" % [label, kind, team] if personal else label
	if skin != "": key += "/%s/%s" % [kind, skin]
	if cache.has(key): return cache[key]
	var m := ShaderMaterial.new()
	if label == "Decal":
		m.shader = DECAL
		m.set_shader_parameter("prints", PRINTS)
		cache[key] = m
		return m
	m.shader = noise(SHADER)
	m.set_shader_parameter("sheet", SHEET)
	m.set_shader_parameter("guts", GUTS)
	var look: Dictionary = LOOK.get(label, {}).duplicate()
	var side := maxi(team, 0)
	var nature: Dictionary = NATURE.get(kind, NATURE.crab)
	match label:
		"Paint", "Guard":
			look = {"base": TEAM[side], "second": TEAM[side].darkened(0.20), "under": "1d1f22", "under_metal": 0.7, "tip": TIP[side], "mottle": 0.25, "mottle_scale": 3.0, "wear": 0.27, "rough": 0.33, "wet": 0.75, "dirt": 0.55, "bump": 0.0, "etched": 0.9, "shagreen": 0.10}
			if not NATURE.has(kind): look.merge({"under": "6a6764", "wear": 0.42, "hull": label == "Paint", "waterline": Vector2(0.32, 0.05)}, true)
		"Bone":
			look = {"base": PALE[side] if team >= 0 else Color("a3a69f"), "second": "7d807b", "under": "26282b", "under_metal": 0.6, "tip": TIP[side], "mottle": 0.25, "mottle_scale": 3.0, "wear": 0.25, "rough": 0.36, "wet": 0.65, "dirt": 0.7, "bump": 0.0, "etched": 1.0, "etched_scale": 1.9, "shagreen": 0.06}
		"Limb": look = {"base": nature.base, "second": nature.second, "tip": TIP[side], "mottle": 0.5, "mottle_scale": 6.0, "metal": 0.55, "rough": 0.40, "wet": 0.5, "bump": 0.0, "dirt": 0.5, "etched_scale": 2.6, "shagreen": 0.35}
		"Tint": look = {"base": TIP[side], "second": TIP[side].darkened(0.4), "tip": "f4f0e0", "mottle": 0.3, "rough": 0.3, "wet": 0.9, "bump": 0.0, "dirt": 0.1, "skin": 0.4}
		"Wire": look = {"base": TIP[side].darkened(0.15) if team >= 0 else Color("e0320c"), "second": TIP[side].darkened(0.5) if team >= 0 else Color("7a1a06"), "mottle": 0.3, "rough": 0.45, "wet": 0.6, "bump": 0.0, "dirt": 0.4}
		"Lamp": look = {"base": LIGHT[side].darkened(0.4), "second": LIGHT[side].darkened(0.6), "rough": 0.2, "wet": 1.0, "bump": 0.0, "dirt": 0.2, "glow_color": LIGHT[side], "glow_power": 2.6}
		"Glow": look = {"base": "2a8f4a", "second": "1c6a34", "rough": 0.3, "wet": 0.8, "bump": 0.0, "dirt": 0.1, "glow_color": "58ff8a", "glow_power": 2.4}
	if label in ["Paint", "Guard", "Bone", "Module"] and (NATURE.has(kind) or label == "Module"):
		look.used = {"Bone": 0.8, "Module": 1.35}.get(label, 1.0)
		look.used_seed = side * 5.3 + absi(kind.hash() % 97) * 0.31
		look.primer = TEAM[side].lerp(Color("c8b8a0"), 0.55).darkened(0.25) if label != "Module" else Color("6b7078")
	Skins.tune(look, label, skin)
	for one in look:
		m.set_shader_parameter(one, Color(look[one]) if look[one] is String else look[one])
	cache[key] = m
	return m

static func plant(label: String) -> Material:
	if cache.has(label): return cache[label]
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/shaders/foliage.gdshader")
	m.set_shader_parameter("root", {"Leaf": Color("101f4a"), "Kelp": Color("1c1a48"), "Tentacle": Color("7a1c6a")}[label])
	m.set_shader_parameter("tip", {"Leaf": Color("1fa08a"), "Kelp": Color("5a8a30"), "Tentacle": Color("ff9a48")}[label])
	m.set_shader_parameter("sway", {"Leaf": 0.10, "Kelp": 0.035, "Tentacle": 0.45}[label])
	cache[label] = m
	return m

## Dresses every mesh of a loaded model and returns them.
static func dress(root: Node, kind := "", team := -1, skin := "") -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for index in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(index, surface(mesh.mesh.surface_get_material(index).resource_name, kind, team, skin))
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
