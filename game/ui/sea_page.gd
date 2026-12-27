class_name SeaPage
extends Control
## Background of the screens without a 3D scene: a reef tank at night, see page.gdshader.
## All of them share one frame: the title above on the left, ways out below on the left, the main button below on the right.

var time := 0.0
var water: ColorRect
var main: Chip               # Enter presses it
var out: Chip                # Escape presses it

## Whatever else than a Chip can be chosen here, for the gamepad: {rect, act}, "turn" when it goes both ways, "best" for the first choice.
func targets() -> Array: return []

func _process(delta: float) -> void:
	if main != null: main.pad = "menu"
	if out != null: out.pad = "b"
	time += delta
	queue_redraw()

func sea() -> void:
	if water == null:
		water = ColorRect.new()
		water.show_behind_parent = true
		water.mouse_filter = MOUSE_FILTER_IGNORE
		water.material = ShaderMaterial.new()
		water.material.shader = preload("res://game/shaders/page.gdshader")
		add_child(water)
	water.size = size
	water.material.set_shader_parameter("room", size)
	# Marine snow.
	for i in 60:
		var p := Vector2(fmod(i * 283.0 + time * (3.0 + i % 5), size.x), fmod(time * (5.0 + fmod(i * 3.7, 9.0)) + i * 211.0, size.y))
		draw_circle(p, 1.0 + fmod(i * 0.7, 1.8), Color(0.75, 0.85, 1.0, 0.10 + 0.05 * (i % 4)))

func page(rect: Rect2, lit := false) -> void: Ui.plate(self, rect, Ui.RAISED if lit else Color(Ui.PANEL, 0.92), Color(Ui.LINE, 0.6), true, 2.0)

func specimen(kind: String, middle: Vector2, side: float, player := 0) -> void: Ui.badge(self, kind, Rect2((middle - Vector2.ONE * side * 0.5).round(), Vector2.ONE * side), player)

func frame() -> Rect2: return Ui.frame(size)

func heading(title: String, note := "") -> void:
	var area := frame()
	Ui.neon(self, Vector2(area.position.x - 4, 136), title, Chip.fit(title, 96, area.size.x, "title"))
	if note != "": Ui.text(self, Vector2(area.position.x, 132), note, 44, Ui.GOLD, "head", HORIZONTAL_ALIGNMENT_RIGHT, area.size.x)

## The last row of the page.
func foot(links: Array) -> void:
	var area := frame()
	var y := size.y - Ui.FOOT
	if main != null: main.position = Vector2(area.end.x - main.size.x, y + (Ui.MAIN.y - main.size.y) * 0.5)
	var x := area.position.x
	for chip in links:
		chip.position = Vector2(x, y + (Ui.MAIN.y - chip.size.y) * 0.5)
		if chip.visible: x += chip.size.x + 20.0

static func main_chip(label: String) -> Chip:
	var chip := Chip.new(label, Vector2.ZERO, Ui.MAIN, "solid")
	chip.hot = true
	chip.font_size = 48
	return chip

func press(code: int) -> bool:
	var chip := out if code == KEY_ESCAPE else (main if code in [KEY_ENTER, KEY_KP_ENTER] else null)
	if chip == null or not chip.visible or chip.disabled: return false
	chip.pressed.emit()
	return true

## A choice: a picture above, words below. Returns the place for the picture.
func card(rect: Rect2, lit: bool, title: String, about: String, words: float, letters := 26) -> Rect2:
	if lit: Ui.shine(self, rect, Ui.GOLD, 0.32, 28)
	page(rect, lit)
	var band := Rect2(rect.position, Vector2(rect.size.x, rect.size.y - words))
	draw_rect(band, Color(Ui.SHELL, 0.9) if not lit else Ui.RAISED.lightened(0.07))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6 if lit else 3)), Ui.GOLD if lit else Color(Ui.AQUA, 0.55))
	var from := Vector2(rect.position.x + 28, band.end.y)
	Ui.text(self, from + Vector2(-2, 54), title, Chip.fit(title, 52, rect.size.x - 56, "title"), Ui.PAPER, "title")
	Ui.block(self, from + Vector2(0, 62 + letters), about, rect.size.x - 56, letters, Ui.MUTED if not lit else Ui.PAPER)
	return band
