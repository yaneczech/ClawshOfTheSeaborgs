class_name PauseScreen
extends Control
## Help, keys and settings; the same page from the menu and from a match.

signal closed
signal leave
signal picture
signal speak(language: String)
var app: Node
var in_menu := false
var drill := false           # leaving an exercise loses nothing
var shared := ""             # "host" or "guest" in a match with friends elsewhere
const LABEL := 240.0         # from the name of a setting to the setting
const ROW := 48.0
const SETTINGS := 572.0
var voice_chip := Chip.new("", Vector2.ZERO, Vector2(320, 44), "switch")
var news_chip := Chip.new("", Vector2.ZERO, Vector2(320, 44), "switch")
var tongue := Chip.new("", Vector2.ZERO, Vector2(320, 40), "dial")
var comic_chip := Chip.new("", Vector2.ZERO, Vector2(320, 44), "switch")

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var area := frame()
	var foot := get_viewport_rect().size.y - Ui.FOOT
	var back := SeaPage.main_chip(Words.PAUSE.done if in_menu else Words.PAUSE.back)
	back.position = Vector2(area.end.x - Ui.MAIN.x, foot)
	back.pressed.connect(func(): closed.emit())
	add_child(back)
	var looks := Chip.new(Words.PICTURE.open, Vector2(back.position.x - 24 - 280, foot), Vector2(280, Ui.MAIN.y), "solid")
	looks.font_size = 40
	looks.pressed.connect(func(): picture.emit())
	add_child(looks)
	if not in_menu:
		var quit := Chip.new(Words.PAUSE.leave if not drill else Words.PAUSE.leave_drill, Vector2(area.position.x, foot + 8), Vector2(320, 80), "link")
		if not drill: quit.sub = Words.PAUSE["leave_" + shared] if shared != "" else Words.PAUSE.leave_kept
		quit.pressed.connect(func(): leave.emit())
		add_child(quit)
	var knob := make_knob()
	for index in 3:
		var key: String = ["music", "sound", "tempo"][index]
		var slider := HSlider.new()
		slider.min_value = 0.5 if key == "tempo" else 0.0
		slider.max_value = 1.4 if key == "tempo" else 1.0
		slider.step = 0.05
		slider.value = app.settings[key]
		slider.position = Vector2(right() + LABEL, SETTINGS + 10 + (index + first()) * ROW)
		slider.size = Vector2(area.end.x - right() - LABEL, 28)
		slider.focus_mode = Control.FOCUS_NONE
		for part in [["slider", Color(Ui.PAPER, 0.22)], ["grabber_area", Ui.PAPER], ["grabber_area_highlight", Ui.GOLD]]:
			var bar := StyleBoxFlat.new()
			bar.bg_color = part[1]
			bar.set_corner_radius_all(2)
			bar.content_margin_top = 2
			bar.content_margin_bottom = 2
			slider.add_theme_stylebox_override(part[0], bar)
		for state in ["grabber", "grabber_highlight"]: slider.add_theme_icon_override(state, knob)
		slider.value_changed.connect(func(v): app.settings[key] = v; app.apply_settings())
		add_child(slider)
	for entry in [[voice_chip, "voice", 3], [comic_chip, "comics", 4], [news_chip, "updates", 5]]:
		var chip: Chip = entry[0]
		chip.position = Vector2(right() + LABEL, SETTINGS + (entry[2] + first()) * ROW + 2)
		chip.font_size = 26
		chip.pressed.connect(func(): app.settings[entry[1]] = not app.settings[entry[1]]; app.apply_settings(); name_voice())
		add_child(chip)
	news_chip.visible = not Updates.store
	# A match keeps the language it began with.
	tongue.visible = in_menu
	tongue.position = Vector2(right() + LABEL, SETTINGS + 4)
	tongue.size.x = area.end.x - tongue.position.x
	tongue.font_size = 26
	tongue.caption = Words.LANGUAGES[Words.language]
	tongue.stepped.connect(func(way: int):
		var all: Array = Words.LANGUAGES.keys()
		speak.emit(all[posmod(all.find(Words.language) + way, all.size())]))
	add_child(tongue)
	name_voice()

## The language stands above the others, but only in the menu.
func first() -> int: return 1 if in_menu else 0

func name_voice() -> void:
	voice_chip.active = app.settings.voice
	comic_chip.active = app.settings.comics
	news_chip.active = app.settings.updates
	news_chip.caption = Words.PAUSE.watch if app.settings.updates else Words.PAUSE.ignore
	voice_chip.caption = Words.PAUSE.on if app.settings.voice else Words.PAUSE.off
	comic_chip.caption = Words.PAUSE.drawn if app.settings.comics else Words.PAUSE.plain

func make_knob() -> Texture2D:
	var picture := Image.create(22, 22, false, Image.FORMAT_RGBA8)
	for x in 22:
		for y in 22: picture.set_pixel(x, y, Color(Ui.PAPER, clampf(10.5 - Vector2(x - 10.5, y - 10.5).length(), 0, 1)))
	return ImageTexture.create_from_image(picture)

func frame() -> Rect2: return Ui.frame(get_viewport_rect().size)
func right() -> float: return roundf(frame().position.x + frame().size.x * 0.60)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.INK, 1.0 if in_menu else 0.95))
	var area := frame()
	Ui.neon(self, Vector2(area.position.x - 4, 136), Words.PAUSE.help if in_menu else Words.PAUSE.title, 96)
	Ui.text(self, Vector2(area.position.x, 132), Words.PAUSE.version % Updates.current(), 26, Ui.MUTED, "body", HORIZONTAL_ALIGNMENT_RIGHT, area.size.x)
	var y := area.position.y
	var width := right() - area.position.x - 96
	for entry in Words.HELP:
		Ui.rule(self, Vector2(area.position.x, y), width, Color(Ui.PAPER, 0.18))
		Ui.text(self, Vector2(area.position.x, y + 42), entry[0], 34, Ui.GOLD, "head")
		Ui.block(self, Vector2(area.position.x + 184, y + 40), entry[1], width - 184, 26, Ui.PAPER)
		y += 122
	y = area.position.y
	width = area.end.x - right()
	Ui.rule(self, Vector2(right(), y), width, Color(Ui.PAPER, 0.18))
	for entry in Words.KEYS:
		var x := right()
		for label in entry[0].split("  "): x += Ui.key(self, Vector2(x, y + 10), label) + 8
		Ui.text(self, Vector2(right() + LABEL, y + 37), entry[1], 26, Ui.MUTED)
		y += 41
	Ui.rule(self, Vector2(right(), SETTINGS - 9), width, Color(Ui.PAPER, 0.18))
	var names := ["language"] if in_menu else []
	names += ["music", "sound", "tempo", "voice", "comics"]
	if not Updates.store: names.append("updates")
	for index in names.size(): Ui.text(self, Vector2(right(), SETTINGS + 33 + index * ROW), Words.PAUSE[names[index]], 26, Ui.PAPER)
