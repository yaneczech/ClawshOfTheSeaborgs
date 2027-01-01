extends SceneTree
## Tests colour ownership and the actual Steam LED API call without a physical controller.
var bad := 0

class Desk extends Node:
	var battle_view: BattleView
	var scene: Node
	var graphics: Control
	var overlay: Control
	var swapping := false
	var chat: Node

class LightProbe extends Pad:
	var writes := []
	func write_light(output: String, color: Variant) -> bool:
		writes.append([output, color])
		return true

class FakeSteam extends RefCounted:
	var writes := []
	var types := {101: 5, 102: 13, 103: 3}
	func getInputTypeForHandle(handle: int) -> int: return types.get(handle, 0)
	func getControllerForGamepadIndex(index: int) -> int: return 101 + index
	func setLEDColor(handle: int, r: int, g: int, b: int, flags: int) -> void:
		writes.append([handle, r, g, b, flags])

func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	call_deferred("run")

func expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok: bad += 1

func run() -> void:
	var desk := Desk.new()
	root.add_child(desk)
	var pad := LightProbe.new()
	pad.app = desk
	desk.add_child(pad)
	pad.set_process(false)
	var battle := BattleView.new()
	battle.battle = LevelGen.match_for_two(5, 2, 0)
	battle.brains = [-1, -1]
	desk.battle_view = battle
	desk.scene = battle
	Ui.wear([0, 1, 2, 3], [3, 0, 2, 1])
	var available := ["", Pad.KEYBOARD, "joy:7", "steam:101"]
	pad.seat_view = battle
	pad.seat_inputs = {0: "joy:7", 1: "steam:101"}
	var colors := {"joy:7": Ui.FACTIONS[3], "steam:101": Ui.FACTIONS[0]}
	expect(pad.desired_lights(available, "joy:7") == colors, "assigned direct and Steam controllers get their chosen team colours")
	battle.battle.side = 1
	expect(pad.desired_lights(available, "steam:101") == colors, "both assigned pads retain their own colours on the other turn")
	pad.apply_lights(colors)
	pad.apply_lights(colors)
	expect(pad.writes.size() == 2, "unchanged colours are sent only once")
	pad.release_lights()
	expect(pad.writes.has(["joy:7", null]) and pad.writes.has(["steam:101", null]) and pad.applied_lights.is_empty(), "leaving play releases both physical outputs")
	pad.release_lights()
	expect(pad.writes.size() == 4, "restoring colours is idempotent")

	pad.seat_inputs = {}
	pad.turn_input = ""
	battle.battle.side = 0
	expect(pad.desired_lights(available, "joy:7") == {"joy:7": Ui.FACTIONS[3]}, "one shared controller represents the current team")
	battle.battle.side = 1
	expect(pad.desired_lights(available, "joy:7") == {"joy:7": Ui.FACTIONS[0]}, "the shared controller changes colour when the turn changes")
	pad.turn_input = "steam:101"
	expect(pad.desired_lights(available, "joy:7") == {"steam:101": Ui.FACTIONS[0]}, "claimed input wins over the previous controller")
	expect(pad.desired_lights(["", Pad.KEYBOARD, "joy:7"], "joy:7").is_empty(), "a disconnected claimed device does not transfer its colour to another")
	pad.turn_input = Pad.KEYBOARD
	expect(pad.desired_lights(available, "joy:7").is_empty(), "a keyboard turn does not light a shared controller")
	pad.turn_input = ""
	pad.seat_inputs = {0: Pad.KEYBOARD, 1: "steam:101"}
	expect(pad.desired_lights(available, "joy:7") == {"steam:101": Ui.FACTIONS[0]}, "a keyboard assignment leaves the other player's controller alone")

	battle.brains = []; battle.drill = 3
	expect(pad.desired_lights(available, "joy:7") == {"joy:7": Ui.FACTIONS[3]} and battle.local(0) and not battle.local(1), "a drill has one player, the targets belong to nobody here")
	battle.drill = -1
	battle.brains = [-1, 1]
	expect(pad.desired_lights(available, "joy:7") == {"joy:7": Ui.FACTIONS[3]}, "solo player keeps their team colour during the AI's turn")
	# The light also tells what is going on.
	battle.hud = BattleHud.new()
	battle.hud.rage = [0, 0]
	battle.battle.fury_full = 7
	var weak: Borg = battle.battle.team(0).filter(func(u): return not u.is_charger())[0]
	battle.shown = {weak.id: {"hp": 3, "alive": true}}
	Pad.struck = {}
	expect(pad.lit == {"joy:7": 0} and pad.light_news(0, 1000.0) == "", "nothing to tell, just the colour of the team")
	battle.shown[weak.id].hp = 1
	expect(pad.light_news(0, 1000.0) == "last" and pad.light_news(1, 1000.0) == "", "the last life dims only the light of its crew")
	battle.hud.rage[0] = 7
	battle.shown[weak.id].alive = false
	expect(pad.light_news(0, 1000.0) == "", "a crew that is out has nothing to be angry with")
	battle.shown[weak.id].alive = true
	battle.battle.side = 1
	expect(pad.light_news(0, 1000.0) == "last", "in the turn of the others the danger comes first")
	battle.battle.side = 0
	expect(pad.light_news(0, 1000.0) == "bang", "in one's own the tantrum does")
	Pad.struck = {0: 900}
	expect(pad.light_news(0, 1000.0) == "hit" and pad.light_news(0, 1400.0) == "bang", "a hit is seen before anything else, and only for a moment")
	Stage.calm = true
	expect(pad.light_news(0, 1000.0) == "", "a calm picture means a calm light")
	Stage.calm = false
	desk.overlay = Control.new()
	expect(pad.light_news(0, 1000.0) == "", "and so does a pause")
	desk.overlay.free(); desk.overlay = null
	var tone: Color = Ui.FACTIONS[3]
	expect(Pad.light_tone(tone, "hit", 900.0, 900.0) == Color.RED and Pad.light_tone(tone, "hit", 1350.0, 900.0).is_equal_approx(tone), "red fades back into the colour of the team")
	expect(Pad.light_tone(tone, "bang", Pad.BREATH * 0.5).get_luminance() > tone.get_luminance() and Pad.light_tone(tone, "last", Pad.BREATH * 0.5).get_luminance() < tone.get_luminance() * 0.3, "the tantrum brightens it, the last life dims it")
	var shades := {}
	for ms in int(Pad.BREATH): shades[Pad.light_tone(tone, "last", ms)] = true
	expect(shades.size() == 9, "one breath is a few steps, not a flood of orders")
	battle.hud.stand_in.free(); battle.hud.free(); battle.hud = null
	Pad.struck = {}
	var link := Link.new()
	link.me = 1
	battle.link = link
	battle.owners = [0, 1]
	battle.brains = [-1, -1]
	battle.battle.side = 0
	expect(pad.desired_lights(available, "steam:101") == {"steam:101": Ui.FACTIONS[0]}, "a network guest sees their own colour, even during a remote turn")
	battle.over = true
	expect(pad.desired_lights(available, "steam:101").is_empty(), "the result screen releases active gameplay colours")
	battle.link = null
	link.free()

	desk.battle_view = null
	var crew := CrewScreen.new()
	crew.mode = "last"
	crew.drivers = [-1, 1, -1, -1]
	crew.size = Vector2(1920, 1080)
	root.add_child(crew)
	crew.set_process(false)
	desk.scene = crew
	crew.player_step = 2
	crew.tones = [2, 3, 1, 0]
	crew.inputs = {0: "joy:7", 3: "steam:101"}
	expect(pad.desired_lights(available + ["joy:8"], "joy:8") == {"joy:7": Ui.FACTIONS[2], "steam:101": Ui.FACTIONS[0], "joy:8": Ui.FACTIONS[1]}, "staged four-player setup previews assigned and shared colours")
	crew.tones[2] = 3
	expect(pad.desired_lights(available + ["joy:8"], "joy:8")["joy:8"] == Ui.FACTIONS[3], "changing the colour immediately changes the preview")
	expect(Pad.sony_rgb("Wireless Controller", {"vendor_id": 0x054c, "product_id": 0x05c4}), "DualShock 4 USB identity is detected")
	expect(Pad.sony_rgb("DualSense Wireless Controller", {}), "DualSense Bluetooth name is detected")
	expect(not Pad.sony_rgb("DualShock 3", {"vendor_id": 0x054c, "product_id": 0x0268}), "PS3 does not receive an RGB command")
	expect(not Pad.sony_rgb("Xbox Wireless Controller", {}), "Xbox does not receive PlayStation RGB commands")

	var fake := FakeSteam.new()
	Pad.steam.api = fake
	Pad.steam.started = true
	Pad.steam.connected_handles = [101, 102, 103]
	expect(Pad.steam.handle_for_joypad({"steam_input_index": 0}) == 101, "legacy Steam virtual pad resolves to the physical handle")
	expect(Pad.light_for_joypad(7, "Steam Virtual Gamepad", {"steam_input_index": 0}) == "steam:101", "emulated Xbox input uses the physical PlayStation LED via Steam")
	expect(Pad.light_for_joypad(8, "Steam Virtual Gamepad", {"steam_input_index": 2}) == "", "emulated Xbox hardware is not sent a PlayStation light command")
	expect(Pad.light_for_joypad(9, "DualSense Wireless Controller", {"vendor_id": 0x054c, "product_id": 0x0ce6}) == "joy:9", "a directly connected DualSense uses Godot even with Steam running")
	expect(pad.light_output("steam:101") == "steam:101" and pad.light_output("steam:103") == "", "Steam native RGB uses hardware type, not glyph settings")
	expect(Pad.steam.light_on(101, Color("ffb01f")) and fake.writes.back() == [101, 255, 176, 31, 0], "GodotSteam receives exact RGB bytes for DualShock 4")
	expect(Pad.steam.light_on(102, Color("3fb4ff")) and fake.writes.back() == [102, 63, 180, 255, 0], "DualSense receives its independent RGB bytes")
	expect(Pad.steam.light_on(101, null) and fake.writes.back() == [101, 0, 0, 0, 1], "Steam release restores the user's lighting preference")
	expect(not Pad.steam.light_on(103, Color.RED), "non-PlayStation devices are skipped")
	Pad.steam.connected_handles.erase(102)
	expect(not Pad.steam.light_on(102, Color.RED), "a disconnected physical handle is skipped")
	Pad.steam.started = false
	Pad.steam.connected_handles.clear()
	Pad.steam.api = null
	desk.scene = null
	crew.queue_free()
	battle.terrain.lines.free()
	for orphan in [battle.terrain, battle.fx, battle.toys, battle.crowd]: orphan.free()
	battle.free()
	desk.queue_free()
	await process_frame
	print("TEAM LIGHTS ", "PASS" if bad == 0 else "FAIL %d" % bad)
	quit(bad)
