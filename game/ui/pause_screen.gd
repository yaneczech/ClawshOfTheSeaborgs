class_name PauseScreen
extends Control
## Help, keys and settings; the same page from the menu and from a match.

signal closed
signal leave
var app: Node
var in_menu := false
var voice_chip := Chip.new("", Vector2.ZERO, Vector2(200, 44), "link")

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var area := get_viewport_rect().size
	var back := Chip.new(Words.PAUSE.done if in_menu else Words.PAUSE.back, Vector2(Ui.EDGE, area.y - 176), Vector2(280, 76))
	back.pressed.connect(func(): closed.emit())
	add_child(back)
	if not in_menu:
		var quit := Chip.new(Words.PAUSE.leave, Vector2(Ui.EDGE + 324, area.y - 176), Vector2(320, 76), "link")
		quit.sub = Words.PAUSE.leave_sub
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
		slider.position = Vector2(right() + 220, 700 + index * 52)
		slider.size = Vector2(area.x - Ui.EDGE - right() - 220, 28)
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
	voice_chip.position = Vector2(right() + 220, 852)
	voice_chip.font_size = 23
	voice_chip.pressed.connect(func(): app.settings.voice = not app.settings.voice; app.apply_settings(); name_voice())
	name_voice()
	add_child(voice_chip)

func name_voice() -> void: voice_chip.caption = Words.PAUSE.on if app.settings.voice else Words.PAUSE.off

func make_knob() -> Texture2D:
	var picture := Image.create(22, 22, false, Image.FORMAT_RGBA8)
	for x in 22:
		for y in 22: picture.set_pixel(x, y, Color(Ui.PAPER, clampf(10.5 - Vector2(x - 10.5, y - 10.5).length(), 0, 1)))
	return ImageTexture.create_from_image(picture)

func right() -> float: return get_viewport_rect().size.x * 0.62

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.INK, 1.0 if in_menu else 0.95))
	Ui.text(self, Vector2(Ui.EDGE - 4, 146), Words.PAUSE.help if in_menu else Words.PAUSE.title, 96, Ui.PAPER, "title")
	var y := 210.0
	var width := right() - Ui.EDGE - 96
	for entry in Words.HELP:
		Ui.rule(self, Vector2(Ui.EDGE, y), width, Color(Ui.PAPER, 0.18))
		Ui.text(self, Vector2(Ui.EDGE, y + 48), entry[0], 34, Ui.GOLD, "head")
		Ui.block(self, Vector2(Ui.EDGE + 200, y + 46), entry[1], width - 200, 26, Ui.PAPER)
		y += 124
	y = 210.0
	width = size.x - Ui.EDGE - right()
	Ui.rule(self, Vector2(right(), y), width, Color(Ui.PAPER, 0.18))
	for entry in Words.KEYS:
		Ui.text(self, Vector2(right(), y + 46), entry[0], 23, Ui.PAPER, "bold")
		Ui.text(self, Vector2(right() + 220, y + 46), entry[1], 23, Ui.MUTED)
		y += 50
	Ui.rule(self, Vector2(right(), 664), width, Color(Ui.PAPER, 0.18))
	for index in 4: Ui.text(self, Vector2(right(), 722 + index * 52), Words.PAUSE[["music", "sound", "tempo", "voice"][index]], 23, Ui.PAPER, "bold")
