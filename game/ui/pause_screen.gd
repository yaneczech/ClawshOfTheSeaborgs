class_name PauseScreen
extends Control
## Settings, keys and rules on pages of their own; the same from the menu and from a match. In a match it first says what the match is about.

signal closed
signal leave
signal picture
signal gamepad
signal speak(language: String)
const TABS := ["game", "keys", "rules", "picture"]      # the last one opens over the scene, see PictureScreen
const TAB := Vector2(272, 56)
const LABEL := 264.0         # from the name of a setting to the setting
const ROW := 58.0
const FACES := [["crab", "roll"], ["lobster", "snip"], ["saw", "swap"], ["hermit", "brace"], ["shrimp", "boom"], ["charger", "out"]]      # beside the rules
var app: Node
var in_menu := false
var drill := false           # leaving an exercise loses nothing
var shared := ""             # "host" or "guest" in a match with friends elsewhere
var open := "game"
var tabs := {}
var rows := []               # [key, control] of the settings, from above
var about := ""              # the setting under the mouse
var tongue := Chip.new("", Vector2.ZERO, Vector2(320, 44), "dial")
var marks := Chip.new("", Vector2.ZERO, Vector2(320, 48), "dial")       # which buttons the gamepad has
var pads := Chip.new(Words.PAUSE.pad, Vector2.ZERO, Vector2(280, 64), "solid")
var switches := {}
var news_chip: Chip

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	for i in TABS.size():
		var chip := Chip.new(Words.PAUSE.tabs[i], Vector2.ZERO, TAB, "quiet")
		chip.font_size = 30
		chip.pressed.connect(show_tab.bind(TABS[i]))
		add_child(chip)
		tabs[TABS[i]] = chip
	var foot := get_viewport_rect().size.y - Ui.FOOT
	var back := SeaPage.main_chip(Words.PAUSE.done if in_menu else Words.PAUSE.back)
	back.position = Vector2(frame().end.x - Ui.MAIN.x, foot)
	back.pad = "b"
	back.pressed.connect(func(): closed.emit())
	add_child(back)
	if not in_menu:
		var quit := Chip.new(Words.PAUSE.leave if not drill else Words.PAUSE.leave_drill, Vector2(frame().position.x, foot + 8), Vector2(320, 80), "link")
		if not drill: quit.sub = Words.PAUSE["leave_" + shared] if shared != "" else Words.PAUSE.leave_kept
		quit.pressed.connect(func(): leave.emit())
		add_child(quit)
	# A match keeps the language it began with.
	if in_menu:
		tongue.caption = Words.LANGUAGES[Words.language]
		tongue.stepped.connect(func(way: int):
			var all: Array = Words.LANGUAGES.keys()
			speak.emit(all[posmod(all.find(Words.language) + way, all.size())]))
		rows.append(["language", tongue])
	else: tongue.free()
	var knob := make_knob()
	for key in ["music", "sound", "tempo"]: rows.append([key, slider(key, knob)])
	for key in ["voice", "comics", "large", "calm", "updates"]:
		var chip := Chip.new("", Vector2.ZERO, Vector2(400, 44), "switch")
		chip.pressed.connect(func(): app.settings[key] = not app.settings[key]; app.apply_settings(); name_all())
		switches[key] = chip
		if key != "updates" or not Updates.store: rows.append([key, chip])
	news_chip = switches.updates
	news_chip.visible = not Updates.store
	if Updates.store: add_child(news_chip)
	for one in rows:
		if one[1] is Chip: one[1].font_size = 26
		add_child(one[1])
	marks.stepped.connect(func(way: int):
		app.settings.pad = posmod(app.settings.pad + way, 3)
		app.apply_settings()
		name_all())
	marks.font_size = 26
	pads.font_size = 32
	pads.pressed.connect(func(): gamepad.emit())
	add_child(marks)
	add_child(pads)
	name_all()
	show_tab(open)

