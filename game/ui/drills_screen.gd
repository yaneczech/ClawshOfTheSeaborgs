class_name DrillsScreen
extends SeaPage
## The training ground: all the exercises in three rows; what is done is ticked off.

signal chosen(index: int)
signal back
const GAP := 20.0
const LABEL := 40.0
var done: Array = []         # keys of the exercises
var hot := -1

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	out = Chip.new(Words.DRILL.back, Vector2.ZERO, Vector2(160, 56), "link")
	out.pressed.connect(func(): back.emit())
	main = main_chip(Words.DRILL.again if following() < 0 else Words.DRILL.start % (following() + 1))
	main.pressed.connect(func(): chosen.emit(maxi(0, following())))
	for chip in [out, main]: add_child(chip)

## The first one that is not done yet.
func following() -> int:
	for index in Drills.LIST.size(): if Drills.LIST[index].key not in done: return index
	return -1

func spot(index: int) -> Rect2:
	var area := frame()
	var many := Drills.LIST.size() / Drills.ROWS
	var room := Vector2(floorf((area.size.x - (many - 1) * GAP) / many), floorf((area.size.y - (Drills.ROWS - 1) * GAP) / Drills.ROWS))
	return Rect2(area.position + Vector2(index % many, index / many) * (room + Vector2.ONE * GAP) + Vector2(0, LABEL), room - Vector2(0, LABEL))

func _process(delta: float) -> void:
	super(delta)
	hot = -1
	for i in Drills.LIST.size(): if spot(i).has_point(Ui.mouse(self)): hot = i
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hot >= 0 else CURSOR_ARROW

func targets() -> Array: return range(Drills.LIST.size()).map(func(i): return {"rect": spot(i), "act": take.bind(i)})

func take(index: int) -> void:
	Sfx.play("click")
	chosen.emit(index)

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT): return
	for i in Drills.LIST.size():
		if not spot(i).has_point(event.position): continue
		take(i)
		return

func _draw() -> void:
	sea()
	heading(Words.DRILL.title, Words.DRILL.count % [done.size(), Drills.LIST.size()])
	foot([out])
	var many := Drills.LIST.size() / Drills.ROWS
	for row in Drills.ROWS: Ui.text(self, spot(row * many).position - Vector2(0, 12), Words.DRILL.rows[row], 28, Ui.MUTED, "head")
	for index in Drills.LIST.size():
		var drill: Dictionary = Drills.LIST[index]
		var rect := spot(index)
		var known: bool = drill.key in done
		var lit := hot == index
		var now := index == following()
		if lit: Ui.shine(self, rect, Ui.GOLD, 0.32, 24)
		page(rect, lit)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6 if lit else 3)), Ui.GOLD if lit else (Ui.GOOD if known else Color(Ui.AQUA, 0.55)))
		var name: String = Words.DRILLS[drill.key][0]
		Ui.icon(self, drill.icon, Vector2(rect.get_center().x, rect.position.y + (rect.size.y - 56) * 0.5 + 4), 40, Ui.GOLD if lit else (Ui.GOOD if known else Ui.PAPER))
		Ui.text(self, Vector2(rect.position.x, rect.end.y - 22), name, Chip.fit(name, 30, rect.size.x - 32, "head"), Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
		if now:
			# The one to go on with, said in words as well.
			draw_rect(rect.grow(-1.5), Ui.GOLD, false, 3.0)
			var tip: String = Words.DRILL.here if done.is_empty() else Words.DRILL.on
			var room := Ui.wide(tip, 24, "head") + 24
			draw_rect(Rect2(rect.position, Vector2(room, 36)), Ui.GOLD)
			Ui.text(self, rect.position + Vector2(12, 27), tip, 24, Ui.INK, "head")
		if not known: continue
		var tick := rect.position + Vector2(rect.size.x - 44, 32)
		draw_polyline(PackedVector2Array([tick + Vector2(-2, 2), tick + Vector2(7, 11), tick + Vector2(24, -9)]), Ui.GOOD, 5.0, true)
