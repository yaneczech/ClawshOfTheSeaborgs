class_name DrillsScreen
extends SeaPage
## The training ground: three rows per page; what is done is ticked off.

signal chosen(index: int)
signal back
const GAP := 20.0
const LABEL := 40.0
var done: Array = []         # keys of the exercises
var hot := -1
const PAGE_ROWS := 3
var page_no := 0
var previous := Chip.new(Words.DRILL.previous, Vector2.ZERO, Vector2(180, 56), "link")
var next_page := Chip.new(Words.DRILL.next_page, Vector2.ZERO, Vector2(180, 56), "link")

func page_count() -> int: return ceili(float(Drills.ROWS.size()) / PAGE_ROWS)
func on_page(index: int) -> bool: return Drills.place(index).y / PAGE_ROWS == page_no
func page_change(way: int) -> void:
	page_no = clampi(page_no + way, 0, page_count() - 1)
	if is_instance_valid(Pad.active): Pad.active.reset_focus()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	out = Chip.new(Words.DRILL.back, Vector2.ZERO, Vector2(160, 56), "link")
	out.pressed.connect(func(): back.emit())
	main = main_chip(Words.DRILL.again if following() < 0 else Words.DRILL.start % (following() + 1))
	main.pressed.connect(func(): chosen.emit(maxi(0, following())))
	if following() >= 0: page_no = Drills.place(following()).y / PAGE_ROWS
	previous.pressed.connect(page_change.bind(-1))
	next_page.pressed.connect(page_change.bind(1))
	for chip in [out, main, previous, next_page]: add_child(chip)

## The first one that is not done yet.
func following() -> int:
	for index in Drills.many(): if Drills.LIST[index].key not in done: return index
	return -1

func spot(index: int) -> Rect2:
	var area := frame()
	var at := Drills.place(index)
	var many := Drills.in_row(at.y)
	var rows := mini(PAGE_ROWS, Drills.ROWS.size() - page_no * PAGE_ROWS)
	at.y -= page_no * PAGE_ROWS
	var room := Vector2(floorf((area.size.x - (many - 1) * GAP) / many), floorf((area.size.y - (rows - 1) * GAP) / rows))
	return Rect2(area.position + Vector2(at) * (room + Vector2.ONE * GAP) + Vector2(0, LABEL), room - Vector2(0, LABEL))

## A name that would have to shrink too much stands on two lines, as even as they get.
static func in_lines(name: String, room: float) -> Array:
	if Chip.fit(name, 30, room, "head") >= 26 or not name.contains(" "): return [name]
	var words := name.split(" ")
	var best := [name]
	for cut in range(1, words.size()):
		var both := [" ".join(words.slice(0, cut)), " ".join(words.slice(cut))]
		var long := func(pair: Array) -> float: return pair.map(func(line): return Ui.wide(line, 26, "head")).max()
		if best.size() == 1 or long.call(both) < long.call(best): best = both
	return best

func _process(delta: float) -> void:
	super(delta)
	hot = -1
	for i in Drills.many(): if on_page(i) and spot(i).has_point(Ui.mouse(self)): hot = i
	previous.disabled = page_no == 0
	next_page.disabled = page_no + 1 == page_count()
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hot >= 0 else CURSOR_ARROW

func targets() -> Array: return range(Drills.many()).filter(on_page).map(func(i): return {"rect": spot(i), "act": take.bind(i)})

func take(index: int) -> void:
	Sfx.play("click")
	chosen.emit(index)

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT): return
	for i in Drills.many():
		if not on_page(i) or not spot(i).has_point(event.position): continue
		take(i)
		return

func _draw() -> void:
	sea()
	heading(Words.DRILL.title, Words.DRILL.count % [range(Drills.many()).filter(func(i): return Drills.LIST[i].key in done).size(), Drills.many()])
	# Use the larger translated caption for both controls and keep the footer
	# positions derived from their real widths.
	var navigation_width := maxf(Ui.wide(previous.caption, previous.font_size, "head"), Ui.wide(next_page.caption, next_page.font_size, "head")) + 56
	previous.size.x = navigation_width
	next_page.size.x = navigation_width
	foot([out, previous, next_page])
	var label: String = Words.DRILL.page % [page_no + 1, page_count()]
	var label_at := next_page.position + Vector2(next_page.size.x + 24, 38)
	if label_at.x + Ui.wide(label, 28, "head") > main.position.x - 24:
		label_at = Vector2(frame().end.x - Ui.wide(label, 28, "head"), 164)
	Ui.text(self, label_at, label, 28, Ui.MUTED, "head")
	for index in Drills.many():
		if not on_page(index): continue
		var drill: Dictionary = Drills.LIST[index]
		var rect := spot(index)
		var known: bool = drill.key in done
		var lit := hot == index
		var now := index == following()
		if lit: Ui.shine(self, rect, Ui.GOLD, 0.32, 24)
		page(rect, lit)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6 if lit else 3)), Ui.GOLD if lit else (Ui.GOOD if known else Color(Ui.AQUA, 0.55)))
		var name: String = Words.DRILLS[drill.key][0]
		if Drills.place(index).x == 0: Ui.text(self, rect.position - Vector2(0, 12), Words.DRILL.rows[Drills.place(index).y], 28, Ui.MUTED, "head")
		var lines := in_lines(name, rect.size.x - 24)
		var foot_room := 28.0 * lines.size() + 28
		var from := 36.0 if now or known else 0.0       # the tag or tick needs its own space
		var half := minf(40, (rect.size.y - foot_room - from) * 0.5 - 6)
		var middle := Vector2(rect.get_center().x, rect.position.y + from + (rect.size.y - foot_room - from) * 0.5 + 4)
		if Defs.MODULES.has(drill.icon) and not ResourceLoader.exists("res://game/assets/icons/%s.svg" % drill.icon) or drill.icon in Defs.SUPPLIES:
			Ui.slot(self, drill.icon, Rect2(middle - Vector2.ONE * half, Vector2.ONE * half * 2.0))
		else: Ui.icon(self, drill.icon, middle, half, Ui.GOLD if lit else (Ui.GOOD if known else Ui.PAPER))
		for i in lines.size():
			var tall := 30 if lines.size() == 1 else 26
			Ui.text(self, Vector2(rect.position.x, rect.end.y - 22 - 28 * (lines.size() - 1 - i)), lines[i], Chip.fit(lines[i], tall, rect.size.x - 24, "head"), Ui.PAPER, "head", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)
		if now:
			# The one to go on with, said in words as well.
			draw_rect(rect.grow(-1.5), Ui.GOLD, false, 3.0)
			var tip: String = Words.DRILL.here if done.is_empty() else Words.DRILL.on
			var room := Ui.wide(tip, 24, "head") + 24
			draw_rect(Rect2(rect.position, Vector2(room, 36)), Ui.GOLD)
			Ui.text(self, rect.position + Vector2(12, 27), tip, 24, Ui.INK, "head")
		if not known: continue
		var tick := rect.position + Vector2(rect.size.x - 38, 21)
		draw_polyline(PackedVector2Array([tick + Vector2(-2, 0), tick + Vector2(5, 7), tick + Vector2(20, -8)]), Ui.GOOD, 4.0, true)
