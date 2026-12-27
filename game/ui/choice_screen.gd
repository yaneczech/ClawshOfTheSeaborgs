class_name ChoiceScreen
extends SeaPage
## One question and two or three answers: a small advantage for the rest of the way, or how the claim should end.

signal chosen(index: int)
const GAP := 32.0
const WORDS := 192.0
var title := ""
var options: Array[Dictionary] = []      # {"title", "about", "icon" or "who"}
var hot := -1
var closed := false

func _ready() -> void: mouse_filter = MOUSE_FILTER_STOP

func spot(index: int) -> Rect2:
	var area := frame()
	var wide := floorf((area.size.x - (options.size() - 1) * GAP) / options.size())
	return Rect2(area.position + Vector2(index * (wide + GAP), 24), Vector2(wide, minf(680.0, area.size.y - 24)))

func _process(delta: float) -> void:
	super(delta)
	hot = -1
	for i in options.size(): if spot(i).has_point(Ui.mouse(self)): hot = i
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hot >= 0 else CURSOR_ARROW

func targets() -> Array: return range(options.size()).map(func(i): return {"rect": spot(i), "act": take.bind(i)})

func take(index: int) -> void:
	if closed: return
	closed = true
	Sfx.play("reward", 0.0, -6.0)
	chosen.emit(index)

func _gui_input(event: InputEvent) -> void:
	if closed or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT): return
	for i in options.size():
		if not spot(i).has_point(event.position): continue
		take(i)
		return

func _draw() -> void:
	sea()
	heading(title)
	for i in options.size():
		var one := options[i]
		var band := card(spot(i), hot == i, one.title, one.about, WORDS, 30)
		var side := minf(400.0, band.size.y - 64.0)
		if one.has("icon"): Ui.icon(self, one.icon, band.get_center(), 104, Ui.GOLD if hot == i else Ui.PAPER)
		elif one.who == "ship": StoryScreen.machine(self, Rect2(band.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side), time)
		else: specimen(Story.PEOPLE[one.who][1], band.get_center(), side, Story.PEOPLE[one.who][2])
