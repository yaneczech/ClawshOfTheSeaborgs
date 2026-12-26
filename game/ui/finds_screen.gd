class_name FindsScreen
extends SeaPage
## What the player has poked in the reef so far.

signal back
const GAP := 24.0
var found: Array = []

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	out = Chip.new(Words.FINDS.back, Vector2.ZERO, Vector2(160, 56), "link")
	out.pressed.connect(func(): back.emit())
	add_child(out)

func _draw() -> void:
	sea()
	heading(Words.FINDS.title, Words.FINDS.count % [found.size(), Toy.KINDS.size()])
	foot([out])
	var area := frame()
	for index in Toy.KINDS.size():
		var kind: String = Toy.KINDS[index]
		# Three above, the rest below: no hole in the page.
		var row := 0 if index < 3 else 1
		var many := 3 if row == 0 else Toy.KINDS.size() - 3
		var room := Vector2(floorf((area.size.x - (many - 1) * GAP) / many), floorf((area.size.y - GAP) / 2.0))
		var rect := Rect2(area.position + Vector2(index - 3 * row, row) * (room + Vector2.ONE * GAP), room)
		var known := kind in found
		page(rect)
		var side := minf(room.y - 32.0, room.x * (0.42 if row == 0 else 0.34))
		var picture := Rect2(rect.position + Vector2(16, (room.y - side) * 0.5), Vector2.ONE * side)
		if known: Ui.badge(self, "toy_" + kind, picture)
		else:
			draw_rect(picture, Color(Ui.SHELL, 0.8))
			Ui.text(self, picture.position + Vector2(0, side * 0.5 + 34), "?", 96, Ui.LINE, "title", HORIZONTAL_ALIGNMENT_CENTER, side)
		var x := picture.end.x + (24.0 if row == 0 else 16.0)
		var wide := rect.end.x - 12.0 - x
		var title: String = Words.TOYS[kind].name if known else Words.FINDS.unknown
		var y := rect.position.y + room.y * 0.5 - 62.0 + Ui.block(self, Vector2(x, rect.position.y + room.y * 0.5 - 52.0), title, wide, 34, Ui.PAPER if known else Ui.QUIET, "head")
		Ui.block(self, Vector2(x, y + 20.0), Words.TOYS[kind].about if known else Words.FINDS.hint, wide, 26, Ui.MUTED if known else Ui.QUIET)
