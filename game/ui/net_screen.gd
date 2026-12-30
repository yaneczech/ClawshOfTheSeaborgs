class_name NetScreen
extends SeaPage
## Two ways to meet: let the others in, or go to them. Then everybody waits here until the host picks a game.

signal host
signal host_far              # the same over the internet
signal join(address: String)
signal ready_to_pick
signal back
signal reopen
signal rejoin
signal firewall_requested
signal clocked(which: int)     # the host has changed how long a turn may take
var kept := ""              # the hosted match that waits half done, in words
var seat := false           # somewhere there may be a seat of ours
var returning := false      # calling back a host that went silent, even between two calls
var link: Link               # null until one of the ways is taken
var clock := 2               # index to Link.CLOCKS
var timer := Chip.new("", Vector2.ZERO, Vector2(320, 56), "dial")
var trouble := ""           # a key of Words.NET
var copied := 0.0
var create := Chip.new(Words.NET.host, Vector2.ZERO, Vector2(400, 80))
var far := Online.possible()  # this copy of the game can also play over the internet
var create_far := Chip.new(Words.NET.far, Vector2.ZERO, Vector2(400, 80))
var again := Chip.new(Words.NET.reopen, Vector2.ZERO, Vector2(320, 80), "solid")
var home := Chip.new(Words.NET.rejoin, Vector2.ZERO, Vector2(400, 80), "solid")
var connect_chip := Chip.new(Words.NET.join, Vector2.ZERO, Vector2(240, 64))
var pick := SeaPage.main_chip(Words.NET.pick)
var windows_firewall := preload("res://game/core/windows_firewall.gd").available()
var firewall := Chip.new(Words.NET.firewall_title, Vector2.ZERO, Vector2(360, 56), "link")
var leave := Chip.new(Words.PICK.back, Vector2.ZERO, Vector2(120, 64), "link")
var field := LineEdit.new()
var found_game := false
var scout := Link.new()      # looks for games around while nothing is decided
var rows: Array[Chip] = []
var addresses := Link.addresses()
var typing := false          # with a gamepad the address is put together from these
var digits: Array[Chip] = []

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	main = pick
	out = leave
	create.hot = true
	if far:
		create.caption = Words.NET.near
		create.hot = false
		create_far.hot = true
	create.pressed.connect(func(): host.emit())
	create_far.pressed.connect(func(): host_far.emit())
	connect_chip.pressed.connect(go)
	Chip.level([create, create_far, again, home, connect_chip], 32)
	again.sub = kept
	again.pressed.connect(func(): reopen.emit())
	home.pressed.connect(func(): rejoin.emit())
	pick.pressed.connect(func(): ready_to_pick.emit())
	leave.pressed.connect(func(): back.emit())
	firewall.pressed.connect(func(): firewall_requested.emit())
	field.placeholder_text = "123-456-789" if far else "25.10.20.30"
	field.max_length = 24
	field.size = Vector2(400, 64)
	field.add_theme_font_override("font", Ui.font("bold"))
	field.add_theme_font_size_override("font_size", 32)
	field.add_theme_color_override("font_color", Ui.PAPER)
	field.add_theme_color_override("font_placeholder_color", Color(Ui.QUIET, 0.6))
	field.add_theme_color_override("caret_color", Ui.AQUA)
	for state in ["normal", "focus", "read_only"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Ui.INK
		box.border_color = Ui.AQUA if state == "focus" else Color(Ui.AQUA, 0.45)
		box.set_border_width_all(2)
		box.content_margin_left = 20
		field.add_theme_stylebox_override(state, box)
	field.text_submitted.connect(func(_t): go())
	timer.font_size = 28
	timer.stepped.connect(func(way: int): clocked.emit(posmod(clock + way, Link.CLOCKS.size())))
	for one in [create, create_far, again, home, connect_chip, pick, leave, firewall, field, timer, scout]: add_child(one)
	for i in 4:
		var row := Chip.new("", Vector2.ZERO, Vector2(400, 60), "quiet")
		row.font_size = 28
		row.pressed.connect(press_row.bind(i))
		add_child(row)
		rows.append(row)
	for i in 12:
		var sign: String = ["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0", "←"][i]
		var digit := Chip.new(sign, Vector2.ZERO, Vector2(128, 56), "quiet")
		digit.pressed.connect(func(): field.text = field.text.left(-1) if sign == "←" else (field.text + sign).left(field.max_length))
		add_child(digit)
		digits.append(digit)
	scout.search()

func targets() -> Array: return [{"rect": Rect2(field.position, field.size), "act": func(): if Pad.on: typing = not typing else: field.grab_focus()}] if field.visible else []

func press(code: int) -> bool:
	if typing and code == KEY_ESCAPE:
		typing = false
		return true
	return super(code)

func go() -> void:
	trouble = ""
	typing = false
	join.emit(field.text)

## A row is a game found nearby, or an address of this computer to be copied.
func press_row(index: int) -> void:
	if link == null:
		if index < scout.found.size():
			field.text = scout.found.keys()[index]
			go()
		elif index < nearby().size(): trouble = stranger(nearby()[index])
	elif link.hosting and index < shown().size():
		DisplayServer.clipboard_set(shown()[index][0])
		copied = 2.0

## What the others need to get in: the code of the room, or addresses. [text, key of Words.NETS]
func shown() -> Array:
	if link == null or link.room == null: return addresses
	return [[Online.show_code(link.room.code), ""]] if link.room.state == Link.OPEN else []

## Games around; those with another version come last and only say so.
func nearby() -> Array: return scout.found.keys() + scout.others.keys()
func stranger(address: String) -> String: return "host_newer" if scout.newer(scout.others[address][1]) else "host_older"

func half(index: int) -> Rect2:
	var area := frame()
	var wide := floorf((area.size.x - 32) * 0.5)
	return Rect2(area.position + Vector2(index * (wide + 32), 0), Vector2(wide, area.size.y - 24))

func _process(delta: float) -> void:
	super(delta)
	copied = maxf(0.0, copied - delta)
	var choosing := link == null and not returning
	var hosting := link != null and link.hosting
	if choosing and not found_game and not scout.found.is_empty():
		found_game = true
		Sfx.play("found", 0.0, -9.0)
	if not choosing and scout.ear != null: scout.hush()
	elif choosing and scout.ear == null: scout.search()
	firewall.visible = windows_firewall and (choosing or hosting and link.room == null)
	foot([leave, firewall] if hosting and firewall.visible else [leave])
	if choosing: firewall.position = Vector2(half(0).position.x + (456 if far else 40), half(0).end.y - (204 if far else 202))
	create.visible = choosing
	create_far.visible = choosing and far
	again.visible = choosing and kept != ""
	home.visible = choosing and seat
	field.visible = choosing
	connect_chip.visible = choosing
	typing = typing and choosing and Pad.on
	for i in digits.size():
		digits[i].visible = typing
		digits[i].position = Vector2(half(1).position.x + 40 + i % 3 * 136, half(1).position.y + 200 + i / 3 * 64)
	pick.visible = hosting
	timer.visible = hosting
	timer.caption = Words.NET.clocks[clock]
	timer.position = Vector2(half(1).end.x - 40 - timer.size.x, half(1).position.y + 500)
	pick.disabled = not hosting or link.count == 0
	create_far.position = Vector2(half(0).position.x + 40, half(0).end.y - 120)
	create.position = create_far.position - Vector2(0, 96 if far else 0)
	again.position = create_far.position + Vector2(create_far.size.x + 16, 0)
	home.position = Vector2(half(1).position.x + 40, half(1).end.y - 96)
	# The list of what was found comes first, an address is for the rest.
	field.position = Vector2(half(1).position.x + 40, half(1).end.y - (184 if home.visible else 120))
	connect_chip.position = field.position + Vector2(field.size.x + 16, 0)
	for i in rows.size():
		rows[i].visible = (i < nearby().size() and not typing) if choosing else (hosting and i < shown().size())
		if not rows[i].visible: continue
		rows[i].caption = nearby()[i] if choosing else shown()[i][0]
		var big := hosting and link.room != null
		rows[i].size = Vector2(480, 104) if big else Vector2(400, 60)
		rows[i].font_size = 60 if big else 28
		rows[i].position = Vector2(half(1).position.x + 40, half(1).position.y + 200 + i * 68) if choosing else Vector2(half(0).position.x + 40, half(0).position.y + 200 + i * 84)

func _draw() -> void:
	sea()
	heading(Words.NET.title)
	var left := half(0)
	var right := half(1)
	var wide := left.size.x - 80
	if link == null and not returning:
		for index in 2:
			page(half(index))
			draw_rect(Rect2(half(index).position, Vector2(half(index).size.x, 6)), Ui.GOLD if index == 0 else Ui.AQUA)
			Ui.text(self, half(index).position + Vector2(38, 80), [Words.NET.host_title, Words.NET.join_title][index], 52, Ui.PAPER, "title")
			Ui.block(self, half(index).position + Vector2(40, 132), [Words.NET.host_about, Words.NET.join_about][index], wide, 28, Ui.MUTED)
		Ui.block(self, left.position + Vector2(40, 300), Words.NET.far_about if far else Words.NET.vpn, wide, 26, Ui.QUIET)
		if not typing: Ui.text(self, right.position + Vector2(40, 180), Words.by(Words.NET.around) if not scout.found.is_empty() else Words.NET.looking, 26, Ui.PAPER if not scout.found.is_empty() else Ui.QUIET)
		if not typing:
			for i in range(scout.found.size(), mini(rows.size(), nearby().size())): Ui.text(self, rows[i].position + Vector2(424, 40), Words.NET["row_" + stranger(nearby()[i])], 26, Ui.GOLD)
		Ui.text(self, field.position - Vector2(0, 16), Words.NET.by_code if far else Words.NET.by_hand, 26, Ui.QUIET)
	elif link != null and link.hosting:
		page(left)
		page(right)
		draw_rect(Rect2(left.position, Vector2(left.size.x, 6)), Ui.GOLD)
		draw_rect(Rect2(right.position, Vector2(right.size.x, 6)), Ui.AQUA)
		var room := link.room
		Ui.text(self, left.position + Vector2(38, 80), Words.NET.address if room == null else Words.NET.code, 52, Ui.PAPER, "title")
		if room != null and room.state != Link.OPEN: Ui.block(self, left.position + Vector2(40, 132), Words.NET.opening, wide, 28, Ui.MUTED)
		else: Ui.block(self, left.position + Vector2(40, 132), Words.by(Words.NET.address_about if room == null else Words.NET.code_about) if copied <= 0.0 else Words.NET.copied, wide, 28, Ui.MUTED if copied <= 0.0 else Ui.GOOD)
		if room == null: for i in mini(rows.size(), addresses.size()): Ui.text(self, rows[i].position + Vector2(424, 40), Words.NETS[addresses[i][1]], 26, Ui.MUTED)
		if room == null and addresses.is_empty(): Ui.block(self, left.position + Vector2(40, 230), Words.NET.offline, wide, 28, Ui.PAPER)
		# Who sees the game but cannot get in would never find out why.
		if room != null and room.problem != "": Ui.block(self, Vector2(left.position.x + 40, left.position.y + 380), Words.NET.room_again, wide, 26, Ui.GOLD)
		if link.count == 0: Ui.block(self, Vector2(left.position.x + 40, left.end.y - (72 if room == null else 104)), Words.NET.wall_about if room == null else Words.NET.code_note, wide, 26, Ui.QUIET)
		Ui.text(self, right.position + Vector2(40, 538), Words.NET.clock, 32, Ui.PAPER, "head")
		Ui.block(self, right.position + Vector2(40, 598), Words.NET.clock_about, wide, 26, Ui.QUIET)
		Ui.text(self, right.position + Vector2(38, 80), Words.NET.crowd, 52, Ui.PAPER, "title")
		for i in Link.MOST + 1:
			var y := right.position.y + 128 + i * 84
			var here := i <= link.count
			draw_rect(Rect2(right.position.x + 40, y, wide, 68), Color(Ui.SIDES[i].lerp(Ui.PANEL, 0.72)) if here else Color(Ui.RAISED, 0.4))
			draw_rect(Rect2(right.position.x + 40, y, 6, 68), Ui.SIDES[i] if here else Ui.LINE)
			Ui.icon(self, Ui.MARKS[i], Vector2(right.position.x + 86, y + 34), 20, Ui.SIDES[i] if here else Ui.LINE)
			Ui.text(self, Vector2(right.position.x + 124, y + 45), Words.NET.you if i == 0 else (Words.NET.friend % i if here else Words.NET.free), 30, Ui.PAPER if here else Ui.QUIET, "head")
	else:
		var panel := Rect2(left.position, Vector2(right.end.x - left.position.x, 280))
		page(panel)
		draw_rect(Rect2(panel.position, Vector2(panel.size.x, 6)), Ui.AQUA)
		Ui.text(self, panel.position + Vector2(38, 96), Words.NET.returning if returning else (Words.NET.calling if link.waiting else Words.NET.inside), 60, Ui.PAPER, "title")
		Ui.block(self, panel.position + Vector2(40, 156), Words.NET.returning_about if returning else ((Words.NET.calling_about if link.room == null else Words.NET.calling_far) if link.waiting else Words.NET.inside_about), panel.size.x - 80, 30, Ui.MUTED)
		for i in 3: draw_rect(Rect2(panel.position + Vector2(40 + i * 28, 220), Vector2(16, 16)), Color(Ui.AQUA, 0.25 + 0.75 * maxf(0.0, sin(time * 4.0 - i * 0.9))))
	if trouble != "":
		var x := frame().position.x + 200.0
		var right_edge := frame().end.x
		if link != null and link.hosting:
			if firewall.visible: x = firewall.position.x + firewall.size.x + 24
			right_edge = pick.position.x - 24
		Ui.block(self, Vector2(x, size.y - Ui.FOOT + (58 if trouble != "wall" else 42)), Words.NET[trouble], right_edge - x, 26, Ui.RED.lightened(0.25), "bold")
