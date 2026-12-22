class_name SeaPage
extends Control
## Background of the screens without a 3D scene: the last light before the bottom, and one steel panel.

var time := 0.0
var water: GradientTexture2D

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func sea() -> void:
	if water == null:
		water = GradientTexture2D.new()
		water.fill_from = Vector2(0.3, 0)
		water.fill_to = Vector2(0.5, 1)
		water.gradient = Gradient.new()
		water.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		water.gradient.colors = PackedColorArray([Color("1d4850"), Color("0b242b"), Color("04090c")])
	draw_texture_rect(water, Rect2(Vector2.ZERO, size), false)
	for i in 7:
		var x := size.x * (0.02 + i * 0.16) + sin(time * 0.2 + i) * 30.0
		var wide := 60.0 + 50.0 * fmod(i * 1.7, 1.0)
		var alpha := 0.022 + 0.014 * sin(time * 0.5 + i * 2.0)
		draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + wide, 0), Vector2(x + wide * 2.4 - 260, size.y), Vector2(x - 320, size.y)]), PackedColorArray([Color(0.7, 1, 0.95, alpha), Color(0.7, 1, 0.95, alpha), Color(0.7, 1, 0.95, 0), Color(0.7, 1, 0.95, 0)]))
	# Marine snow.
	for i in 60:
		var p := Vector2(fmod(i * 283.0 + time * (3.0 + i % 5), size.x), fmod(time * (5.0 + fmod(i * 3.7, 9.0)) + i * 211.0, size.y))
		draw_circle(p, 1.0 + fmod(i * 0.7, 1.8), Color(0.7, 0.9, 0.9, 0.10 + 0.05 * (i % 4)))

func page(rect: Rect2, lit := false) -> void:
	for i in 4: Ui.fill(self, Rect2(rect.position + Vector2(0, 8), rect.size).grow(i * 6.0), Color(0, 0, 0, 0.10), 14 + i * 4)
	Ui.plate(self, rect, Color("1d2b30") if lit else Color(Color("121c20"), 0.94), Ui.GOLD if lit else Color(Ui.PAPER, 0.28), 24.0 / 1.6)

func specimen(kind: String, middle: Vector2, radius: float, player := 0) -> void: Ui.badge(self, kind, middle, radius, player)
