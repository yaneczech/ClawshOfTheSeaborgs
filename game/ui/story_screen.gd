class_name StoryScreen
extends SeaPage
## A conversation: one face, one sentence, the next one after a click. The crew stands on the left, offices on the right.

signal done
const SPEED := 55.0          # letters per second
var lines: Array = []
var index := 0
var age := 0.0
var closed := false
var skip := Chip.new(Story.UI.skip, Vector2.ZERO, Vector2(140, 56), "link")

func _ready() -> void:
	out = skip
	mouse_filter = MOUSE_FILTER_STOP
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	skip.pressed.connect(finish)
	add_child(skip)

func _process(delta: float) -> void:
	super(delta)
	age += delta
	skip.position = Vector2(frame().end.x - skip.size.x, 64)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: advance()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and not event.alt_pressed: advance()

## The first click finishes the sentence, the second one moves on.
func advance() -> void:
	if closed: return
	if age * SPEED < lines[index][1].length():
		age = 1000.0
		return
	Sfx.play("select", 0.06, -10.0)
	if index == lines.size() - 1:
		finish()
		return
	index += 1
	age = 0.0

func finish() -> void:
	if closed: return
	closed = true
	done.emit()

func _draw() -> void:
	sea()
	var who: String = lines[index][0]
	var person: Array = Story.PEOPLE[who]
	var right := on_right(who)
	var tone: Color = tone_of(who)
	var talks: bool = age * SPEED < lines[index][1].length()
	var enter := 1.0 - exp(-minf(age, 5.0) * 12.0) if index == 0 or lines[index - 1][0] != who else 1.0
	var area := frame()
	var panel := Rect2(area.position.x, size.y - 352, area.size.x, 288)
	var side := minf(620.0, panel.position.y - 112.0)
	# Whoever spoke last from the other side goes on listening.
	var other := ""
	for k in range(index - 1, -1, -1):
		if on_right(lines[k][0]) != right:
			other = lines[k][0]
			break
	if other != "": face(other, area, panel.position.y, side * 0.72, 0.0, false)
	face(who, area, panel.position.y, side, 1.0 - enter, talks)
	page(panel)
	draw_rect(Rect2(panel.position, Vector2(panel.size.x, 6)), tone)
	Ui.text(self, panel.position + Vector2(48, 72), person[0], 44, tone, "head")
	Ui.block(self, panel.position + Vector2(48, 132), lines[index][1].substr(0, int(age * SPEED)), panel.size.x - 96, 42, Ui.PAPER)
	Ui.gauge(self, Rect2(panel.position + Vector2(48, 256), Vector2(minf(lines.size() * 40.0, 480.0), 6)), index + 1, lines.size(), tone, Color(Ui.PAPER, 0.16), 4.0)
	# What a click does just now, always in the same place.
	var hint: String = Story.UI.whole if talks else (Story.UI.onward if index == lines.size() - 1 else Story.UI.more)
	var edge := panel.end.x - 96
	if not talks: Ui.arrow(self, Vector2(panel.end.x - 64 + (0.0 if Stage.calm else sin(time * 5.0) * 4.0), panel.position.y + 250), 16, 1, tone)
	Ui.text(self, Vector2(edge - 600, panel.position.y + 259), hint, 26, Ui.MUTED, "body", HORIZONTAL_ALIGNMENT_RIGHT, 600)
	edge -= Ui.wide(hint, 26) + 12
	if Pad.on: Glyph.draw(self, "a", Vector2(edge - 16, panel.position.y + 250), 32)
	else: Ui.text(self, Vector2(edge - 300, panel.position.y + 259), Story.UI.click, 26, Ui.PAPER, "bold", HORIZONTAL_ALIGNMENT_RIGHT, 300)

static func tone_of(who: String) -> Color: return Ui.GOOD if who == "ship" else Ui.SIDES[Story.PEOPLE[who][2]]

## Offices stand on the right. When the crew is alone, the ship does.
func on_right(who: String) -> bool:
	if Story.PEOPLE[who][2] == 1: return true
	return who == "ship" and not lines.any(func(l): return Story.PEOPLE[l[0]][2] == 1)

## `away` from 1 to 0 as somebody new comes in. Who only listens stands back in the dark.
func face(who: String, area: Rect2, bottom: float, side: float, away: float, talks: bool) -> void:
	var right := on_right(who)
	var speaks: bool = who == lines[index][0]
	var x := area.end.x - 48 - side if right else area.position.x + 48
	var rect := Rect2(Vector2(x + away * (60.0 if right else -60.0), bottom - side).round(), Vector2.ONE * roundf(side))
	if who == "ship": machine(self, rect, time, talks)
	else: Ui.badge(self, Story.PEOPLE[who][1], rect, Story.PEOPLE[who][2], 1.0 - away, speaks)
	if not speaks: draw_rect(rect, Color(Ui.INK, 0.62))

## The ship has no face, only a green eye that listens and a line that talks.
static func machine(c: CanvasItem, rect: Rect2, clock: float, talks := false) -> void:
	var green := Ui.GOOD
	c.draw_rect(rect, Color("0b1430"))
	var unit := rect.size.x / 100.0
	for i in 25: c.draw_rect(Rect2(rect.position + Vector2(0, i * 4 * unit), Vector2(rect.size.x, unit)), Color(green, 0.035))
	var eye := rect.position + Vector2(50, 40) * unit
	var blink := 0.08 if fmod(clock, 4.3) < 0.13 else 1.0
	c.draw_arc(eye, 25 * unit, 0, TAU, 64, Color(green, 0.35), unit * 1.2, true)
	for i in 12: c.draw_line(eye + Vector2.from_angle(i * TAU / 12 + clock * 0.2) * 28 * unit, eye + Vector2.from_angle(i * TAU / 12 + clock * 0.2) * 31 * unit, Color(green, 0.5), unit, true)
	var look := Vector2(sin(clock * 0.7), cos(clock * 0.9) * 0.5) * 5.0 * unit
	c.draw_set_transform(eye + look, 0.0, Vector2(1.0, blink))
	c.draw_circle(Vector2.ZERO, 13 * unit, green, true, -1.0, true)
	c.draw_circle(Vector2.ZERO, 6 * unit, Color("0b1430"), true, -1.0, true)
	c.draw_circle(Vector2(-4, -5) * unit, 2.4 * unit, Color.WHITE, true, -1.0, true)
	c.draw_set_transform(Vector2.ZERO)
	var wave := PackedVector2Array()
	for i in 81:
		var x := i / 80.0
		var loud := (7.0 if talks else 0.8) * sin(x * PI)
		wave.append(rect.position + Vector2(12 + x * 76, 82 + loud * sin(x * 38.0 + clock * 19.0) * (0.6 + 0.4 * sin(clock * 11.0 + x * 9.0))) * unit)
	c.draw_polyline(wave, green, unit * 1.3, true)
