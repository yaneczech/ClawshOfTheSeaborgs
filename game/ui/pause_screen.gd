class_name PauseScreen
extends Control
## Settings, keys and rules on pages of their own; the same from the menu and from a match. In a match it first says what the match is about.

signal closed
signal leave
signal picture
signal gamepad
signal speak(language: String)
var quit: Chip
const TABS := ["game", "keys", "pad", "rules", "picture"]      # the last one opens over the scene, see PictureScreen
const TAB := Vector2(256, 56)
const LABEL := 264.0         # from the name of a setting to the setting
const ROW := 58.0
const NUMBER := 96.0         # for the number behind a slider
const FACES := [["crab", "roll"], ["lobster", "snip"], ["saw", "swap"], ["hermit", "brace"], ["shrimp", "boom"], ["charger", "out"]]      # beside the rules
var app: Node
var in_menu := false
var drill := false           # leaving an exercise loses nothing
var shared := ""             # "host" or "guest" in a match with friends elsewhere
var open := "game"
var back: Chip
var tabs := {}
var lists := {"game": [], "pad": []}      # [key, control] of the settings, from above
var rows: Array: get = shown_rows
var lost := false            # the gamepad has gone in the middle of a match
var about := ""              # the setting under the mouse
var tongue := Chip.new("", Vector2.ZERO, Vector2(320, 44), "dial")
var output := Chip.new("", Vector2.ZERO, Vector2(320, 44), "dial")
var marks := Chip.new("", Vector2.ZERO, Vector2(320, 44), "dial")       # which buttons the gamepad has
var pads := Chip.new(Words.PAUSE.layout, Vector2.ZERO, Vector2(280, 64), "solid")
var anew := Chip.new(Words.PICTURE.reset, Vector2.ZERO, Vector2(280, 64), "link")
const PAD_KEYS := {"pad": 0, "buzz": 2, "twice": false, "swift": 1.0, "dead": 0.25, "flipped": false, "team_lights": true}      # and what they are at first
var buzz := Chip.new("", Vector2.ZERO, Vector2(320, 44), "dial")
var ends := Chip.new("", Vector2.ZERO, Vector2(320, 44), "dial")
var sliders := {}
var switches := {}
var news_chip: Chip
var input_chips := {}
var shake_test := Chip.new(Words.PAUSE.input_test, Vector2.ZERO, Vector2(320, 52), "link")


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	for i in TABS.size():
		var chip := Chip.new(Words.PAUSE.tabs[i], Vector2.ZERO, TAB, "quiet")
		chip.font_size = 30
		chip.pressed.connect(show_tab.bind(TABS[i]))
		add_child(chip)
		tabs[TABS[i]] = chip
	back = SeaPage.main_chip(Words.PAUSE.done if in_menu else Words.PAUSE.back)
	back.pad = "b"
	back.pressed.connect(func(): closed.emit())
	add_child(back)
	if not in_menu:
		quit = Chip.new(Words.PAUSE.leave if not drill else Words.PAUSE.leave_drill, Vector2.ZERO, Vector2(320, 80), "link")
		if not drill: quit.sub = Words.PAUSE["leave_" + shared] if shared != "" else Words.PAUSE.leave_kept
		quit.pressed.connect(func(): leave.emit())
		add_child(quit)
	# A match keeps the language it began with.
	if in_menu:
		tongue.caption = Words.LANGUAGES[Words.language]
		tongue.stepped.connect(func(way: int):
			var all: Array = Words.LANGUAGES.keys()
			speak.emit(all[posmod(all.find(Words.language) + way, all.size())]))
		lists.game.append(["language", tongue])
	else: tongue.free()
	output.stepped.connect(func(way: int):
		app.settings.output = posmod(app.settings.output + way, Words.PAUSE.outputs.size())
		app.apply_settings()
		name_all())
	lists.game.append(["output", output])
	var knob := make_knob()
	for key in ["music", "sound", "tempo"]: lists.game.append([key, slider(key, knob)])
	for key in ["voice", "comics", "large", "calm", "updates", "flipped", "team_lights"]:
		var chip := Chip.new("", Vector2.ZERO, Vector2(400, 44), "switch")
		chip.pressed.connect(func(): app.settings[key] = not app.settings[key]; app.apply_settings(); name_all())
		switches[key] = chip
		if key in ["flipped", "team_lights"]: continue
		if key != "updates" or not Updates.store: lists.game.append([key, chip])
	news_chip = switches.updates
	news_chip.visible = not Updates.store
	if Updates.store: add_child(news_chip)
	buzz.stepped.connect(func(way: int):
		app.settings.buzz = posmod(app.settings.buzz + way, 3)
		app.apply_settings()
		shake()
		name_all())
	ends.stepped.connect(func(_way: int):
		app.settings.twice = not app.settings.twice
		app.apply_settings()
		name_all())
	lists.pad = [["pad", marks], ["ends", ends], ["buzz", buzz], ["swift", slider("swift", knob)], ["dead", slider("dead", knob)], ["flipped", switches.flipped], ["team_lights", switches.team_lights]]
	for list in lists.values():
		for one in list:
			if one[1] is Chip: one[1].font_size = 26
			if one[1] is Slider: sliders[one[0]] = one[1]
			add_child(one[1])
	marks.stepped.connect(func(way: int):
		app.settings.pad = posmod(app.settings.pad + way, Words.PAUSE.marks.size())
		app.apply_settings()
		name_all())
	pads.font_size = 32
	pads.pressed.connect(func(): gamepad.emit())
	anew.pressed.connect(func():
		for key in PAD_KEYS: app.settings[key] = PAD_KEYS[key]
		for key in ["swift", "dead"]: sliders[key].set_value_no_signal(PAD_KEYS[key])
		app.apply_settings()
		name_all())
	add_child(pads)
	add_child(anew)
	shake_test.font_size = 27
	shake_test.pressed.connect(shake)
	add_child(shake_test)
	if app.pad.hotseat(app.battle_view):
		for who in app.battle_view.brains.size():
			if app.battle_view.brains[who] != -1: continue
			var chip := Chip.new("", Vector2.ZERO, Vector2(320, 48), "dial")
			chip.font_size = 26
			chip.tint = Ui.SIDES[who]
			chip.stepped.connect(func(way): app.pad.assign(who, Pad.next_source(app.pad.seat_inputs, who, way)))
			input_chips[who] = chip
			add_child(chip)
	name_all()
	show_tab(open)

