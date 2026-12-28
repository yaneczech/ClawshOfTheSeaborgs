class_name Dive
extends Control
## Between the pages and a match, while the sea floor is being built: where it goes, and a word from somebody on board.
## The picture stands still, because the building takes the whole computer for a second or two.

var biome := "reef"
var who := ""
var side := 0
var line := ""

static func to(floor: String) -> Dive:
	var dive := Dive.new()
	dive.biome = floor
	dive.who = Words.NICKS.keys().pick_random()
	dive.side = randi() % 2
	dive.line = Words.LOADING.dive.pick_random()
	dive.mouse_filter = MOUSE_FILTER_IGNORE
	dive.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return dive

func _draw() -> void:
	var y := size.y * 0.5
	var floor: Array = Words.BIOMES[biome]
	Ui.text(self, Vector2(Ui.EDGE, y - 150), Words.LOADING.going, 32, Ui.GOLD, "head")
	Ui.neon(self, Vector2(Ui.EDGE - 4, y - 40), floor[0], 120)
	Ui.text(self, Vector2(Ui.EDGE, y + 26), floor[1], 32, Ui.MUTED)
	Ui.rule(self, Vector2(Ui.EDGE, y + 70), 420, Color(Ui.PAPER, 0.18), 4)
	Ui.text(self, Vector2(Ui.EDGE, y + 130), Words.NAMES[who], 32, Ui.SIDES[side], "name")
	Ui.block(self, Vector2(Ui.EDGE, y + 178), "„%s“" % line if Words.language == "cs" else "“%s”" % line, size.x * 0.5 - Ui.EDGE, 36)
	var photo := Rect2(size.x - Ui.EDGE - 640, y - 320, 640, 640)
	draw_texture_rect(Ui.glare(), photo.grow(80), false, Color(Ui.SIDES[side], 0.30))
	Ui.whole(self, who, photo, side)
