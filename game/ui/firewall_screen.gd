extends SeaPage
## LAN troubleshooting, with a scoped automatic Windows rule and a manual fallback.
signal closed
const Firewall := preload("res://game/core/windows_firewall.gd")
var automatic := Firewall.automatic_available()
var grant := SeaPage.main_chip(Words.NET.firewall_grant)
var leave := Chip.new(Words.NET.firewall_back, Vector2.ZERO, Vector2(160, 64), "link")
var manual := Chip.new(Words.NET.firewall_manual_open, Vector2.ZERO, Vector2(520, 64), "quiet")
var advanced := Chip.new(Words.NET.firewall_advanced, Vector2.ZERO, Vector2(420, 64), "quiet")
var copy := Chip.new(Words.NET.firewall_copy, Vector2.ZERO, Vector2(420, 64), "quiet")
var message := ""
var seen_status := ""

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	main = grant
	out = leave
	grant.font_size = 38
	manual.font_size = 30
	copy.font_size = 30
	advanced.font_size = 30
	leave.pressed.connect(func(): closed.emit())
	grant.pressed.connect(func(): Firewall.start())
	manual.pressed.connect(func():
		message = Words.NET.firewall_manual_opened if Firewall.open_manual() else Words.NET.firewall_manual_failed)
	advanced.pressed.connect(func():
		message = Words.NET.firewall_advanced_opened if Firewall.open_advanced() else Words.NET.firewall_manual_failed)
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(Firewall.executable())
		message = Words.NET.firewall_copied)
	for chip in [grant, leave, manual, advanced, copy]: add_child(chip)

func panels() -> Array:
	var area := frame()
	var width := floorf((area.size.x - 32) * 0.5)
	return [Rect2(area.position, Vector2(width, area.size.y)), Rect2(area.position + Vector2(width + 32, 0), Vector2(width, area.size.y))]

func _process(delta: float) -> void:
	super(delta)
	Firewall.poll()
	if seen_status != Firewall.status:
		seen_status = Firewall.status
		message = "" if seen_status == "" else Words.NET["firewall_" + seen_status]
	grant.disabled = not automatic or Firewall.pid > 0
	foot([leave])
	var right: Rect2 = panels()[1]
	manual.position = Vector2(right.position.x + 36, right.end.y - 244)
	advanced.position = manual.position + Vector2(0, 76)
	copy.position = advanced.position + Vector2(0, 76)
	manual.size.x = right.size.x - 72
	advanced.size.x = right.size.x - 72
	copy.size.x = right.size.x - 72

func _draw() -> void:
	sea()
	heading(Words.NET.firewall_title)
	var areas := panels()
	var left: Rect2 = areas[0]
	var right: Rect2 = areas[1]
	var wide := left.size.x - 72
	for rect in areas: page(rect)
	draw_rect(Rect2(left.position, Vector2(left.size.x, 6)), Ui.GOLD)
	draw_rect(Rect2(right.position, Vector2(right.size.x, 6)), Ui.AQUA)
	Ui.text(self, left.position + Vector2(36, 68), Words.NET.firewall_auto, 44, Ui.PAPER, "head")
	var y := 110.0
	y += Ui.block(self, left.position + Vector2(36, y), Words.NET.firewall_auto_about, wide, 28, Ui.PAPER) + 32
	Ui.text(self, left.position + Vector2(36, y), Words.NET.firewall_ports % [Link.PORT, Link.CALL], 32, Ui.GOLD, "head")
	y += 44
	y += Ui.block(self, left.position + Vector2(36, y), Words.NET.firewall_private, wide, 26, Ui.MUTED) + 24
	y += Ui.block(self, left.position + Vector2(36, y), Words.NET.firewall_retry, wide, 26, Ui.MUTED) + 24
	if not automatic: Ui.block(self, left.position + Vector2(36, y), Words.NET.firewall_unavailable, wide, 24, Ui.QUIET)
	Ui.text(self, right.position + Vector2(36, 68), Words.NET.firewall_manual, 44, Ui.PAPER, "head")
	var manual_y := 110.0 + Ui.block(self, right.position + Vector2(36, 110), "\n".join(Words.NET.firewall_steps), wide, 26, Ui.PAPER) + 20
	manual_y += Ui.block(self, right.position + Vector2(36, manual_y), Words.NET.firewall_blocked, wide, 24, Ui.MUTED) + 18
	Ui.text(self, right.position + Vector2(36, manual_y), Words.NET.firewall_path, 24, Ui.GOLD, "head")
	var path := Firewall.executable()
	# The copy action always retains the entire path, including long Store paths.
	if Ui.wide(path, 20) > wide:
		while Ui.wide(path, 20) > wide and path.length() > 24: path = "…" + path.right(path.length() - 3)
	Ui.text(self, right.position + Vector2(36, manual_y + 30), path, Chip.fit(path, 20, wide), Ui.MUTED)
	if message != "":
		var area := frame()
		var start := leave.position.x + leave.size.x + 28
		Ui.block(self, Vector2(start, grant.position.y + 20), message, grant.position.x - start - 24, 26, Ui.GOOD if seen_status == "success" else Ui.PAPER)