func shake() -> void: shake_test.caption = Words.PAUSE.input_test if Pad.test_vibration() else Words.PAUSE.input_still

func slider(key: String, knob: Texture2D) -> HSlider:
	var one := HSlider.new()
	var ends_at: Array = {"tempo": [0.5, 1.4], "swift": [0.4, 2.0], "dead": [0.1, 0.6]}.get(key, [0.0, 1.0])
	one.min_value = ends_at[0]
	one.max_value = ends_at[1]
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
	var foot := get_viewport_rect().size.y - Ui.FOOT
	back.position = Vector2(area.end.x - Ui.MAIN.x, foot)
	if quit != null: quit.position = Vector2(area.position.x, foot + 8)
	for i in TABS.size():
		tabs[TABS[i]].position = area.position + Vector2(i * (TAB.x + 12.0), 0)
		tabs[TABS[i]].active = TABS[i] == open
	for which in lists:
		for i in lists[which].size():
			var one: Control = lists[which][i][1]
			one.visible = open == which
			var tall := 28.0 if one is Slider else one.size.y
			one.position = Vector2(area.position.x + LABEL, top() + i * ROW + (ROW - tall) * 0.5)
			one.size = Vector2(left() - LABEL - (NUMBER if one is Slider else 0.0), tall)
	pads.visible = open == "pad"
	pads.position = Vector2(area.position.x, top() + lists.pad.size() * ROW + 32)
	anew.visible = open == "pad"
	anew.position = Vector2(pads.position.x + pads.size.x + 16, pads.position.y)
	shake_test.visible = open == "pad"
	shake_test.position = Vector2(right(), top())
	shake_test.disabled = Pad.buzz <= 0.0 or Pad.sources().size() <= 2
	var y := top() + 132.0
	for who in input_chips:
		var chip: Chip = input_chips[who]
		chip.visible = open == "pad"
		chip.caption = Pad.source_name(app.pad.seat_inputs.get(who, ""))
		chip.position = Vector2(right(), y)
		chip.size.x = frame().end.x - right()
		y += 74.0

