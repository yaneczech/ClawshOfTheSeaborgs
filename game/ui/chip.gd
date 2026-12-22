class_name Chip
extends Button
## Every button in the game. `look`: solid (main action), quiet (outline-free
## secondary), link (text only) or tile (picture with a caption underneath).

var look := "solid"
var caption := ""
var sub := ""
var icon_name := ""
var picture: Texture2D       # a tile may show the real thing instead of an icon
var number := ""             # damage, in the corner of a tile
var key_hint := ""
var font_size := 30
var active := false
var hot := false            # turns a solid button yellow: this is the thing to do now
var glow := 0.0

func _init(label := "", at := Vector2.ZERO, dimensions := Vector2(200, 64), new_look := "solid") -> void:
	caption = label
	position = at
	size = dimensions
	custom_minimum_size = dimensions
	if new_look == "link": size.x = Ui.wide(label, font_size, "bold") + 8.0
	look = new_look
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(func(): if not disabled: Sfx.play("hover", 0.0, -10.0))
	pressed.connect(func(): Sfx.play("click", 0.05, -4.0))

func _process(delta: float) -> void:
	glow = move_toward(glow, 1.0 if is_hovered() and not disabled else 0.0, delta * 8.0)
	queue_redraw()

func _draw() -> void:
	var fore := Ui.PAPER
	var rect := Rect2(Vector2(0, 2.0 if button_pressed else 0.0), size)
	if look == "tile":
		draw_tile(rect)
		return
	var ink := fore
	match look:
		"solid":
			var base := Ui.GOLD if hot else Color("33474e")
			ink = Ui.INK if hot or glow >= 0.5 else fore
			if disabled: ink = Color(fore, 0.35)
			Ui.plate(self, rect, Color(base.lerp(Ui.GOLD.lightened(0.25) if hot else Ui.GOLD, glow), 0.4 if disabled else 1.0), Color(fore, 0.15 if disabled else 0.5))
		"quiet":
			Ui.plate(self, rect, Color(Ui.INK.lerp(Color("2f444b"), glow), 0.86), Color(Ui.PAPER, 0.12 if disabled else 0.28))
			if disabled: ink = Color(fore, 0.3)
		"link":
			ink = Color(fore, 0.3 if disabled else 1.0)
			ink = ink.lerp(Ui.GOLD, glow)
			Ui.rule(self, Vector2(0, size.y * 0.5 + font_size * 0.62), Ui.wide(caption, font_size, voice()) * glow, Ui.GOLD, 3)
	if icon_name != "" and caption == "":
		Ui.icon(self, icon_name, rect.get_center(), size.y * 0.24, Color(ink, 0.3 if disabled else 1.0))
		return
	var align := HORIZONTAL_ALIGNMENT_LEFT if look == "link" else HORIZONTAL_ALIGNMENT_CENTER
	Ui.text(self, rect.position + Vector2(0, size.y * (0.5 if sub == "" else 0.36) + font_size * 0.35), caption, font_size, ink, voice(), align, size.x)
	if sub != "":
		Ui.text(self, rect.position + Vector2(0, size.y * 0.5 + font_size * 0.86), sub, 19, Color(ink, 0.7), "body", align, -1.0 if look == "link" else size.x)

func draw_tile(rect: Rect2) -> void:
	var side := rect.size.x
	var plate := Rect2(rect.position, Vector2(side, side))
	var ink := Color(Ui.PAPER, 0.34) if disabled else Ui.PAPER
	var base := Color(Ui.INK, 0.62 if disabled else 0.88)
	if active:
		base = Ui.GOLD
		ink = Ui.INK
	elif glow > 0.0: base = Color(Ui.INK.lerp(Color("2f444b"), glow), 0.94)
	Ui.plate(self, plate, base, Color(ink, 0.28), 14)
	if picture != null and not active: Ui.cell(self, plate.get_center(), side * 0.45, Color("5d7478", 0.25 if disabled else 1.0), Color(0, 0, 0, 0))
	if picture != null: draw_texture_rect(picture, plate.grow(-side * 0.13), false, Color(1, 1, 1, 0.35 if disabled else 1.0))
	else: Ui.icon(self, icon_name, plate.get_center(), side * 0.27, ink)
	if number != "":
		draw_colored_polygon(Ui.hexagon(plate.position + Vector2(side - 24, side - 24), 20), Ui.RED if not disabled else Color(Ui.RED, 0.35))
		Ui.text(self, plate.position + Vector2(side - 41, side - 14), number, 28 if number.length() < 2 else 20, Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, 34)
	if key_hint != "": Ui.text(self, plate.position + Vector2(14, 30), key_hint, 18, Color(ink, ink.a * 0.6), "bold")
	var room := side + 24
	Ui.text(self, plate.position + Vector2(-12, side + 27), sub, fit(sub, 21, room), Color(Ui.PAPER, 0.5 if disabled else 1.0), "bold", HORIZONTAL_ALIGNMENT_CENTER, room)

func voice() -> String: return "bold" if look == "link" else "head"

static func fit(line: String, wish: int, room: float, voice_kind := "bold") -> int:
	while wish > 14 and Ui.wide(line, wish, voice_kind) > room: wish -= 1
	return wish
