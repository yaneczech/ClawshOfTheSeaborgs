class_name FeatNote
extends Control
## Says what has just been earned, one thing after another and never while something is still happening on the board.

const LONG := 4.2
const ROOM := Vector2(640, 112)
var app: Node
var queue := []              # [icon, small line, large line]
var age := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func announce(mark: String, about: String, title: String) -> void: queue.append([mark, about, title])

## The page says it all.
func hush() -> void:
	queue.clear()
	age = 0.0
	queue_redraw()

func quiet() -> bool: return not app.swapping and app.overlay == null and (app.battle_view == null or not app.battle_view.rolling)

func _process(delta: float) -> void:
	if queue.is_empty() or (age == 0.0 and not quiet()): return
	if age == 0.0: Sfx.play("unlock", 0.0, -5.0)
	age += delta / maxf(Engine.time_scale, 0.01)
	if age >= LONG:
		queue.pop_front()
		age = 0.0
	queue_redraw()

func _draw() -> void:
	if queue.is_empty() or age == 0.0: return
	var one: Array = queue[0]
	var there := minf(1.0, minf(age, LONG - age) * 5.0)
	var rect := Rect2(Vector2((size.x - ROOM.x) * 0.5, size.y - ROOM.y - 32.0 + (0.0 if Stage.calm else (1.0 - there) * 40.0)).round(), ROOM)
	modulate.a = there
	Ui.plate(self, rect, Ui.PANEL, Ui.GOLD, true, 3.0)
	Ui.icon(self, one[0], rect.position + Vector2(62, 56), 34, Ui.GOLD)
	Ui.text(self, rect.position + Vector2(122, 40), one[1], 24, Ui.MUTED)
	Ui.text(self, rect.position + Vector2(122, 84), one[2], Chip.fit(one[2], 42, ROOM.x - 150, "head"), Ui.PAPER, "head")
