extends Node
## Game flow: menu -> which game -> match -> result -> rematch.

signal swapped
var scene: Node
var layer := CanvasLayer.new()
var curtain := ColorRect.new()
var overlay: Control
var battle_view: BattleView
var swapping := false
var slow := 1.0 / 60.0         # length of a frame, smoothed
var settle := 0
var game := 0                 # index to Defs.GAMES
var first := 0                # who starts; a rematch turns it round
var settings := {"music": 0.7, "sound": 0.9, "tempo": 0.85, "voice": true, "played": 0, "taught": [false, false, false]}
var crews := []               # of the free game; a rematch keeps them
var biome := "reef"
static var SETTINGS: String:
	get: return "user://%snastaveni.json" % ("test_" if OS.has_environment("SEABORGS_TEST") else "")

func _ready() -> void:
	add_child(Sfx.new())
	get_viewport().canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	load_settings()
	layer.layer = 50
	add_child(layer)
	curtain.color = Color("04110f")
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(curtain)
	# The first start compiles shaders and may take a while; say so.
	var splash := Splash.new()
	splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(splash)
	var portraits := Portraits.new()
	add_child(portraits)
	await portraits.build()
	swapped.connect(splash.queue_free, CONNECT_ONE_SHOT)
	Sfx.background("ambience")
	show_menu()

## A slower computer draws the sea in fewer pixels; texts and buttons stay sharp.
func _process(delta: float) -> void:
	if swapping or battle_view == null: return
	slow = lerpf(slow, delta / maxf(Engine.time_scale, 0.01), 0.02)
	settle += 1
	if settle < 150: return
	settle = 0
	var view := get_viewport()
	if slow > 1.0 / 40.0 and view.scaling_3d_scale > 0.6:
		view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		view.scaling_3d_scale = maxf(0.6, view.scaling_3d_scale - 0.13)

func load_settings() -> void:
	if FileAccess.file_exists(SETTINGS):
		var data = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS))
		if data is Dictionary:
			for key in settings:
				# An older or damaged file must not bring in something of another kind.
				if data.has(key) and (typeof(data[key]) == typeof(settings[key]) or (data[key] is float and settings[key] is int)): settings[key] = data[key]
		while settings.taught.size() < Defs.GAMES.size(): settings.taught.append(false)
	apply_settings()

func apply_settings() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Hudba"), linear_to_db(maxf(0.0001, settings.music)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Zvuky"), linear_to_db(maxf(0.0001, settings.sound)))
	if battle_view != null:
		battle_view.tempo = settings.tempo
		battle_view.voice = settings.voice
	var file := FileAccess.open(SETTINGS, FileAccess.WRITE)
	if file != null: file.store_string(JSON.stringify(settings))

func swap_scene(make: Callable) -> void:
	while swapping: await get_tree().process_frame
	swapping = true
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(curtain, "color:a", 1.0, 0.22)
	await tween.finished
	battle_view = null
	if scene != null:
		scene.queue_free()
		await get_tree().process_frame
	Engine.time_scale = 1.0
	scene = make.call()
	for i in 3: await get_tree().process_frame
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swapped.emit()
	create_tween().tween_property(curtain, "color:a", 0.0, 0.45)
	swapping = false

func screen(control: Control) -> Control:
	var holder := CanvasLayer.new()
	add_child(holder)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(control)
	control.tree_exited.connect(holder.queue_free)
	return control

func show_menu() -> void:
	Sfx.tune("music_menu")
	swap_scene(func():
		var menu := MenuScreen.new()
		add_child(menu)
		menu.play.connect(show_pick)
		menu.settings.connect(show_pause.bind(true))
		return menu)

func show_pick() -> void:
	swap_scene(func():
		var pick := PickScreen.new()
		pick.advised = 0 if settings.played < 1 else (1 if settings.played < 3 else 2)
		pick.back.connect(show_menu)
		pick.chosen.connect(func(which: int):
			game = which
			first = 0
			if Defs.GAMES[game].all: show_crew()
			else: show_match())
		return screen(pick))

func show_crew() -> void:
	swap_scene(func():
		var crew := CrewScreen.new()
		crew.crews = crews
		crew.biome = biome
		crew.back.connect(show_pick)
		crew.fight.connect(func():
			crews = crew.crews
			biome = crew.biome
			show_match())
		return screen(crew))

func show_match() -> void:
	Sfx.tune("music_battle", -13.0)
	swap_scene(func():
		var view := BattleView.new()
		add_child(view)
		battle_view = view
		view.tempo = settings.tempo
		view.voice = settings.voice
		randomize()
		view.setup(LevelGen.match_for_two(randi_range(1, 999999), game, first, crews if Defs.GAMES[game].all else [], biome if Defs.GAMES[game].all else "reef"), randi_range(1, 999999))
		if not settings.taught[game]:
			view.hud.teach(Words.LESSONS[game])
			view.hud.taught.connect(func(): settings.taught[game] = true; apply_settings())
		view.finished.connect(show_result)
		return view)

func show_result(battle: Battle) -> void:
	settings.played = int(settings.played) + 1
	apply_settings()
	Sfx.tune("music_menu")
	swap_scene(func():
		var result := DuelScreen.new()
		result.battle = battle
		result.done.connect(show_menu)
		result.again.connect(func():
			first = 1 - first
			show_match())
		return screen(result))

func show_pause(menu := false) -> void:
	if overlay != null or swapping: return
	if battle_view != null:
		battle_view.paused = true
		battle_view.hud.visible = false
	var pause := PauseScreen.new()
	pause.app = self
	pause.in_menu = menu
	pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(pause)
	layer.move_child(pause, 0)
	overlay = pause
	pause.closed.connect(close_pause)
	pause.leave.connect(func(): close_pause(); show_menu())

func close_pause() -> void:
	overlay.queue_free()
	overlay = null
	if battle_view != null:
		battle_view.paused = false
		battle_view.hud.visible = true

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo(): return
	if event.physical_keycode == KEY_F11:
		var window := get_window()
		window.mode = Window.MODE_WINDOWED if window.mode != Window.MODE_WINDOWED else Window.MODE_FULLSCREEN
	elif event.physical_keycode == KEY_ESCAPE:
		if overlay != null: close_pause()
		elif battle_view != null and not battle_view.over:
			if not battle_view.cancel(): show_pause()

class Splash extends Control:
	func _process(_delta: float) -> void: queue_redraw()
	func _draw() -> void:
		var y := size.y * 0.5
		Ui.text(self, Vector2(Ui.EDGE - 6, y), Words.TITLE[0], 170, Ui.PAPER, "title")
		Ui.text(self, Vector2(Ui.EDGE, y + 74), Words.TITLE[1], 72, Ui.GOLD, "title")
		Ui.rule(self, Vector2(Ui.EDGE, y + 120), 420, Color(Ui.PAPER, 0.18), 4)
		Ui.rule(self, Vector2(Ui.EDGE, y + 120), 420.0 * minf(1.0, (Portraits.cache.size() + 1) / (Portraits.total() + 1.0)), Ui.GOLD, 4)
