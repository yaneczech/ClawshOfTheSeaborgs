class_name FeatsScreen
extends SeaPage
## Ten achievements are the ten legs of a langoustine. Each one that is done lights its leg; with all of them she comes alive.

signal back
const GAP := 14.0
const MARKS := {"swim": "fall", "back": "undo", "taxi": "tow", "alibi": "whirl", "pair": "skewer", "soup": "coffee", "bare": "snip", "last": "kick", "nine": "clap", "boss": "hammer"}
var earned: Array = []
var crewed: Array = []

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	out = Chip.new(Words.FEATS.back, Vector2.ZERO, Vector2(160, 56), "link")
	out.pressed.connect(func(): back.emit())
	add_child(out)

func _draw() -> void:
	sea()
	heading(Words.FEATS.title, Words.FEATS.count % [earned.size(), Feats.LIST.size()])
	foot([out])
	var area := frame()
	var done := Feats.whole(earned)
	var room := Vector2(minf(580.0, floorf(area.size.x * 0.345)), floorf((area.size.y - 4 * GAP) / 5.0))
	var middle := Rect2(area.position.x + room.x, area.position.y, area.size.x - 2.0 * room.x, area.size.y)
	var side := minf(middle.size.x * 0.88, area.size.y * 0.72)
	var heart := Vector2(middle.get_center().x, area.position.y + area.size.y * 0.44)
	Ui.shade(self, heart, Vector2.ONE * side * 0.62, 0.6)
	for index in Feats.LIST.size():
		var right := index >= 5
		var row := index % 5
		var rect := Rect2(Vector2(middle.end.x if right else area.position.x, area.position.y + row * (room.y + GAP)), room)
		leg(rect, heart, right, row, side, Feats.LIST[index] in earned)
		draw_feat(rect, Feats.LIST[index])
	var name := Portraits.label([Feats.REWARD, Ui.tones[0], Ui.flags[0], false])
	if Portraits.wholes.has(name):
		var picture: Array = Portraits.wholes[name]
		# The middle of all of her, feelers included, not only of her face.
		var part: Rect2 = picture[1]
		var grow := side / maxf(part.size.x, part.size.y)
		var to := Rect2(heart - part.size * grow * 0.5, part.size * grow)
		draw_texture_rect(picture[0], to, false, Color.WHITE if done else Color(0.20, 0.19, 0.42))
	var title: String = Words.NAMES[Feats.REWARD] if done else Words.FEATS.unknown
	var y := area.end.y - 78.0
	Ui.text(self, Vector2(middle.position.x + 20, y), title, Chip.fit(title, 52, middle.size.x - 40, "title"), Ui.GOLD if done else Ui.PAPER, "title", HORIZONTAL_ALIGNMENT_CENTER, middle.size.x - 40)
	var lines: Array = Words.FEATS.done if done else Words.FEATS.goal
	for i in lines.size(): Ui.text(self, Vector2(middle.position.x + 20, y + 38 + i * 32), lines[i], Chip.fit(lines[i], 26, middle.size.x - 40, "body"), Ui.MUTED, "body", HORIZONTAL_ALIGNMENT_CENTER, middle.size.x - 40)

## Hip, knee and foot; the foot stands on the edge of its card.
func leg(rect: Rect2, heart: Vector2, right: bool, row: int, side: float, lit: bool) -> void:
	var way := 1.0 if right else -1.0
	var foot_at := Vector2(rect.position.x if right else rect.end.x, rect.get_center().y)
	var hip := heart + Vector2(way * side * 0.06, (row - 2) * side * 0.035)      # hidden behind her
	var knee := Vector2(lerpf(hip.x, foot_at.x, 0.62), lerpf(hip.y, foot_at.y, 0.72) - 26.0)
	var color := Ui.GOLD if lit else Ui.LINE
	if lit: draw_polyline([hip, knee, foot_at], Color(color, 0.22), 18.0, true)
	draw_polyline([hip, knee, foot_at], color, 7.0 if lit else 4.0, true)
	for at in [knee, foot_at]:
		draw_circle(at, 10.0 if lit else 7.0, color, true, -1.0, true)
		draw_circle(at, 4.0 if lit else 3.0, Ui.PANEL, true, -1.0, true)

func draw_feat(rect: Rect2, key: String) -> void:
	var lit := key in earned
	page(rect, lit)
	if lit: draw_rect(Rect2(rect.position, Vector2(6, rect.size.y)), Ui.GOLD)
	Ui.icon(self, MARKS[key], Vector2(rect.position.x + 62, rect.get_center().y).round(), 32, Ui.GOLD if lit else Ui.QUIET)
	var x := rect.position.x + 118.0
	var wide := rect.end.x - 20.0 - x
	var words: Array = Words.FEATS.list[key]
	var faces := key == "nine" and not lit
	var top := rect.get_center().y - 28.0 - (6.0 if faces else 0.0)
	Ui.text(self, Vector2(x, top), words[0], Chip.fit(words[0], 34, wide, "head"), Ui.PAPER, "head")
	Ui.block(self, Vector2(x, top + 34.0), words[1], wide, 24, Ui.MUTED)
	if not faces: return
	var kinds := Defs.BORGS.keys()
	var step := minf(46.0, wide / kinds.size())
	for i in kinds.size():
		var there: bool = kinds[i] in crewed
		Ui.badge(self, kinds[i], Rect2(Vector2(x + i * step, top + 46.0), Vector2.ONE * (step - 4.0)), 0, 1.0 if there else 0.28)