func shown_rows() -> Array: return lists.get(open, [])

func _process(_delta: float) -> void:
	arrange()
	about = ""
	if lists.has(open):
		for i in rows.size(): if Rect2(frame().position.x, top() + i * ROW, left(), ROW).has_point(Ui.mouse(self)): about = rows[i][0]
	queue_redraw()

func name_all() -> void:
	output.caption = Words.PAUSE.outputs[app.settings.output]
	marks.caption = Words.PAUSE.marks[app.settings.pad]
	buzz.caption = Words.PAUSE.buzzes[app.settings.buzz]
	ends.caption = Words.PAUSE.ends[1 if app.settings.twice else 0]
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
	if shared != "" and app.battle_view != null:
		# Friends elsewhere cannot be stopped, and somebody who only looks up a rule should know.
		var view: BattleView = app.battle_view
		var mine := view.limit > 0.0 and view.left >= 0.0 and not view.away()
		var line: String = Words.NET.goes_on + (" " + Words.NET.goes_left % BattleView.clock_words(view.left) if mine else "")
		Ui.text(self, Vector2(quit.position.x + quit.size.x + 32, quit.position.y + 48), line, 26, Ui.RED.lightened(0.3) if mine and view.left <= BattleView.NEAR else Ui.MUTED)
	match open:
		"game", "pad": draw_settings()
		"keys": draw_keys()
		"rules": draw_rules()

func draw_settings() -> void:
	var from := frame().position.x
	for i in rows.size():
		var y := top() + i * ROW
		if i > 0: Ui.rule(self, Vector2(from, y), left(), Color(Ui.PAPER, 0.12), 1.0)
		Ui.text(self, Vector2(from, y + ROW * 0.5 + 9), Words.PAUSE.names[rows[i][0]], 28, Ui.GOLD if about == rows[i][0] else Ui.PAPER)
		if rows[i][1] is Slider: Ui.text(self, Vector2(from + left() - NUMBER, y + ROW * 0.5 + 9), Words.PAUSE.percent % roundi(rows[i][1].value * 100.0), 26, Ui.PAPER, "bold", HORIZONTAL_ALIGNMENT_RIGHT, NUMBER)
	var wide := frame().end.x - right()
	var y := top()
	if open == "pad":
		y += 68.0
		if not input_chips.is_empty():
			Ui.text(self, Vector2(right(), y + 22), Words.PAUSE.input_device, 29, Ui.GOLD, "head")
			y += 64.0
			for who in input_chips:
				Ui.text(self, Vector2(right(), y - 5), Words.PAUSE.input_player % (who + 1), 23, Ui.SIDES[who], "head")
				y += 74.0
			y += 12.0
	if lost: y += draw_lost(Vector2(right(), y), wide) + 24
	if battle() != null and open == "game":
		y += draw_goal(Vector2(right(), y), wide) + 24
	# What the chosen setting does.
	var line: String = Words.PAUSE.abouts.get(about, "")
	if line == "": return
	Ui.text(self, Vector2(right(), y + 34), Words.PAUSE.names[about], 34, Ui.GOLD, "head")
	Ui.block(self, Vector2(right(), y + 76), line, wide, 28, Ui.PAPER)
	if about == "dead" and Pad.on: draw_stick(Vector2(right() + 90, y + 230))

## The right stick as it is now: while the dot stays in the grey middle, the camera stays too.
func draw_stick(at: Vector2) -> void:
	var lean: Vector2 = app.pad.stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y).limit_length(1.0)
	var moves := maxf(absf(lean.x), absf(lean.y)) > Pad.dead
	draw_circle(at, 80.0, Color(Ui.PAPER, 0.4), false, 2.0, true)
	draw_rect(Rect2(at - Vector2.ONE * 80.0 * Pad.dead, Vector2.ONE * 160.0 * Pad.dead), Color(Ui.PAPER, 0.22))
	draw_circle(at + lean * 80.0, 9.0, Ui.GOLD if moves else Ui.PAPER, true, -1.0, true)

