class_name DrillGuide
extends Control
## The teacher of the training ground: what to do, whether it worked, and why it is worth knowing. Can also show it.

signal solved(index: int)
signal next
signal onto                  # on to the campaign, for whoever has come straight from the menu
const COLUMN := BattleHud.COLUMN
const RIM := BattleHud.RIM
var view: BattleView
var index := 0
var seen: Array = []         # all events of this try
var state := "try"           # try, missed, won, or watch while it is being shown
var retry := Chip.new(Words.DRILL.retry, Vector2.ZERO, Vector2(COLUMN - BattleHud.GAP - BattleHud.BUTTON, BattleHud.BUTTON))
var show_me := Chip.new(Words.DRILL.show, Vector2.ZERO, Vector2(200, 48), "link")
var onward := Chip.new(Words.DRILL.next, Vector2.ZERO, Vector2(COLUMN - 48, 72), "solid")
var more := Chip.new(Words.DRILL.more, Vector2.ZERO, Vector2(200, 48), "link")
var step := Chip.new(Words.DRILL.pause, Vector2.ZERO, Vector2(200, 48), "quiet")
var lead := false
var glow := 0.0
var why := ""                # what went wrong, in words
var at := 0                  # the step that is being shown
var by_hand := false         # the player leads the demonstration step by step
var go := false
var shown := false           # it has been demonstrated: the player is on turn

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	BattleHud.enlarge(self)
	retry.font_size = 36
	retry.pressed.connect(again)
	show_me.font_size = 26
	show_me.pressed.connect(demonstrate)
	onward.hot = true
	onward.font_size = 36
	if index == Drills.LIST.size() - 1: onward.caption = Words.DRILL.all
	if lead: onward.caption = Words.DRILL.onto
	onward.pressed.connect(func(): proceed())
	more.font_size = 26
	more.pressed.connect(func(): next.emit())
	step.font_size = 26
	step.pressed.connect(func():
		go = by_hand
		by_hand = true)
	step.pad = "a"
	for chip in [retry, show_me, onward, more, step]: add_child(chip)
	view.settled.connect(judge)
	show_me.pad = "lt"
	onward.pad = "a"
	more.pad = "x"

func proceed() -> void:
	if lead: onto.emit()
	else: next.emit()

func again() -> void:
	if view.busy: return
	seen = []
	state = "try"
	view.replay(Drills.make(index))

func judge(events: Array[Dictionary]) -> void:
	seen.append_array(events)
	if state == "watch": return
	if state == "won": return
	if Drills.met(index, view.battle, seen):
		state = "won"
		glow = 1.0
		Sfx.play("reward", 0.0, -4.0)
		view.hud.hush(3.0)      # jokes wait until this is read
		solved.emit(index)
	elif view.battle.team(Drills.PLAYER).all(finished): miss()

## Nothing is left for this one: it has struck, or it neither walks nor reaches anybody.
func finished(unit: Borg) -> bool: return unit.acted or (not view.ready_for_more(unit) and view.battle.swappable(unit) == 0)

func miss() -> void:
	why = reason()
	state = "missed"
	view.hud.hush(3.0)
	Sfx.play("deny", 0.0, -6.0)

## What was missing, from what has really happened.
func reason() -> String:
	var want: Dictionary = Drills.LIST[index].want
	var stuck := view.battle.team(Drills.PLAYER).filter(func(u): return not u.acted)
	if not stuck.is_empty(): return Words.DRILL.why.far % Words.NAMES[stuck[0].kind]
	for what in want:
		if what == "wear": return Words.DRILL.why.wear
		if what in ["attack", "bang", "use"]: return Words.DRILL.goal_missing
		var got := Drills.count(what, view.battle, seen)
		if got >= want[what]: continue
		match what:
			"claw": return Words.DRILL.why.claw
			"back": return Words.DRILL.why.back if got == 0 else Words.DRILL.why.back_some % [got, want[what]]
			"out": return Words.DRILL.why.out % [got, want[what]]
			"fall":
				if got > 0: return Words.DRILL.why.fall_some % [got, want[what]]
				return Words.DRILL.why.fall_held if seen.any(func(e): return e.type == "held") else Words.DRILL.why.fall_none
	return ""

## The whole trick by itself, and then everything back for the player.
func demonstrate() -> void:
	if view.busy or state == "watch": return
	again()
	state = "watch"
	view.guided = true
	view.busy = true
	by_hand = false
	at = -1
	await pause(0.7)
	for command in Drills.commands(index):
		at += 1
		view.selected = view.battle.by_id(command.id)
		view.actor_id = command.id
		if command.t == "attack":
			view.intent = command
			await pause(1.1)
			view.intent = {}
		else:
			view.terrain.lines.outline("rim", [command.to], 0.145, 0.20, Ui.INK, 0.9)
			view.terrain.lines.outline("hover", [command.to], 0.20, 0.09, Ui.PAPER)
			await pause(0.9)
		view.busy = false
		view.issue(command)
		while view.busy and not view.settling: await get_tree().process_frame
		view.busy = true
	await pause(1.4)
	view.guided = false
	view.busy = false
	shown = true
	again()

