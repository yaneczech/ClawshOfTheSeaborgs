class_name Picture
## How the picture is made: the window and the quality of the 3D scene. Texts and buttons are always sharp.

## Every choice with its default; the numbers are positions in Words.PICTURE.
const BASE := {"window": 0, "vsync": 1, "fps": 0, "scale": 0, "edges": 1, "shadows": 2, "ao": 1, "glow": 1, "blur": 1, "fans": 1}
const FPS := [0, 30, 60, 120, 144]
const SCALES := [1.0, 1.0, 0.85, 0.7, 0.55]      # the first one is automatic, see tire()
const LOWEST := 0.6                              # automatic never goes under this
const PRESETS := [
	{"scale": 3, "edges": 0, "shadows": 1, "ao": 0, "glow": 1, "blur": 0},
	{"scale": 0, "edges": 1, "shadows": 1, "ao": 0, "glow": 1, "blur": 1},
	{"scale": 0, "edges": 1, "shadows": 2, "ao": 1, "glow": 1, "blur": 1},
	{"scale": 1, "edges": 3, "shadows": 3, "ao": 1, "glow": 1, "blur": 1},
]
static var now := BASE.duplicate()

static func many(key: String) -> int: return Words.PICTURE[key].size() if Words.PICTURE[key] is Array else 2

## The game starts on the whole screen everywhere; only the tests stay in a window and leave the screen to whoever works there.
static var start := 0 if OS.has_environment("SEABORGS_TEST") else 2
static func defaults() -> Dictionary: return BASE.merged({"window": start}, true)

## Takes saved choices; a damaged file brings nothing impossible.
static func take(saved: Dictionary) -> Dictionary:
	var base := defaults()
	for key in BASE:
		var value = saved.get(key, base[key])
		now[key] = clampi(int(value), 0, many(key) - 1) if value is float or value is int else base[key]
	# Up to 0.6 a window was written down without anybody choosing it; from now on it is a choice.
	if not saved.has("chosen") and now.window == 0: now.window = base.window
	now.chosen = 1
	if not borders() and now.window == 1: now.window = 2
	return now

## Only Windows and Linux tell a borderless window from the whole screen.
static func borders() -> bool: return OS.get_name() != "macOS"

## Which preset is on, or -1 for a mixture of one's own.
static func preset() -> int:
	for index in PRESETS.size():
		if PRESETS[index].keys().all(func(key): return now[key] == PRESETS[index][key]): return index
	return -1

## The window has to fit on a small screen, title bar included.
static func fit(window: Window) -> void:
	window.min_size = Vector2i(960, 540)
	if DisplayServer.get_name() == "headless" or window.mode != Window.MODE_WINDOWED: return
	var room := DisplayServer.screen_get_usable_rect(window.current_screen)
	var smaller := fitted(window.size, room.size)
	if smaller == window.size: return
	window.size = smaller
	window.position = room.position + (room.size - smaller) / 2

static func fitted(wish: Vector2i, room: Vector2i) -> Vector2i:
	var part := minf(1.0, minf(room.x * 0.96 / wish.x, room.y * 0.90 / wish.y))
	return Vector2i(Vector2(wish) * part)

static func full(window: Window) -> bool: return window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]

static func apply(window: Window) -> void:
	var mode: int = [Window.MODE_WINDOWED, Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN if borders() else Window.MODE_FULLSCREEN][now.window]
	# A maximized window is still a window.
	if window.mode != mode and (now.window > 0 or full(window)): window.mode = mode
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if now.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = FPS[now.fps]
	resize(window, SCALES[now.scale])
	window.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X][now.edges]
	RenderingServer.directional_shadow_atlas_set_size([1024, 1024, 2048, 4096][now.shadows], true)
	var soft: int = [RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][now.shadows]
	RenderingServer.directional_soft_shadow_filter_set_quality(soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(soft)
	for light in window.get_tree().get_nodes_in_group("shadows"): light.shadow_enabled = now.shadows > 0
	for stage in window.get_tree().get_nodes_in_group("stages"): dress(stage)
	for crowd in window.get_tree().get_nodes_in_group("crowds"): crowd.visible = now.fans > 0

static func dress(stage: Stage) -> void:
	stage.environment.ssao_enabled = now.ao > 0
	stage.environment.glow_enabled = now.glow > 0
	stage.attributes.dof_blur_far_enabled = now.blur > 0
	stage.attributes.dof_blur_near_enabled = now.blur > 0

## A light that throws a shadow, if the player wants any.
static func shadow(light: Light3D) -> void:
	light.add_to_group("shadows")
	light.shadow_enabled = now.shadows > 0

static func resize(view: Viewport, part: float) -> void:
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if part < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = part
	# In fewer pixels nobody sees the finest shapes.
	view.mesh_lod_threshold = 1.0 / (part * part)

## Automatic size: a slower computer draws the sea in fewer pixels. A limit set by the player is no slowness.
## When even the fewest pixels are too many, smooth edges go and then the shadows in corners, until the next change of settings.
static func tire(view: Viewport, frame: float) -> void:
	var slow := 1.0 / 40.0
	if Engine.max_fps > 0: slow = maxf(slow, 1.25 / Engine.max_fps)
	if now.scale != 0 or frame <= slow: return
	if view.scaling_3d_scale > LOWEST + 0.02: resize(view, maxf(LOWEST, view.scaling_3d_scale - 0.13))
	elif view.msaa_3d != Viewport.MSAA_DISABLED: view.msaa_3d = Viewport.MSAA_DISABLED
	else:
		for stage in view.get_tree().get_nodes_in_group("stages"): stage.environment.ssao_enabled = false
