class_name Splash
extends Control
## The first seconds of the game. The pictures of everybody are really being taken just now, so this is what it looks like:
## each new one lands on the pile as a staff pass. It never makes the start longer.

const PASS := Vector2(400, 540)
const LARGE := 420.0          # the square of somebody in it
const HOLD := 0.95            # seconds, so that the remark can be read
const PILE := 4               # how many lie on each other

var pile := []                # {kind, line, tone, tilt, at, age}, the newest last
var seen := 0                 # how many of the finished pictures were looked at
var since := HOLD
var last := ""

func _process(delta: float) -> void:
	since += delta
	for one in pile: one.age += minf(delta, 0.05)      # a slow frame must not swallow the whole landing
	if since >= HOLD and Portraits.cache.size() > seen: take()
	queue_redraw()

func take() -> void:
	var fresh := Portraits.cache.keys().slice(seen)
	seen = Portraits.cache.size()
	var ready := fresh.filter(func(k): return kind_of(k) != last)
	if ready.is_empty(): return
	# Whoever has a remark of their own goes first.
	var known := ready.filter(func(k): return Words.LOADING.lines.has(kind_of(k)))
	var pick: String = (known if not known.is_empty() else ready).pick_random()
	last = kind_of(pick)
	since = 0.0
	var parts := pick.split("/")
	var step := pile.size() + seen
	pile.append({"kind": last, "shot": Portraits.cache[pick], "whole": Portraits.wholes.get(pick, []), "line": line_of(last), "tone": int(parts[1]) if parts.size() > 1 else -1,
		"tilt": 0.0 if Stage.calm else [-0.07, 0.05, -0.03, 0.08, 0.02][step % 5], "at": Vector2([-14, 18, 4, -20, 12][step % 5], [8, -6, 12, -10, 2][step % 5]), "age": 0.0})
	if pile.size() > PILE: pile.pop_front()

static func kind_of(key: String) -> String:
	var kind := key.get_slice("/", 0)
	return "toy" if kind.begins_with("toy_") else kind

static func line_of(kind: String) -> String:
	var lines: Dictionary = Words.LOADING.lines
	return (lines[kind] if lines.has(kind) else lines.any).pick_random()

## The giant, the tenth crustacean and the finds are for the player to discover, so their passes do not say who it is.
static func secret(kind: String) -> bool: return kind in ["giant", "scampi", "toy"]

static func title(kind: String) -> String:
	if secret(kind): return "???"
	return Words.BIOMES[kind][0] if Portraits.FLOORS.has(kind) else Words.NAMES.get(kind, "")

## Also on the picture that the engine shows before this, see source/boot.gd.
static func emblem(c: Control) -> void:
	var y := c.size.y * 0.5
	Ui.logo(c, Vector2(Ui.EDGE - 39, y - 250), 660)
	Ui.rule(c, Vector2(Ui.EDGE, y + 120), 420, Color(Ui.PAPER, 0.18), 4)

func _draw() -> void:
	var y := size.y * 0.5
	emblem(self)
	Ui.rule(self, Vector2(Ui.EDGE, y + 120), 420.0 * minf(1.0, (Portraits.cache.size() + 1) / (Portraits.total() + 1.0)), Ui.GOLD, 4)
	Ui.text(self, Vector2(Ui.EDGE, y + 172), Words.LOADING.start, 28, Ui.MUTED)
	var middle := Vector2(size.x - Ui.EDGE - PASS.x * 0.5 - 90, y)
	for one in pile: draw_pass(one, middle)
	draw_set_transform(Vector2.ZERO)

func draw_pass(one: Dictionary, middle: Vector2) -> void:
	var land := 1.0 if Stage.calm else ease(minf(1.0, one.age / 0.22), 0.3)
	draw_set_transform(middle + one.at + Vector2(0, -70 * (1.0 - land)), one.tilt * land, Vector2.ONE * lerpf(1.12, 1.0, land))
	var card := Rect2(-PASS * 0.5, PASS)
	var tone: Color = Ui.FACTIONS[one.tone] if one.tone >= 0 else Ui.AQUA
	draw_rect(Rect2(card.position + Vector2(10, 14), card.size), Color(0, 0, 0, 0.45 * land))
	draw_rect(card, Color(Ui.PAPER, land))
	var photo := Rect2(card.position + Vector2(24, 24), Vector2(352, 330))
	draw_rect(photo, Color(tone.lerp(Ui.INK, 0.78), land))
	draw_texture_rect(Ui.glare(), photo, false, Color(tone, 0.4 * land))
	var shot: Texture2D = one.shot
	match one.kind:
		# He does not fit into the picture; one whole sign of his does.
		"giant": draw_texture_rect_region(shot, photo, Rect2(shot.get_size() * Vector2(0.375, 0.295), Vector2(170, 170 * photo.size.y / photo.size.x)), Color(1, 1, 1, land))
		"toy":
			draw_rect(photo, Color(Ui.INK, land))
			Ui.text(self, Vector2(photo.position.x, photo.get_center().y + 14), Words.LOADING.secret, 40, Color(Ui.PAPER, land), "head", HORIZONTAL_ALIGNMENT_CENTER, photo.size.x)
		# Stands on the lower edge; claws and feelers reach out over the frame.
		_ when not one.whole.is_empty(): Ui.reach_out(self, one.whole, Rect2(photo.get_center().x - LARGE * 0.5, photo.end.y - 10 - one.whole[1].end.y * LARGE, LARGE, LARGE), false, land)
		_: draw_texture_rect(shot, Rect2(photo.get_center() - Vector2.ONE * 160, Vector2.ONE * 320), false, Color(1, 1, 1, land))
	# The flash of the camera, only over the picture.
	if not Stage.calm and one.age < 0.3: draw_rect(photo, Color(1, 1, 1, 0.75 * land * (1.0 - one.age / 0.3)))
	Ui.text(self, Vector2(photo.position.x, photo.end.y + 48), title(one.kind), 40, Color(Ui.INK, land), "name")
	Ui.block(self, Vector2(photo.position.x, photo.end.y + 84), one.line, photo.size.x, 26, Color(Ui.INK, land))
