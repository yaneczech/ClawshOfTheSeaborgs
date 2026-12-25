class_name DrillGuide
extends Control
## The teacher of the training ground: what to do, whether it worked, and why it is worth knowing. Can also show it.

signal solved(index: int)
signal next
const COLUMN := BattleHud.COLUMN
const RIM := BattleHud.RIM
var view: BattleView
var index := 0
var seen: Array = []         # all events of this try
var state := "try"           # try, missed, won, or watch while it is being shown
var retry := Chip.new(Words.DRILL.retry, Vector2.ZERO, Vector2(COLUMN - BattleHud.GAP - BattleHud.BUTTON, BattleHud.BUTTON))
var show_me := Chip.new(Words.DRILL.show, Vector2.ZERO, Vector2(200, 48), "link")
var onward := Chip.new(Words.DRILL.next, Vector2.ZERO, Vector2(COLUMN - 48, 72), "solid")
var glow := 0.0
var shown := false           # it has been demonstrated: the player is on turn

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	retry.font_size = 36
	retry.pressed.connect(again)
	show_me.font_size = 26
	show_me.pressed.connect(demonstrate)
	onward.hot = true
	onward.font_size = 36
	if index == Drills.LIST.size() - 1: onward.caption = Words.DRILL.all
	onward.pressed.connect(func(): next.emit())
	for chip in [retry, show_me, onward]: add_child(chip)
	view.settled.connect(judge)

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
		solved.emit(index)
	elif view.battle.team(Drills.PLAYER).all(func(u): return u.acted): miss()

func miss() -> void:
	state = "missed"
	Sfx.play("deny", 0.0, -6.0)

## The whole trick by itself, and then everything back for the player.
func demonstrate() -> void:
	if view.busy or state == "watch": return
	again()
	state = "watch"
	view.guided = true
	view.busy = true
	await pause(0.7)
	for command in Drills.commands(index):
		view.selected = view.battle.by_id(command.id)
		view.actor_id = command.id
		if command.t == "attack":
			view.intent = command
			await pause(1.1)
			view.intent = {}
		else: await pause(0.35)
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
	await get_tree().create_timer(seconds * view.pace).timeout
	while view.paused: await get_tree().process_frame

func words() -> Array:
	var drill: Array = Words.DRILLS[Drills.LIST[index].key]
	match state:
		"won": return [Words.DRILL.won, drill[2]]
		"missed": return [Words.DRILL.missed, Words.DRILL.missed_about]
		"watch": return [Words.DRILL.watch, drill[1]]
	return [Words.DRILL.yours if shown else drill[0], drill[1]]

func rect() -> Rect2:
	var tall := Ui.font().get_multiline_string_size(Ui.tie(words()[1]), HORIZONTAL_ALIGNMENT_LEFT, COLUMN - 48, 24).y + 92.0
	tall += {"won": 100.0, "watch": 0.0}.get(state, 72.0)
	return Rect2(size.x - RIM - COLUMN, size.y - RIM - BattleHud.BUTTON - BattleHud.GAP - tall, COLUMN, tall)

func _process(delta: float) -> void:
	glow = move_toward(glow, 0.0, delta * 0.7)
	var area := rect()
	retry.position = Vector2(size.x - RIM - retry.size.x, size.y - RIM - retry.size.y)
	retry.visible = state != "watch"
	retry.disabled = view.busy
	retry.hot = state == "missed"
	show_me.position = Vector2(area.position.x + 24, area.end.y - 24 - show_me.size.y)
	show_me.visible = state in ["try", "missed"]
	show_me.disabled = view.busy
	onward.position = Vector2(area.position.x + 24, area.end.y - 24 - onward.size.y)
	onward.visible = state == "won"
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or view.paused: return
	if event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not event.alt_pressed:
		get_viewport().set_input_as_handled()
		if state == "won": next.emit()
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
	Ui.text(self, area.position + Vector2(24, 56), said[0], Chip.fit(said[0], 36, COLUMN - 48, "head"), Ui.PAPER if state == "try" else tone, "head")
	Ui.block(self, area.position + Vector2(24, 92), said[1], COLUMN - 48, 24, Ui.PAPER)
