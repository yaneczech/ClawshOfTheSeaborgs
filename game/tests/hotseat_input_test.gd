extends SceneTree
## Local input ownership, staged confirmation and rumble routing, without physical devices.
var failures := 0
class Desk extends Node:
	var battle_view: BattleView
	var scene: Node
	var graphics: Control
	var overlay: Control
	var swapping := false
	var chat: Node
class Motors extends RefCounted:
	var calls := []
	func triggerVibration(handle, left, right): calls.append([handle, left, right])

func _initialize():
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")
func expect(ok: bool, label: String):
	print("ok " if ok else "FAIL ", label)
	if not ok: failures += 1
func button(device: int, index: int, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = index
	event.pressed = pressed
	root.push_input(event)
func run():
	Words.talk("en")
	var desk := Desk.new()
	root.add_child(desk)
	var pad := Pad.new()
	pad.app = desk
	desk.add_child(pad)
	pad.set_process(false)
	var view := BattleView.new()
	view.battle = LevelGen.match_for_two(15, 2, 0)
	view.brains = [-1, -1]
	desk.battle_view = view
	desk.scene = view
	pad.pending_inputs = {0: "joy:7", 1: Pad.KEYBOARD}
	pad.sync_turn()
	expect(pad.allowed_source("joy:7", true) and not pad.allowed_source("joy:8", true) and not pad.allowed_source(Pad.KEYBOARD, true), "assigned controller owns first turn")
	expect(Pad.vibration_source() == "joy:7", "rumble uses assigned controller independently of last input")
	button(7, JOY_BUTTON_A, true)
	expect(Pad.on and Pad.hand == 7 and pad.down.get("a", false), "real gamepad event reaches assigned seat")
	button(8, JOY_BUTTON_A, true)
	expect(Pad.hand == 7 and pad.down.get("a", false), "second device cannot replace the active controller")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_A
	key.pressed = true
	root.push_input(key)
	expect(Pad.on and Pad.hand == 7, "keyboard cannot steal focus from assigned pad")
	key.pressed = false
	root.push_input(key)
	button(8, JOY_BUTTON_A, false)
	button(7, JOY_BUTTON_A, false)
	Pad.feel("hit")
	expect(Input.get_joy_vibration_strength(7).length() > 0.0, "Godot vibration dispatched to assigned device")
	pad.track_raw("joy:7", "b0", true)
	view.battle.side = 1
	pad.sync_turn()
	expect(pad.allowed_source(Pad.KEYBOARD, true) and not pad.allowed_source("joy:7", true), "keyboard alone owns second turn")
	expect(Pad.vibration_source() == "", "keyboard turn does not rumble the other player's controller")
	view.battle.side = 0
	pad.sync_turn()
	expect(not pad.allowed_source("joy:7", true), "held button cannot cross turns")
	pad.track_raw("joy:7", "b0", false)
	expect(pad.allowed_source("joy:7", true), "release enables new controller press")
	pad.seat_inputs = {}
	pad.seat_turn = -1
	pad.sync_turn()
	expect(pad.allowed_source("joy:8", true) and not pad.allowed_source("joy:7", true) and not pad.allowed_source(Pad.KEYBOARD, true), "shared seat locks first deliberate input")
	view.battle.side = 1
	pad.sync_turn()
	expect(pad.allowed_source("joy:7", true), "another controller can own the next shared turn")
	var menu := Control.new()
	desk.overlay = menu
	pad.sync_turn()
	expect(pad.allowed_source(Pad.KEYBOARD, true), "pause remains available to other input devices")
	desk.overlay = null
	menu.free()
	pad.sync_turn()
	expect(pad.allowed_source("joy:7") and not pad.allowed_source(Pad.KEYBOARD), "closing pause restores that turn's input ownership")
	var fake := Motors.new()
	Pad.steam.api = fake
	Pad.steam.started = true
	Pad.steam.active_handle = 100
	pad.seat_inputs = {1: "steam:101"}
	pad.seat_turn = -1
	pad.sync_turn()
	Pad.feel("hit")
	expect(fake.calls.size() > 0 and fake.calls.back()[0] == 101 and fake.calls.back()[1] > 0, "Steam vibration reaches the assigned handle")
	await create_timer(.2).timeout
	expect(fake.calls.back() == [101, 0, 0], "Steam vibration stops after the impulse")
	Pad.steam.started = false
	Pad.steam.api = null
	Pad.steam.clear()
	# A blow is felt by whoever it lands on, not only by whoever deals it.
	var mine: int = view.battle.team(0)[0].id; var theirs: int = view.battle.team(1)[0].id
	var feels := func(side: int, brains: Array, what: String, ids: Array, taken: String, sea := false) -> Array:
		view.battle.side = side; view.brains = brains; view.by_sea = sea
		pad.sync_turn(); Pad.felt = []; Pad.on = true; Pad.hand = 7
		for device in [7, 8]: Input.stop_joy_vibration(device)
		view.feel(what, ids, taken)
		return [Pad.felt.duplicate(), Input.get_joy_vibration_strength(7).length() > 0.0, Input.get_joy_vibration_strength(8).length() > 0.0]
	pad.seat_inputs = {0: "joy:7", 1: "joy:8"}
	expect(feels.call(1, [-1, -1], "hit", [mine], "ouch") == [["ouch", "hit"], true, true], "both the one who hits and the one who is hit feel it")
	expect(feels.call(1, [-1, -1], "", [mine], "push") == [["push"], true, false], "a push is felt by its victim alone")
	expect(feels.call(0, [-1, -1], "", [theirs], "quake", true) == [["quake"], false, true], "a vent shakes whoever stands beside it")
	expect(feels.call(1, [-1, 1], "hit", [mine], "ouch")[0] == ["ouch"], "a computer hits my crew and I feel it")
	expect(feels.call(1, [-1, 1], "hit", [theirs], "ouch")[0] == [], "what computers do to each other stays with them")
	expect(feels.call(0, [-1, 1], "hit", [theirs], "ouch")[0] == ["hit"], "my own blow is felt as before")
	expect(feels.call(0, [-1, 1], "hit", [theirs], "ouch", true)[0] == [], "the sea is nobody's blow")
	pad.seat_inputs = {}
	expect(feels.call(1, [-1, -1], "", [mine], "push", true)[0] == ["push"], "one gamepad for two: a current is felt whoever it takes")
	expect(feels.call(1, [-1, -1], "", [mine], "push")[0] == [], "but what the one on turn does to the other is felt once, as their blow")
	view.paused = true
	expect(feels.call(0, [-1, 1], "hit", [mine], "ouch")[0] == [], "nothing shakes under the pause menu")
	view.paused = false
	Pad.feel("fall", "joy:7")
	Pad.hush()
	Input.stop_joy_vibration(7)      # it is not really there
	await create_timer(.3).timeout
	expect(Input.get_joy_vibration_strength(7).length() == 0.0, "and what has begun does not go on")
	view.brains = [-1, -1]; view.by_sea = false; pad.seat_inputs = {}
	# Player setup can never start the game at the first confirmation.
	var crew := CrewScreen.new()
	crew.crews = [LevelGen.usual(Defs.TEAM), LevelGen.usual(Defs.TEAM)]
	crew.drivers = [-1, -1]
	crew.fixed = true
	root.add_child(crew)
	crew.set_process(false)
	var starts := [0]
	crew.fight.connect(func(): starts[0] += 1)
	expect(crew.player_step == 0 and crew.may(0) and not crew.may(1), "first player has their own setup step")
	crew.ready_for_match()
	expect(crew.player_step == 1 and starts[0] == 0 and not crew.may(0) and crew.may(1), "first player confirms without starting the match")
	crew.go.pressed.emit()
	expect(crew.player_step == 1 and starts[0] == 0, "a double click does not skip the second player")
	desk.scene = crew
	desk.battle_view = null
	crew.inputs = {0: "joy:7"}
	crew.by_hand = {0: true}
	expect(not pad.allowed_source("joy:7", true) and pad.allowed_source("joy:8", true) and pad.allowed_source(Pad.KEYBOARD, true), "the first player's controller cannot confirm for the second")
	# Pressing a controller chooses it.
	crew.inputs = {}
	button(8, JOY_BUTTON_A, true); button(8, JOY_BUTTON_A, false)
	expect(crew.inputs == {1: "joy:8"}, "pressing a controller chooses it")
	pad.allowed_source("joy:9", true)
	expect(crew.inputs == {1: "joy:9"}, "another one takes over, so it is clear which is which")
	pad.allowed_source(Pad.KEYBOARD, true); pad.allowed_source("joy:8")
	expect(crew.inputs == {1: "joy:9"}, "the keyboard and a mere touch change nothing")
	crew.inputs = {1: Pad.KEYBOARD}
	crew.input_chip.stepped.emit(-1)
	expect(crew.inputs == {1: ""} and pad.allowed_source("joy:8", true) and crew.inputs == {1: ""}, "what was chosen by the arrows stays, also when a controller did it")
	crew.by_hand = {0: true}; crew.inputs = {0: "joy:7"}
	expect(not pad.allowed_source("joy:7", true) and crew.inputs == {0: "joy:7"}, "nobody takes a controller somebody chose")
	crew.by_hand = {}
	expect(pad.allowed_source("joy:7") and crew.inputs == {0: "joy:7"} and pad.allowed_source("joy:7", true) and crew.inputs == {}, "one controller for two goes round the table")
	expect(pad.allowed_source("joy:7", true) and crew.inputs == {}, "and nobody gets it back alone")
	pad.track_raw("joy:7", "b0", true)
	pad.change_hands()
	expect(not pad.track_raw("joy:7", "b0", true) and pad.track_raw("joy:7", "b0", false) == false and pad.track_raw("joy:7", "b0", true), "a held button does nothing for the next player")
	pad.track_raw("joy:7", "b0", false)
	expect(Pad.named(["Xbox", "PlayStation"], 0) == "Controller (Xbox)" and Pad.named(["Xbox", "PlayStation", "Xbox"], 2) == "Controller (Xbox 2)" and Pad.named(["PlayStation", "PlayStation"], 0) == "Controller (PlayStation 1)" and Pad.named(["", ""], 1) == "Controller 2" and Pad.named([""], 0) == "Controller", "a number only for two of a kind")
	crew.inputs = {0: Pad.KEYBOARD}
	expect(pad.allowed_source(Pad.KEYBOARD, true) == (Pad.sources().size() == 2), "the only keyboard goes round the table")
	crew.back_step()
	expect(crew.player_step == 0, "setup can return to previous player")
	crew.ready_for_match()
	crew.ready_for_match()
	expect(starts[0] == 1, "only the final confirmation starts the match")
	expect(crew.steps() == 2 and crew.step_of(1) == 2, "a fixed crew has one step for each player")
	var four := CrewScreen.new()
	four.mode = "last"
	four.drivers = [-1, 1, -1, -1]
	root.add_child(four)
	four.set_process(false)
	var started_four := [0]
	four.fight.connect(func(): started_four[0] += 1)
	expect(four.steps() == 4 and four.step_of(0) == 2 and four.step_of(3) == 4, "the seabed and the players come first, the computer has no step")
	four.ready_for_match()
	expect(four.player_step == 0, "advanced setup selects the first human")
	four.ready_for_match()
	expect(four.player_step == 2 and started_four[0] == 0, "AI does not get a confirmation step")
	four.ready_for_match()
	expect(four.player_step == 3 and started_four[0] == 0, "third human has an independent step")
	four.ready_for_match()
	expect(started_four[0] == 1, "all human seats must confirm")
	four.queue_free()
	crew.queue_free()
	desk.battle_view = null
	desk.scene = null
	view.terrain.lines.free()
	for orphan in [view.terrain, view.fx, view.toys, view.crowd]: orphan.free()
	view.free()
	desk.queue_free()
	await process_frame
	print("HOTSEAT ", "PASS" if failures == 0 else "FAIL")
	quit(failures)