func slider(key: String, knob: Texture2D) -> HSlider:
	var one := HSlider.new()
	one.min_value = 0.5 if key == "tempo" else 0.0
	one.max_value = 1.4 if key == "tempo" else 1.0
	one.step = 0.05
	one.value = app.settings[key]
	one.focus_mode = Control.FOCUS_NONE
	for part in [["slider", Color(Ui.PAPER, 0.22)], ["grabber_area", Ui.PAPER], ["grabber_area_highlight", Ui.GOLD]]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = part[1]
		bar.set_corner_radius_all(2)
		bar.content_margin_top = 2
		bar.content_margin_bottom = 2
		one.add_theme_stylebox_override(part[0], bar)
	for state in ["grabber", "grabber_highlight"]: one.add_theme_icon_override(state, knob)
	one.value_changed.connect(func(v): app.settings[key] = v; app.apply_settings())
	return one

func show_tab(which: String) -> void:
	if which == "picture":
		picture.emit()
		return
	open = which
	arrange()

## The next page, for the bumpers.
func flip(way: int) -> void:
	Sfx.play("click", 0.05, -4.0)
	show_tab(TABS[posmod(TABS.find(open) + way, TABS.size())])

func arrange() -> void:
	var area := frame()
	for i in TABS.size():
		tabs[TABS[i]].position = area.position + Vector2(i * (TAB.x + 12.0), 0)
		tabs[TABS[i]].active = TABS[i] == open
	for i in rows.size():
		var one: Control = rows[i][1]
		one.visible = open == "game"
		var tall := 28.0 if one is Slider else one.size.y
		one.position = Vector2(area.position.x + LABEL, top() + i * ROW + (ROW - tall) * 0.5)
		one.size = Vector2(left() - LABEL, tall)
	var pad_end := top() + 56 + Words.KEYS_PAD.size() * 46
	marks.visible = open == "keys"
	marks.position = Vector2(right() + 184, pad_end + 24)
	marks.size.x = area.end.x - marks.position.x
	pads.visible = open == "keys"
	pads.position = Vector2(right(), pad_end + 92)

func _process(_delta: float) -> void:
	arrange()
	about = ""
	if open == "game":
		for i in rows.size(): if Rect2(frame().position.x, top() + i * ROW, left(), ROW).has_point(Ui.mouse(self)): about = rows[i][0]
	queue_redraw()

func name_all() -> void:
	marks.caption = Words.PAUSE.marks[app.settings.pad]
	for key in switches:
		switches[key].active = app.settings[key]
		switches[key].caption = Words.PAUSE.states[key][0 if app.settings[key] else 1]

func make_knob() -> Texture2D:
	var picture_of := Image.create(22, 22, false, Image.FORMAT_RGBA8)
	for x in 22:
		for y in 22: picture_of.set_pixel(x, y, Color(Ui.PAPER, clampf(10.5 - Vector2(x - 10.5, y - 10.5).length(), 0, 1)))
	return ImageTexture.create_from_image(picture_of)

func frame() -> Rect2: return Ui.frame(get_viewport_rect().size)
func top() -> float: return Ui.TOP + TAB.y + 32.0
func left() -> float: return roundf(frame().size.x * 0.54)                      # width of the left half
func right() -> float: return frame().position.x + left() + 64.0
func battle() -> Battle: return app.battle_view.battle if app.battle_view != null and not drill else null

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.INK, 1.0 if in_menu else 0.95))
	var area := frame()
	Ui.neon(self, Vector2(area.position.x - 4, 136), Words.PAUSE.help if in_menu else Words.PAUSE.title, 96)
	Ui.text(self, Vector2(area.position.x, 132), Words.PAUSE.version % Updates.current(), 26, Ui.MUTED, "body", HORIZONTAL_ALIGNMENT_RIGHT, area.size.x)
	if Pad.on:
		Glyph.draw(self, "lb", area.position + Vector2(-34, TAB.y * 0.5), 30)
		Glyph.draw(self, "rb", area.position + Vector2(TABS.size() * (TAB.x + 12.0) + 22, TAB.y * 0.5), 30)
	match open:
		"game": draw_game()
		"keys": draw_keys()
		"rules": draw_rules()

