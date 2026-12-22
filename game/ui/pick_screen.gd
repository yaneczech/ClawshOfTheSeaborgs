class_name PickScreen
extends SeaPage
## Which game: the simple one one, the one with everything, or your own. The better choice for now is lit.

signal chosen(game: int)
signal back
const GAP := 40.0
var advised := 0
var hot := -1
var leave := Chip.new(Words.PICK.back, Vector2.ZERO, Vector2(120, 64), "link")

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	leave.pressed.connect(func(): back.emit())
	add_child(leave)

func spot(index: int) -> Rect2:
	var wide := minf(620.0, (size.x - 2 * Ui.EDGE - 2 * GAP) / 3.0)
	return Rect2(size.x * 0.5 + (index - 1.5) * (wide + GAP) + GAP * 0.5, 250, wide, minf(600.0, size.y - 440))

func _process(delta: float) -> void:
	super(delta)
	leave.position = Vector2(spot(0).position.x, size.y - 124)
	hot = -1
	for i in 3:
		if spot(i).has_point(get_local_mouse_position()): hot = i
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hot >= 0 else CURSOR_ARROW

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in 3:
			if spot(i).has_point(event.position):
				Sfx.play("click")
				chosen.emit(i)

func _draw() -> void:
	sea()
	Ui.text(self, Vector2(spot(0).position.x - 4, 180), Words.PICK.title, 120, Ui.PAPER, "title")
	for i in 3:
		var rect := spot(i)
		if hot == i: rect.position.y -= 8.0
		page(rect, hot == i)
		if i == advised:
			var tip: String = Words.PICK.tip if i == 0 else Words.PICK.tip_next
			var tag := Rect2(rect.position + Vector2(rect.size.x - Ui.wide(tip, 28, "head") - 76, -22), Vector2(Ui.wide(tip, 28, "head") + 48, 50))
			Ui.fill(self, tag, Ui.RED, 25)
			Ui.text(self, tag.position + Vector2(24, 35), tip, 28, Ui.PAPER, "head")
		var middle := rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.36)
		match i:
			0:
				specimen("lobster", middle - Vector2(118, 0), 122, 0)
				specimen("crab", middle + Vector2(118, 0), 122, 1)
			1:
				for k in 4:
					var at := middle + Vector2((k % 2 - 0.5) * 168, (k / 2 - 0.5) * 172)
					Ui.cell(self, at, 80, Color("4d6266"), Color(Ui.PAPER, 0.5), 3.0)
					var face := Portraits.of(Defs.BASIC[k])
					if face != null: draw_texture_rect(face, Rect2(at - Vector2.ONE * 60, Vector2.ONE * 120), false)
			2:
				for k in 5: specimen(Defs.BORGS.keys()[k], middle + Vector2((k - 1.0) * 154 if k < 3 else (k - 3.5) * 154, -68 if k < 3 else 68), 80, k % 2)
		Ui.text(self, rect.position + Vector2(44, rect.size.y - 128), Words.GAMES[i][0], 62, Ui.PAPER, "title")
		Ui.block(self, rect.position + Vector2(46, rect.size.y - 84), Words.GAMES[i][1], rect.size.x - 92, 28, Ui.MUTED)