func pause(seconds: float) -> void:
	go = false
	var left := seconds * view.pace
	while left > 0.0 or view.paused or (by_hand and not go):
		await get_tree().process_frame
		left -= get_process_delta_time()
		if go: left = 0.0

func words() -> Array:
	var drill: Array = Words.DRILLS[Drills.LIST[index].key]
	match state:
		"won": return [Words.DRILL.won, Words.by(drill[2])]
		"missed": return [Words.DRILL.missed, why + " " + Words.DRILL.missed_about]
		"watch":
			var all := Drills.commands(index)
			if at < 0: return [Words.DRILL.watch, Words.by(drill[1])]
			var command: Dictionary = all[at]
			var who := view.battle.by_id(command.id)
			var name: String = Words.NAMES[who.kind]
			return [Words.DRILL.step % [at + 1, all.size()], Words.DRILL.walks % name if command.t == "move" else Words.DRILL.hits % [name, Words.ATTACKS[view.battle.attack_of(who, command.weapon)][0]]]
	return [Words.DRILL.yours if shown else drill[0], Words.by(drill[1])]

func rect() -> Rect2:
	var tall := Ui.font().get_multiline_string_size(Ui.tie(words()[1]), HORIZONTAL_ALIGNMENT_LEFT, COLUMN - 48, 24).y + 92.0
	tall += (156.0 if lead else 100.0) if state == "won" else 72.0
	return Rect2(size.x - RIM - COLUMN, size.y - RIM - BattleHud.BUTTON - BattleHud.GAP - tall, COLUMN, tall)

func _process(delta: float) -> void:
	glow = move_toward(glow, 0.0, delta * 0.7)
	var area := rect()
	retry.position = Vector2(size.x - RIM - retry.size.x, size.y - RIM - retry.size.y)
	retry.visible = state != "watch"
	retry.disabled = view.busy
	retry.hot = state == "missed"
	retry.pad = "a" if state == "missed" else "view"
	retry.held = view.hud.holding
	retry.caption = Words.PAUSE.hold if retry.held > 0.0 else Words.DRILL.retry
	show_me.position = Vector2(area.position.x + 24, area.end.y - 24 - show_me.size.y)
	show_me.visible = state in ["try", "missed"]
	show_me.disabled = view.busy
	step.visible = state == "watch"
	step.caption = Words.DRILL.go if by_hand else Words.DRILL.pause
	step.position = show_me.position
	more.visible = state == "won" and lead
	more.position = show_me.position
	onward.position = Vector2(area.position.x + 24, area.end.y - 24 - onward.size.y - (56.0 if lead else 0.0))
	onward.visible = state == "won"
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or view.paused: return
	if event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not event.alt_pressed:
		get_viewport().set_input_as_handled()
		if state == "won": proceed()
		elif state == "watch": step.pressed.emit()
		elif state == "missed": again()
	elif event.physical_keycode == KEY_R:
		get_viewport().set_input_as_handled()
		if state != "watch": again()

func _draw() -> void:
	var area := rect()
	var tone := Ui.GOOD if state == "won" else (Ui.RED if state == "missed" else Ui.GOLD)
	if glow > 0.0: Ui.shine(self, area, tone, glow * 0.7, 34)
	Ui.plate(self, area, Color(Ui.PANEL, 0.96), Color(0, 0, 0, 0), false)
	draw_rect(Rect2(area.position, Vector2(COLUMN, 6)), tone)
	var said := words()
	# A sign beside the word, so that it does not depend on the colour alone.
	var aside := 44.0 if state in ["won", "missed"] else 0.0
	if state == "missed": Ui.stamp(self, area.position + Vector2(40, 43), "out", 32, Ui.INK, tone)
	elif state == "won": draw_polyline(PackedVector2Array([area.position + Vector2(26, 42), area.position + Vector2(36, 54), area.position + Vector2(56, 28)]), tone, 6.0, true)
	Ui.text(self, area.position + Vector2(24 + aside, 56), said[0], Chip.fit(said[0], 36, COLUMN - 48 - aside, "head"), Ui.PAPER if state == "try" else tone, "head")
	Ui.block(self, area.position + Vector2(24, 92), said[1], COLUMN - 48, 24, Ui.PAPER)