func draw_game() -> void:
	var from := frame().position.x
	for i in rows.size():
		var y := top() + i * ROW
		if i > 0: Ui.rule(self, Vector2(from, y), left(), Color(Ui.PAPER, 0.12), 1.0)
		Ui.text(self, Vector2(from, y + ROW * 0.5 + 9), Words.PAUSE.names[rows[i][0]], 28, Ui.GOLD if about == rows[i][0] else Ui.PAPER)
	var wide := frame().end.x - right()
	var y := top()
	if battle() != null:
		y += draw_goal(Vector2(right(), y), wide) + 24
	# What the chosen setting does.
	var line: String = Words.PAUSE.abouts.get(about, "")
	if line == "": return
	Ui.text(self, Vector2(right(), y + 34), Words.PAUSE.names[about], 34, Ui.GOLD, "head")
	Ui.block(self, Vector2(right(), y + 76), line, wide, 28, Ui.PAPER)

## What it is all about just now, before any general rules. Returns its height.
func draw_goal(at: Vector2, wide: float) -> float:
	var now := battle()
	var goal := Words.goal(now, true)
	var tall := 104.0 + Ui.font("bold").get_multiline_string_size(Ui.tie(goal), HORIZONTAL_ALIGNMENT_LEFT, wide - 56, 32).y
	var rect := Rect2(at, Vector2(wide, tall))
	Ui.plate(self, rect, Ui.GOLD.lerp(Ui.INK, 0.82), Color(0, 0, 0, 0), false)
	draw_rect(Rect2(at, Vector2(8, tall)), Ui.GOLD)
	Ui.text(self, at + Vector2(32, 42), Words.PAUSE.goal, 28, Ui.GOLD, "head")
	Ui.text(self, at + Vector2(32, 42), Words.BATTLE.round % [now.round_no, now.rounds], 28, Ui.MUTED, "head", HORIZONTAL_ALIGNMENT_RIGHT, wide - 56)
	Ui.block(self, at + Vector2(32, 86), goal, wide - 56, 32, Ui.PAPER, "bold")
	return tall

func draw_keys() -> void:
	var from := frame().position.x
	Ui.text(self, Vector2(from, top() + 32), Words.PAUSE.keyboard, 32, Ui.GOLD, "head")
	Ui.text(self, Vector2(right(), top() + 32), Words.PAUSE.pad, 32, Ui.GOLD, "head")
	var y := top() + 56
	for entry in Words.KEYS:
		var x := from
		for label in entry[0].split("  "): x += Ui.key(self, Vector2(x, y + 5), label) + 8
		Ui.text(self, Vector2(from + 288, y + 32), entry[1], 26, Ui.PAPER)
		y += 46
	y = top() + 56
	for entry in Words.KEYS_PAD:
		var x := right()
		for label in entry[0].split("  "):
			Glyph.draw(self, label, Vector2(x + Glyph.wide(label, 34) * 0.5, y + 23), 34)
			x += Glyph.wide(label, 34) + 8
		Ui.text(self, Vector2(right() + 184, y + 32), entry[1], 26, Ui.PAPER)
		y += 46
	Ui.text(self, Vector2(right(), marks.position.y + 33), Words.PAUSE.buttons, 26, Ui.PAPER)

func draw_rules() -> void:
	var area := frame()
	var y := top()
	if battle() != null: y += draw_goal(Vector2(area.position.x, y), area.size.x) + 16
	var wide := (area.size.x - 64) * 0.5
	var tall := floorf((area.end.y - y) / 3.0)
	var side := minf(120.0, tall - 24.0)
	for i in Words.HELP.size():
		var at := Vector2(area.position.x + i % 2 * (wide + 64), y + i / 2 * tall)
		var face := Rect2(at + Vector2(0, 8), Vector2.ONE * side)
		draw_rect(face, Ui.SHELL)
		var shot := Portraits.of(FACES[i][0], Ui.tones[0], Ui.flags[0])
		if FACES[i][0] == "charger": Ui.icon(self, "charger", face.get_center(), side * 0.32, Ui.PAPER)
		elif shot != null: draw_texture_rect(shot, face, false)
		Ui.stamp(self, face.end - Vector2(20, 20), FACES[i][1], 40, Ui.INK, Ui.GOLD)
		Ui.text(self, at + Vector2(side + 28, 38), Words.HELP[i][0], 34, Ui.GOLD, "head")
		Ui.block(self, at + Vector2(side + 28, 72), Words.by(Words.HELP[i][1]), wide - side - 28, 26 if tall > 170 else 24, Ui.PAPER)
