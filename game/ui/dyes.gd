class_name Dyes
extends Control
## The four colours of the teams side by side; the one that is worn has a frame. The sign and the name are chosen apart from it.

signal chosen(tone: int)
const GAP := 10.0
var side := 32.0
var mine := 0
var columns := 4
var may: Callable = func(_tone): return true      # whether it is allowed to be taken
var hot := -1

func _init(many := 4) -> void:
	columns = many
	if many < 4: side = 24.0
	size = spot(3).end if many == 4 else Vector2(spot(1).end.x, spot(3).end.y)

func spot(tone: int) -> Rect2: return Rect2(Vector2(tone % columns, tone / columns) * (side + GAP), Vector2.ONE * side)

func _process(_delta: float) -> void:
	hot = -1
	if is_visible_in_tree(): for tone in 4: if spot(tone).grow(GAP * 0.5).has_point(Ui.mouse(self)) and may.call(tone): hot = tone
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hot >= 0 else CURSOR_ARROW
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT): return
	accept_event()
	for tone in 4:
		if spot(tone).grow(GAP * 0.5).has_point(event.position): pick(tone)

func pick(tone: int) -> void:
	if tone == mine or not may.call(tone): return
	Sfx.play("select", 0.04, -8.0)
	chosen.emit(tone)

func _draw() -> void:
	for tone in 4:
		var rect := spot(tone)
		var open: bool = tone == mine or may.call(tone)
		draw_rect(rect.grow(-3), Color(Ui.FACTIONS[tone], 1.0 if open else 0.22))
		if tone == mine: draw_rect(rect.grow(1), Ui.PAPER, false, 3.0)
		elif open: draw_rect(rect.grow(-1), Color(Ui.AQUA, 1.0 if tone == hot else 0.42), false, 2.0)