## Why the match has stopped by itself. Returns its height.
func draw_lost(at: Vector2, wide: float) -> float:
	var tall := 76.0 + Ui.font().get_multiline_string_size(Ui.tie(Words.PAUSE.lost_about), HORIZONTAL_ALIGNMENT_LEFT, wide - 56, 28).y
	Ui.plate(self, Rect2(at, Vector2(wide, tall)), Ui.RED.lerp(Ui.INK, 0.82), Color(0, 0, 0, 0), false)
	draw_rect(Rect2(at, Vector2(8, tall)), Ui.RED)
	Ui.text(self, at + Vector2(32, 44), Words.PAUSE.lost, 32, Ui.PAPER, "head")
	Ui.block(self, at + Vector2(32, 84), Words.PAUSE.lost_about, wide - 56, 28, Ui.PAPER)
	return tall

## What it is all about just now, before any general rules. Returns its height.
func draw_goal(at: Vector2, wide: float) -> float:
	var now := battle()
	var goal := Words.goal(now, true)
	var tall := 68.0 + Ui.font("bold").get_multiline_string_size(Ui.tie(goal), HORIZONTAL_ALIGNMENT_LEFT, wide - 56, 32).y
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
	var entries: Array = Words.KEYS_PAD.duplicate(true)
	if Pad.steam.native():
		entries[7] = ["rs", Words.PAD_MAP.rs[0]]
		entries.insert(8, ["r3", Words.PAUSE.steam_reset])
	var row_height := 42 if Pad.steam.native() else 46
	for entry in entries:
		var x := right()
		var labels: PackedStringArray = entry[0].split("  ")
		for label in labels:
			Glyph.draw(self, label, Vector2(x + Glyph.wide(label, 34) * 0.5, y + 23), 34)
			x += Glyph.wide(label, 34) + 8
		var label_x := maxf(right() + 184, x)
		var description: String = entry[1] + (" " + Words.PAUSE.ends[1 if Pad.twice else 0] if entry[0] == "view" else "")
		Ui.text(self, Vector2(label_x, y + 32), description, Chip.fit(description, 26, frame().end.x - label_x, "body"), Ui.PAPER)
		y += row_height
	if Pad.steam_emulated():
		Ui.block(self, Vector2(right(), y + 22), Words.PAUSE.steam_legacy, frame().end.x - right(), 24, Ui.GOLD)

func draw_rules() -> void:
	var area := frame()
	var y := top()
	if battle() != null: y += draw_goal(Vector2(area.position.x, y), area.size.x) + 16
	var wide := (area.size.x - 64) * 0.5
	var side := 120.0
	var column := wide - side - 28
	# All in one size, the largest that fits; every row is as high as the longer of its two texts.
	var letters := 28
	var heights := []
	while true:
		heights = range(0, Words.HELP.size(), 2).map(func(i): return maxf(side + 8, 72 - Ui.font().get_ascent(letters)
			+ maxf(Ui.tall(Words.by(Words.HELP[i][1]), column, letters), Ui.tall(Words.by(Words.HELP[i + 1][1]), column, letters))))
		if letters == 20 or heights[0] + heights[1] + heights[2] + 24 <= area.end.y - y: break
		letters -= 1
	var gap := clampf((area.end.y - y - heights[0] - heights[1] - heights[2]) * 0.5, 8, 44)
	for i in Words.HELP.size():
		var at := Vector2(area.position.x + i % 2 * (wide + 64), y)
		if i % 2: y += heights[i / 2] + gap
		var face := Rect2(at + Vector2(0, 8), Vector2.ONE * side)
		draw_rect(face, Ui.SHELL)
		var shot := Portraits.of(FACES[i][0], Ui.tones[0], Ui.flags[0])
		if FACES[i][0] == "charger": Ui.icon(self, "charger", face.get_center(), side * 0.32, Ui.PAPER)
		elif shot != null: draw_texture_rect(shot, face, false)
		Ui.stamp(self, face.end - Vector2(20, 20), FACES[i][1], 40, Ui.INK, Ui.GOLD)
		Ui.text(self, at + Vector2(side + 28, 38), Words.HELP[i][0], 34, Ui.GOLD, "head")
		Ui.block(self, at + Vector2(side + 28, 72), Words.by(Words.HELP[i][1]), column, letters, Ui.PAPER)
