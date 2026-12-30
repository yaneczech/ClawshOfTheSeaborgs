extends Node
## Game flow: menu -> which game -> who with what -> match -> result -> rematch; and the campaign beside it:
## map -> story -> match -> result -> story -> choice -> map.

signal swapped
var scene: Node
var layer := CanvasLayer.new()
var curtain := ColorRect.new()
var overlay: Control
var graphics: Control          # over the overlay: PictureScreen or PadScreen
var battle_view: BattleView
var swapping := false
var slow := 1.0 / 60.0         # length of a frame, smoothed
var settle := 0
var game := 0                 # index to Defs.GAMES
var card := 0                 # index to Defs.CARDS, the game that was picked
var first := 0                # who starts; the next match begins with somebody else
var settings := {"output": 0, "music": 0.7, "sound": 0.9, "tempo": 0.85, "voice": true, "comics": true, "updates": true, "played": 0, "taught": [false, false, false], "outlined": 0, "drivers": [-1, 1, -2, -2], "flags": [0, 1, 2, 3], "tones": [0, 1, 2, 3], "found": [], "feats": [], "crewed": [], "crowned": false, "drilled": [], "picture": {}, "language": "", "pad": 0, "buzz": 2, "twice": false, "swift": 1.0, "dead": 0.25, "flipped": false, "large": false, "calm": false, "clock": 2, "giant_unlocked": false, "team_lights": true}
var giant_cheat := false       # session-only, never written to disk
var cheat_source := ""
var scampi_cheat := false
var cheat_index := [0, 0]            # how much of each code has been given
## Kanimiso and the langoustine, on the keyboard and on a gamepad; hers is his the other way round.
const CHEATS := [
	[["I", "D", "K", "F", "A"], ["up", "up", "down", "down", "left", "right", "left", "right", "b", "a"]],
	[["I", "D", "D", "Q", "D"], ["down", "down", "up", "up", "right", "left", "right", "left", "b", "a"]]]
var cheat_at := 0
var crews := {}               # mode -> crews; a rematch keeps them
var campaign: Campaign
var mission := ""             # the one being played, "" outside the campaign
var biome := "reef"
var scenery := 1               # what the reef around looks like; a saved match comes back to the same one
var worn := [[0, 1, 2, 3], [0, 1, 2, 3]]      # the factions and the colours of the match, also for its result
var link: Link                # friends on other computers, or null
var chat: Chat
var pad := Pad.new()
var note := FeatNote.new()
var watch: Feats              # what is being earned in the match that is on
static var SETTINGS: String:
	get: return "user://%snastaveni.json" % ("test_%d_" % OS.get_process_id() if OS.has_environment("SEABORGS_TEST") else "")

func _ready() -> void:
	if "--online-self-test" in OS.get_cmdline_user_args():
		await get_tree().process_frame
		var result := await Online.check()
		for one in [pad.frame, pad, curtain, layer]: one.free()
		get_tree().quit(result)
		return
	if "--steam-self-test" in OS.get_cmdline_user_args():
		var checks := preload("res://game/steam/steam_checks.gd")
		var ok := checks.check(not OS.has_feature("editor"))
		pad.frame.free()
		pad.free()
		curtain.free()
		layer.free()
		get_tree().quit(0 if ok else 1)
		return
	add_child(Sfx.new())
	get_viewport().canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pad.app = self
	add_child(pad)
	load_settings()
	var talk := CanvasLayer.new()
	talk.layer = 40
	add_child(talk)
	chat = Chat.new()
	chat.app = self
	talk.add_child(chat)
	note.app = self
	talk.add_child(note)
	layer.layer = 50
	add_child(layer)
	curtain.color = Ui.INK
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(curtain)
	# The first start compiles shaders and may take a while; say so.
	var splash := Splash.new()
	splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(splash)
	var portraits := Portraits.new()
	add_child(portraits)
	await portraits.build()
	swapped.connect(splash.queue_free, CONNECT_ONE_SHOT)
	Sfx.background("ambience")
	if settings.updates and not Updates.store and not OS.has_environment("SEABORGS_TEST"):
		var updates := Updates.new()
		add_child(updates)
		updates.ask()
	show_menu()

func _process(delta: float) -> void:
	if swapping or battle_view == null: return
	if link != null and link.hosting and not battle_view.over: mind_seats()
	battle_view.count_down(delta / maxf(Engine.time_scale, 0.01))
	slow = lerpf(slow, delta / maxf(Engine.time_scale, 0.01), 0.02)
	settle += 1
	if settle < 150: return
	settle = 0
	Picture.tire(get_viewport(), slow)

func load_settings() -> void:
	var data := Store.read(SETTINGS)
	for key in settings:
		# An older or damaged file must not bring in something of another kind.
		if data.has(key) and (typeof(data[key]) == typeof(settings[key]) or (data[key] is float and settings[key] is int)): settings[key] = data[key]
	if "boss" in Campaign.restore().done: settings.giant_unlocked = true
	if settings.giant_unlocked and "boss" not in settings.feats: settings.feats.append("boss")
	settings.outlined = maxi(0, int(settings.outlined))
	settings.output = clampi(int(settings.output), 0, 2)
	settings.clock = clampi(int(settings.clock), 0, Link.CLOCKS.size() - 1)
	# A tempo of zero would stop the whole game, a volume of ten would hurt.
	settings.tempo = clampf(settings.tempo, 0.5, 1.4)
	for key in ["music", "sound"]: settings[key] = clampf(settings[key], 0.0, 1.0)
	settings.drivers = settings.drivers.map(func(d): return clampi(int(d), -2, 2) if d is float or d is int else -2)
	while settings.drivers.size() < 4: settings.drivers.append(-2)
	for key in ["flags", "tones"]:
		settings[key] = settings[key].map(func(f): return int(f) if f is float or f is int else -1)
		if not Ui.fair_flags(settings[key]): settings[key] = [0, 1, 2, 3]
	for who in 2: settings.drivers[who] = maxi(-1, settings.drivers[who])
	settings.found = Toy.KINDS.filter(func(k): return k in settings.found)
	settings.feats = Feats.LIST.filter(func(k): return k in settings.feats)
	settings.crewed = Defs.BORGS.keys().filter(func(k): return k in settings.crewed)
	settings.drilled = Drills.LIST.map(func(d): return d.key).filter(func(k): return k in settings.drilled)
	while settings.taught.size() < Defs.CARDS.size(): settings.taught.append(false)
	speak()
	settings.picture = Picture.take(settings.picture)
	Picture.fit(get_window())
	Picture.apply(get_window())
	apply_settings()

## The tests speak Czech unless told otherwise, whatever the computer they run on.
func speak() -> void:
	var wish: String = settings.language
	if OS.has_environment("SEABORGS_TEST") and wish == "": wish = OS.get_environment("SEABORGS_LANG") if OS.has_environment("SEABORGS_LANG") else "cs"
	Words.talk(wish)

func apply_settings() -> void:
	Sfx.output(settings.output)
	Stage.calm = settings.calm
	var resized: bool = BattleHud.large != settings.large
	BattleHud.large = settings.large
	BattleHud.told = settings.outlined
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Hudba"), linear_to_db(maxf(0.0001, settings.music)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Zvuky"), linear_to_db(maxf(0.0001, settings.sound)))
	if battle_view != null:
		battle_view.tempo = settings.tempo
		battle_view.voice = settings.voice and battle_view.drill < 0
		battle_view.comics = settings.comics
		for one in [battle_view.hud, battle_view.guide]: if one != null: BattleHud.enlarge(one)
		if resized: battle_view.go_home()
	settings.pad = clampi(settings.pad, 0, Words.PAUSE.marks.size() - 1)
	pad.rename(settings.pad)
	settings.buzz = clampi(settings.buzz, 0, 2)
	settings.swift = clampf(settings.swift, 0.4, 2.0)
	settings.dead = clampf(settings.dead, 0.1, 0.6)
	Pad.buzz = [0.0, 0.5, 1.0][settings.buzz]
	Pad.team_lights = settings.team_lights
	pad.light_tick = 0.0
	if not Pad.team_lights: pad.release_lights()
	Pad.twice = settings.twice
	Pad.swift = settings.swift
	Pad.dead = settings.dead
	Pad.flipped = settings.flipped
	Store.write(SETTINGS, settings)

func giant_available(networked: bool) -> bool:
	return settings.giant_unlocked or (giant_cheat and not networked)

func scampi_available(networked := true) -> bool: return Feats.whole(settings.feats) or (scampi_cheat and not networked)

## A crew with only those that the player here may have.
func earned_crew(crew: Array, networked: bool) -> Array: return CrewScreen.plain(crew, giant_available(networked), scampi_available(networked))

## The keyboard and controller codes work only at the main menu, with one input source.
func cheat_input(token: String, source: String) -> bool:
	if swapping or not scene is MenuScreen or overlay != null or graphics != null or link != null:
		cheat_index = [0, 0]
		return false
	var now := Time.get_ticks_msec()
	if source != cheat_source or now - cheat_at > 5000: cheat_index = [0, 0]
	cheat_source = source
	cheat_at = now
	var consumed := false
	for which in 2:
		var code: Array = CHEATS[which][0 if source == Pad.KEYBOARD else 1]
		if token != code[cheat_index[which]]:
			cheat_index[which] = 1 if token == code[0] else 0
			continue
		cheat_index[which] += 1
		if source == Pad.KEYBOARD or token in ["b", "a"]: consumed = true
		if cheat_index[which] < code.size(): continue
		cheat_index[which] = 0
		if which == 0: giant_cheat = true
		else: scampi_cheat = true
		scene.cheer_cheat(["giant", "scampi"][which])
		Sfx.play("unlock", 0.0, -5.0)
	return consumed

## `floor` is where a match goes; its name stands on the curtain while everything is being built.
func swap_scene(make: Callable, floor := "") -> void:
	while swapping: await get_tree().process_frame
	swapping = true
	cheat_index = [0, 0]
	pad.reset_focus()
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	var dive: Dive = null
	if floor != "":
		dive = Dive.to(floor)
		dive.modulate.a = 0.0
		layer.add_child(dive)
	var tween := create_tween()
	if dive != null: tween.tween_property(dive, "modulate:a", 1.0, 0.22).set_delay(0.12)
	tween.set_parallel()
	tween.tween_property(curtain, "color:a", 1.0, 0.22)
	await tween.finished
	battle_view = null
	if scene != null:
		scene.queue_free()
		await get_tree().process_frame
	Engine.time_scale = 1.0
	Ui.wear()
	if dive != null: await get_tree().process_frame      # it has to be on the screen before everything stops
	scene = make.call()
	for i in 3: await get_tree().process_frame
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swapped.emit()
	create_tween().tween_property(curtain, "color:a", 0.0, 0.45)
	if dive != null:
		var away := create_tween()
		away.tween_property(dive, "modulate:a", 0.0, 0.25)
		away.tween_callback(dive.queue_free)
	swapping = false

func screen(control: Control) -> Control:
	var holder := CanvasLayer.new()
	add_child(holder)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(control)
	control.tree_exited.connect(holder.queue_free)
	return control

func show_menu() -> void:
	# Once, right after the last one.
	if scampi_available() and not settings.crowned:
		settings.crowned = true
		note.hush()
		Store.write(SETTINGS, settings)
		show_feats()
		return
	Sfx.tune("music_menu")
	swap_scene(func():
		var menu := MenuScreen.new()
		menu.found = settings.found.size()
		var kept := Saved.read(Saved.MATCH)
		if not kept.is_empty(): menu.kept = Words.MENU.play_on % [Words.GAMES[kept.card][0], kept.battle.round_no]
		menu.mission = running(Campaign.restore())
		menu.fresh = settings.played < 1 and settings.drilled.is_empty() and settings.found.is_empty() and settings.feats.is_empty() and menu.kept == "" and not Campaign.exists()
		menu.learn.connect(show_drill.bind(0, true))
		menu.resume.connect(resume_match)
		add_child(menu)
		menu.play.connect(show_pick)
		menu.campaign.connect(open_campaign)
		menu.net.connect(show_net)
		menu.settings.connect(show_pause.bind(true))
		menu.finds.connect(show_finds)
		menu.feats.connect(show_feats)
		menu.train.connect(show_drills)
		return menu)

func show_finds() -> void:
	swap_scene(func():
		var finds := FindsScreen.new()
		finds.found = settings.found
		finds.back.connect(show_menu)
		return screen(finds))

func show_feats() -> void:
	Sfx.tune("music_menu")
	swap_scene(func():
		var page := FeatsScreen.new()
		page.earned = settings.feats
		page.crewed = settings.crewed
		page.back.connect(show_menu)
		return screen(page))

## What the people at this computer have just done, if anything.
func note_feats(view: BattleView, events: Array[Dictionary]) -> void:
	var here := range(view.battle.teams).filter(func(team): return view.brains[team] == -1 and (view.owners.is_empty() or view.link == null or view.owners[team] == view.link.me))
	watch.see(events, view.battle, here)
	var whole := scampi_available()
	for key in watch.got:
		if key in settings.feats: continue
		settings.feats.append(key)
		note.announce(FeatsScreen.MARKS[key], Words.FEATS.pop % [settings.feats.size(), Feats.LIST.size()], Words.FEATS.list[key][0])
	if scampi_available() and not whole: note.announce("clap", Words.FEATS.title, Words.FEATS.prize)
	if not watch.got.is_empty() or view.battle.winner >= 0:
		settings.crewed = watch.crews.duplicate()
		Store.write(SETTINGS, settings)
	watch.got.clear()

## Somebody poked a thing in the reef; the first time it goes to the collection.
func note_find(toy: Toy) -> void:
	if toy.kind in settings.found: return
	settings.found.append(toy.kind)
	Store.write(SETTINGS, settings)
	Sfx.play("reward", 0.0, -12.0)
	battle_view.hud.popup(toy.global_position + Vector3(0, 0.2, 0), Words.FINDS.pop % [settings.found.size(), Toy.KINDS.size()], Ui.GOLD, 30)

func show_drills() -> void:
	Drills.whole = scampi_available(false)
	Sfx.tune("music_menu")
	swap_scene(func():
		var page := DrillsScreen.new()
		page.done = settings.drilled
		page.back.connect(show_menu)
		page.chosen.connect(show_drill)
		return screen(page))

## `lead`: straight from the menu, before the campaign.
func show_drill(index: int, lead := false) -> void:
	Drills.whole = scampi_available(false)
	mission = ""
	Sfx.tune("music_reef", -8.0)
	swap_scene(func():
		var view := BattleView.new()
		add_child(view)
		battle_view = view
		view.drill = index
		view.tempo = settings.tempo
		view.voice = false
		view.comics = settings.comics
		view.setup(Drills.make(index), 100 + index)
		view.toys.poked.connect(note_find)
		var guide := DrillGuide.new()
		guide.view = view
		guide.index = index
		guide.lead = lead
		guide.onto.connect(func(): if not swapping: open_campaign())
		view.guide = guide
		view.hud.get_parent().add_child(guide)
		guide.solved.connect(func(which: int):
			var key: String = Drills.LIST[which].key
			if key in settings.drilled: return
			settings.drilled.append(key)
			Store.write(SETTINGS, settings))
		guide.next.connect(func():
			if swapping: return
			if index + 1 < Drills.many(): show_drill(index + 1)
			else: show_drills())
		return view)

func show_pick() -> void:
	if link != null:
		link.open = true
		link.tell({"t": "lobby"})
	swap_scene(func():
		var pick := PickScreen.new()
		pick.advised = 0 if settings.played < 1 else (1 if settings.played < 3 else 2)
		pick.rival = settings.drivers[1]
		pick.alone = link == null
		pick.flags = settings.flags.duplicate()
		pick.tones = settings.tones.duplicate()
		if link == null: Ui.wear(settings.flags, settings.tones)
		pick.back.connect(show_menu if link == null else show_net)
		pick.chosen.connect(func(which: int):
			card = which
			game = mini(which, 2)
			first = 0
			if link == null:
				settings.drivers[1] = pick.rival
				settings.flags = pick.flags.duplicate()
				settings.tones = pick.tones.duplicate()
			apply_settings()
			if Defs.GAMES[game].all: show_crew()
			elif link == null and settings.drivers[1] == -1: show_crew(true)
			else: show_match())
		return screen(pick))

func show_crew(fixed := false) -> void:
	var mode: String = Defs.CARDS[card]
	swap_scene(func():
		var crew := CrewScreen.new()
		crew.mode = mode
		crew.fixed = fixed
		crew.giant_allowed = not fixed and giant_available(link != null)
		crew.scampi_allowed = not fixed and scampi_available(link != null)
		crew.crews = [LevelGen.usual(Defs.TEAM), LevelGen.usual(Defs.TEAM)] if fixed else crews.get(mode, [])
		if not fixed: crew.crews = crew.crews.map(earned_crew.bind(link != null))
		crew.drivers = settings.drivers.duplicate()
		# Alone against one is a duel; the third seat invites somebody.
		if mode == "last" and crew.drivers[2] < -1 and crew.crews.is_empty(): crew.drivers[2] = 1
		crew.biome = biome
		crew.flags = settings.flags.duplicate()
		crew.tones = settings.tones.duplicate()
		Ui.wear(crew.flags, crew.tones)
		if link != null:
			crew.owners = seat_friends(crew.drivers, Defs.MODES[mode].most)
			# A new guest must select their own earned reward, rather than inheriting a
			# special creature stored in a seat from a previous local match.
			for who in mini(crew.crews.size(), crew.owners.size()):
				if crew.owners[who] > 0: crew.crews[who] = CrewScreen.plain(crew.crews[who])
			crew.changed.connect(lay_table)
			lay_table.call_deferred()
		crew.back.connect(show_pick)
		crew.fight.connect(func():
			if not fixed: crews[mode] = crew.crews
			if link == null:
				pad.pending_inputs = {}
				var taken := range(crew.crews.size()).filter(func(who): return crew.drivers[who] > -2)
				for index in taken.size():
					if crew.drivers[taken[index]] == -1 and crew.inputs.has(taken[index]): pad.pending_inputs[index] = crew.inputs[taken[index]]
				for who in crew.drivers.size(): settings.drivers[who] = crew.drivers[who]
				settings.flags = crew.flags.duplicate()
				settings.tones = crew.tones.duplicate()
				apply_settings()
			else: seats = [crew.drivers.duplicate(), crew.owners.duplicate(), crew.flags.duplicate(), crew.tones.duplicate()]
			biome = crew.biome
			show_match())
		return screen(crew))

## The factions or colours of the teams when some seats are empty: those first who sit, the rest behind them.
static func seated(flags: Array, who: Array) -> Array:
	var order := who.map(func(w): return flags[w])
	return order + flags.filter(func(f): return f not in order)

## The match that was picked: how it is set up and who plays it.
func plan_match() -> Array:
	var setup := {"seed": randi_range(1, 999999), "game": game, "mode": Defs.CARDS[card], "first": first}
	if not Defs.GAMES[game].all: return [setup, settings.drivers.slice(0, 2)]
	if link == null: crews[setup.mode] = crews[setup.mode].map(earned_crew.bind(false))
	var who := range(crews[setup.mode].size()).filter(func(w): return settings.drivers[w] > -2)
	if link != null: who = range(seats[0].size()).filter(func(w): return seats[0][w] > -2)
	setup.crews = who.map(func(w): return crews[setup.mode][w])
	setup.biome = biome
	setup.first = first % who.size()
	return [setup, who.map(func(w): return settings.drivers[w])]

func show_match() -> void:
	mission = ""
	randomize()
	var plan := plan_match()
	if link != null:
		start_together(plan[0])
		return
	Sfx.tune("music_" + plan[0].get("biome", "reef"), -6.0)
	worn = [settings.flags.duplicate(), settings.tones.duplicate()]
	if Defs.GAMES[game].all: worn = worn.map(func(w): return seated(w, range(crews[plan[0].mode].size()).filter(func(k): return settings.drivers[k] > -2)))
	swap_scene(func():
		Ui.wear(worn[0], worn[1])
		var view := open_board(LevelGen.make(plan[0]), plan[1])
		keep_match(view)
		# Lessons are for people; the computer has read the rules.
		if not settings.taught[card] and not view.brained():
			view.hud.teach(Words.LESSONS[card])
			view.hud.taught.connect(func(): settings.taught[card] = true; apply_settings())
		view.finished.connect(show_result)
		return view, plan[0].get("biome", "reef"))

## Everything that is done from now on goes to the disk, with what a rematch needs.
func keep_match(view: BattleView) -> void:
	view.changed.connect(func(): Saved.write(Saved.MATCH, view.battle, {"drivers": view.brains, "scenery": scenery, "card": card, "first": first, "biome": biome,
		"seats": settings.drivers, "crews": crews.get(Defs.CARDS[card], []), "worn": worn, "feats": watch.pack()}))

## Back to the match that was left, as if nothing had happened.
func resume_match() -> void:
	var kept := Saved.read(Saved.MATCH)
	if kept.is_empty():
		show_menu()
		return
	mission = ""
	card = kept.card
	game = mini(card, 2)
	first = kept.first
	biome = kept.biome
	if not kept.crews.is_empty(): crews[Defs.CARDS[card]] = kept.crews
	if kept.seats.size() == settings.drivers.size(): settings.drivers = kept.seats
	worn = kept.worn
	# The game went away while the winner was still cheering.
	if kept.battle.winner >= 0:
		show_result(kept.battle)
		return
	Sfx.tune("music_" + kept.battle.biome, -6.0)
	swap_scene(func():
		Ui.wear(worn[0], worn[1])
		var view := open_board(kept.battle, kept.drivers, kept.scenery, [], kept)
		keep_match(view)
		view.finished.connect(show_result)
		return view, kept.battle.biome)

func open_board(battle: Battle, drivers: Array, around := randi_range(1, 999999), owners := [], kept := {}) -> BattleView:
	scenery = around
	var view := BattleView.new()
	add_child(view)
	battle_view = view
	view.tempo = settings.tempo
	view.voice = settings.voice
	view.comics = settings.comics
	view.setup(battle, scenery, drivers, link if not owners.is_empty() else null, owners)
	view.toys.poked.connect(note_find)
	view.hud.outlined.connect(func(): settings.outlined += 1; apply_settings())
	watch = Feats.new()
	watch.crews = settings.crewed.duplicate()
	if kept.is_empty(): watch.late = battle.round_no > 1
	else: watch.refill(kept.get("feats"))
	view.acted.connect(func(events: Array[Dictionary]): note_feats(view, events))
	return view

func show_result(battle: Battle) -> void:
	if link == null: Saved.drop(Saved.MATCH)
	elif link.hosting: Saved.drop(Saved.TABLE)
	settings.played = int(settings.played) + 1
	apply_settings()
	Sfx.tune("music_menu")
	swap_scene(func():
		Ui.wear(worn[0], worn[1])
		var result := DuelScreen.new()
		result.battle = battle
		result.waits = link != null and not link.hosting
		result.done.connect(show_menu if link == null else (show_pick if link.hosting else leave_friends))
		result.again.connect(func():
			first = (first + 1) % battle.teams
			show_match())
		return screen(result))

# --- friends on other computers --------------------------------------------------------------

var seats := []               # [drivers, owners, flags, tones] of the table the host has just closed
var troubles := ""
static var WAIT := 60000      # ms before the computer sits down for whoever was cut off
static var RECALL := 90000    # ms a guest keeps calling a host that went silent
var homes := []               # host: whose each team was at the start, whoever plays for it now
var parted := []              # host: who left on purpose, so nobody waits for them
var playing := false          # a match over the network is on, or its result
var recall := 0               # guest: until when it keeps calling back, 0 when it does not
var walled := false            # guest: the host answered nearby just before it was called
var calling := ""             # guest: the address it called last
var seating := {}             # guest: who plays for whom, as the host said last
static var SEAT: String:       # guest: where it played last and the ticket to its seat
	get: return "user://%smisto.json" % ("test_%d_" % OS.get_process_id() if OS.has_environment("SEABORGS_TEST") else "")

func leave_friends() -> void:
	var live := battle_view != null and not battle_view.over
	if link != null:
		if not link.hosting and not live: forget_seat()
		link.part("closed" if live else "left")
	playing = false
	chat.forget()
	drop_link()
	show_menu()

static func seat() -> Dictionary:
	var data := Store.read(SEAT)
	return data if data.get("address") is String and data.get("ticket") is String and data.ticket != "" else {}

static func forget_seat() -> void:
	for one in [SEAT, SEAT + Store.ASIDE]: if FileAccess.file_exists(one): DirAccess.remove_absolute(one)

func show_net() -> void:
	Sfx.tune("music_menu")
	if link != null:
		link.open = true
		link.inbox.clear()
		link.tell({"t": "lobby"})
	if is_instance_valid(scene) and scene is NetScreen and not swapping:
		scene.link = link
		scene.returning = recall > 0
		scene.seat = not seat().is_empty()
		scene.trouble = troubles
		troubles = ""
		return
	swap_scene(func():
		var page := NetScreen.new()
		page.link = link
		page.returning = recall > 0
		page.seat = not seat().is_empty()
		var kept := Saved.read(Saved.TABLE)
		if not kept.is_empty(): page.kept = Words.NET.reopen_sub % [Words.GAMES[kept.card][0], kept.battle.round_no]
		page.trouble = troubles
		troubles = ""
		page.clock = settings.clock
		page.clocked.connect(func(which: int):
			settings.clock = which
			page.clock = which
			Store.write(SETTINGS, settings))
		page.firewall_requested.connect(show_firewall)
		page.reopen.connect(reopen_table)
		page.rejoin.connect(func(): call_back(seat().get("address", "")))
		page.host.connect(func():
			connect_link()
			if link.host(): page.link = link
			else:
				drop_link()
				page.trouble = "port")
		page.host_far.connect(func():
			connect_link()
			if link.host_far(Online.new_code()): page.link = link
			else:
				drop_link()
				page.trouble = "epic")
		page.join.connect(func(address: String):
			# Shown nearby and yet silent: a firewall lets the shouting through, but not the visitors.
			var near: bool = page.scout.found.has(address.strip_edges().get_slice(":", 0))
			connect_link()
			walled = near
			calling = address
			if link.join(address): page.link = link
			else:
				drop_link()
				page.trouble = "epic" if Online.read_code(address) != "" else "code_bad" if Online.possible() else "address_bad")
		page.ready_to_pick.connect(show_pick)
		page.back.connect(func():
			if link == null and recall == 0: show_menu()
			else:
				# One step back: out of this game, but still looking for another.
				recall = 0
				playing = false
				chat.forget()
				drop_link()
				page.returning = false
				page.seat = not seat().is_empty()
				page.link = null)
		return screen(page))

func connect_link() -> void:
	walled = false
	drop_link()
	link = Link.new()
	link.ticket = seat().get("ticket", "")
	add_child(link)
	link.news.connect(hear)
	link.left.connect(friend_left)
	link.returned.connect(friend_back)
	var guests := [0]
	link.joined.connect(func():
		if link != null:
			if not link.hosting or link.count > guests[0]: Sfx.play("joined", 0.0, -9.0)
			guests[0] = link.count
			if link.hosting and is_instance_valid(scene) and scene is NetScreen and scene.trouble.begins_with("friend_"): scene.trouble = ""
		if link != null and not link.hosting and link.ticket != "":
			Store.write(SEAT, {"address": calling, "ticket": link.ticket})
			recall = 0
			if is_instance_valid(scene) and scene is NetScreen: scene.returning = false
		# A newcomer comes to the table where the others already are.
		if link != null and link.hosting and is_instance_valid(scene) and scene is CrewScreen: reseat())
	link.ended.connect(cut_off)
	link.mismatched.connect(func(why: String): if is_instance_valid(scene) and scene is NetScreen: scene.trouble = why)

func drop_link() -> void:
	if link != null: link.queue_free()
	if link != null and battle_view != null:
		battle_view.link = null      # it stays until the scene has changed
		# Its end would pass for one of a match at this computer and take the saved one with it.
		if battle_view.finished.is_connected(show_result): battle_view.finished.disconnect(show_result)
	link = null

## The connection is gone, or the computers do not agree any more.
func cut_off(why: String) -> void:
	Sfx.play("left", 0.0, -9.0)
	var guest := link != null and not link.hosting
	drop_link()
	if overlay != null: close_pause()
	if guest and why in ["lost", "nobody", "room_silent", "no_room", "net_off"] and (playing or recall > 0):
		# The host keeps the seat, so it is worth trying for a while.
		if recall == 0: recall = Time.get_ticks_msec() + RECALL
		if Time.get_ticks_msec() < recall:
			show_net()
			# Epic does not like to be asked too often.
			await get_tree().create_timer(1.5 if Online.read_code(calling) == "" else 4.0).timeout
			if recall > 0 and link == null: call_back(calling)
			return
	recall = 0
	playing = false
	# Nobody keeps a seat there any more.
	if guest and why in ["busy", "left"]: forget_seat()
	troubles = "wall" if why == "nobody" and walled else why
	show_net()

func call_back(address: String) -> void:
	if recall == 0: recall = Time.get_ticks_msec() + RECALL
	while swapping: await get_tree().process_frame
	if recall == 0 or link != null or not is_instance_valid(scene) or not scene is NetScreen: return
	connect_link()
	calling = address
	scene.returning = true
	if link.join(address): scene.link = link
	else:
		recall = 0
		cut_off("address_bad")

## Friends sit right after the host; the host may fill whatever is left. Says who owns which seat.
func seat_friends(drivers: Array, most: int) -> Array:
	var owners := []
	var ids := link.guests().map(func(g): return g.id)
	ids.sort()
	while drivers.size() < most: drivers.append(-2)
	drivers.resize(most)
	for who in most:
		var friend: bool = who > 0 and who <= ids.size()
		owners.append(ids[who - 1] if friend else 0)
		if who == 0 or friend: drivers[who] = -1
		elif drivers[who] == -1: drivers[who] = 1 if who < 2 else -2      # nobody shares a computer here
	return owners

func reseat() -> void:
	if link == null or not is_instance_valid(scene) or not scene is CrewScreen: return
	var before: Array = scene.owners.duplicate()
	scene.owners = seat_friends(scene.drivers, scene.crews.size())
	for who in mini(before.size(), scene.owners.size()):
		if before[who] != scene.owners[who]:
			scene.crews[who] = CrewScreen.plain(scene.crews[who]) if scene.owners[who] > 0 else earned_crew(scene.crews[who], true)
	lay_table()

## Shows the friends what the table looks like; a guest only says what its own crew is.
func lay_table() -> void:
	if link == null or not is_instance_valid(scene) or not scene is CrewScreen: return
	var page: CrewScreen = scene
	if link.hosting: link.tell({"t": "table", "card": card, "biome": page.biome, "crews": page.crews, "drivers": page.drivers, "owners": page.owners, "flags": page.flags, "tones": page.tones})
	elif page.owners.has(link.me): link.tell({"t": "crew", "crew": page.crews[page.owners.find(link.me)], "flag": page.flags[page.owners.find(link.me)], "tone": page.tones[page.owners.find(link.me)]})

func hear(from: int, message: Dictionary) -> void:
	if link == null: return
	if message.t == "say":
		chat.hear(from, message)
		return
	if message.t == "clock":
		if battle_view == null or not Link.fair_clock(message): return
		if link.hosting:
			# Only whoever is on turn can say how much is left.
			if message.turn != battle_view.turn_number() or message.left > battle_view.limit or battle_view.owners[battle_view.battle.side] != from: return
			if Time.get_ticks_msec() - battle_view.clock_heard_at < 500: return
			battle_view.clock_heard_at = Time.get_ticks_msec()
			link.tell({"t": "clock", "turn": message.turn, "left": message.left}, from)
		battle_view.heard_clock = message
		return
	if link.hosting:
		if message.t != "crew" or not is_instance_valid(scene) or not scene is CrewScreen: return
		var who: int = scene.owners.find(from)
		if who < 0 or not Link.fair_crew(message.get("crew"), scene.mode): return
		if scene.crews[who].size() != message.crew.size():
			scene.spots.clear()
			scene.hot = -1
			scene.traded.clear()
			pad.reset_focus()
		scene.crews[who] = message.crew
		for pair in [[scene.flags, message.get("flag")], [scene.tones, message.get("tone")]]:
			if Link.whole(pair[1], 0, 3) and pair[1] != pair[0][who] and scene.vacant(pair[0], pair[1], who, from): scene.give(pair[0], who, pair[1])
		lay_table()
		return
	match message.t:
		"lobby":
			playing = false
			if not is_instance_valid(scene) or not scene is NetScreen: show_net()
		"table":
			playing = false
			if Link.fair_table(message): see_table(message)
		"state": if Link.fair_state(message): see_state(message)
		"seats":
			seating = message
			sit_down()
		"start": if Link.fair_start(message): play_together(message)

func see_table(message: Dictionary) -> void:
	var fill := func(page: CrewScreen):
		var reshaped: bool = page.crews.map(func(c): return c.size()) != message.crews.map(func(c): return c.size())
		page.crews = message.crews
		page.drivers = message.drivers
		page.owners = message.owners
		page.biome = message.biome
		page.flags = message.flags.duplicate()
		page.tones = message.tones.duplicate()
		var mine: int = page.owners.find(page.me)
		if mine >= 0 and earned_crew(page.crews[mine], true) != page.crews[mine]:
			page.crews[mine] = earned_crew(page.crews[mine], true)
			reshaped = true
			lay_table.call_deferred()
		if reshaped:
			page.spots.clear()
			page.hot = -1
			page.traded.clear()
			pad.reset_focus()
	card = message.card
	while swapping:
		await get_tree().process_frame
		if link == null: return
	if is_instance_valid(scene) and scene is CrewScreen and scene.mode == Defs.CARDS[card]:
		fill.call(scene)
		return
	Sfx.tune("music_menu")
	swap_scene(func():
		var page := CrewScreen.new()
		page.mode = Defs.CARDS[message.card]
		page.giant_allowed = giant_available(true)
		page.scampi_allowed = scampi_available()
		page.me = link.me if link != null else 1
		fill.call(page)
		page.back.connect(leave_friends)
		page.changed.connect(lay_table)
		return screen(page))

func start_together(setup: Dictionary) -> void:
	var drivers := [-1, -1]
	var owners := [0, 0]
	var flags: Array = settings.flags.duplicate()
	var tones: Array = settings.tones.duplicate()
	if Defs.GAMES[game].all:
		var who := range(seats[0].size()).filter(func(w): return seats[0][w] > -2)
		drivers = who.map(func(w): return seats[0][w])
		owners = who.map(func(w): return seats[1][w])
		flags = seated(seats[2], who)
		tones = seated(seats[3], who)
		# Whoever left since then is played by the computer.
		for k in owners.size():
			if owners[k] > 0 and link.guests().all(func(g): return g.id != owners[k]):
				owners[k] = 0
				drivers[k] = 1
	else: owners = seat_friends(drivers, 2)
	homes = owners.duplicate()
	if Defs.GAMES[game].all: homes = range(seats[0].size()).filter(func(w): return seats[0][w] > -2).map(func(w): return seats[1][w])
	elif homes[1] == 0 and not link.tickets.is_empty(): homes[1] = link.tickets.keys().min()
	parted.clear()
	var message := {"t": "start", "card": card, "setup": setup, "scenery": randi_range(1, 999999), "drivers": drivers, "owners": owners, "flags": flags, "tones": tones, "clock": Link.CLOCKS[settings.clock]}
	link.open = false
	link.tell(message)
	play_together(message)

func play_together(message: Dictionary) -> void:
	mission = ""
	card = message.card
	game = mini(card, 2)
	seating = {}
	share_board(LevelGen.make(message.setup), message)

## The same board for everybody; `past` is what may still be taken back this turn.
func share_board(battle: Battle, message: Dictionary, past: Array[Battle] = []) -> void:
	playing = true
	if battle_view != null: battle_view.link = null
	link.inbox.clear()
	if overlay != null: close_pause()
	Sfx.tune("music_" + battle.biome, -6.0)
	worn = [message.flags, message.tones]
	swap_scene(func():
		Ui.wear(worn[0], worn[1])
		var view := open_board(battle, message.drivers, message.scenery, message.owners, message.get("kept", {}))
		view.history = past
		view.limit = message.clock
		if link != null and link.hosting:
			for team in message.get("missing", {}): view.missing[team] = 0
			view.changed.connect(keep_table)
			view.impatient.connect(take_over)
		elif not seating.is_empty(): sit_down()
		view.finished.connect(show_result)
		view.broken.connect(func():
			if link != null and link.hosting: link.tell({"t": "no", "why": "fault"})
			cut_off("fault"))
		return view, battle.biome)

func friend_left(who: int, meant: bool) -> void:
	Sfx.play("left", 0.0, -9.0)
	if meant: parted.append(who)
	if is_instance_valid(scene) and scene is CrewScreen: reseat.call_deferred()

## The host looks after empty seats: waits for whoever was cut off, then lets the computer play.
func mind_seats() -> void:
	var view := battle_view
	var news := false
	for team in view.owners.size():
		var who: int = view.owners[team]
		if who == 0: continue
		if link.guests().any(func(g): return g.id == who):
			if view.missing.erase(team):
				view.hud.banner(Words.NET.back, Ui.SIDES[team], 1.8)
				news = true
		# First comes everything they still managed to do; the others have it already.
		elif link.inbox.any(func(one): return one.from == who): continue
		elif who in parted: take_over(team)
		elif not view.missing.has(team):
			view.missing[team] = Time.get_ticks_msec() + WAIT
			view.hud.banner(Words.NET.dropped, Ui.SIDES[team], 1.8)
			news = true
		elif view.missing[team] > 0 and Time.get_ticks_msec() >= view.missing[team]: take_over(team)
	if news: tell_seats()

func take_over(team: int) -> void:
	battle_view.owners[team] = 0
	battle_view.brains[team] = 1
	battle_view.missing.erase(team)
	battle_view.hud.banner(Words.NET.gone, Ui.SIDES[team], 1.8)
	tell_seats()

## Who plays for whom, with seconds instead of the clock of this computer.
func seats_now() -> Dictionary:
	var left := {}
	for team in battle_view.missing: left[team] = 0 if battle_view.missing[team] == 0 else clampi(ceili((battle_view.missing[team] - Time.get_ticks_msec()) * 0.001), 1, 3600)
	return {"t": "seats", "drivers": battle_view.brains.duplicate(), "owners": battle_view.owners.duplicate(), "missing": left}

func tell_seats() -> void:
	link.tell(seats_now())
	keep_table()

## A friend is back and gets the whole board, and the claw from the computer if it stood in.
func friend_back(who: int) -> void:
	parted.erase(who)
	while swapping:
		await get_tree().process_frame
		if link == null: return
	var message := {"t": "state", "card": card, "scenery": scenery, "flags": worn[0], "tones": worn[1], "clock": Link.CLOCKS[settings.clock]}
	if battle_view != null:
		for team in mini(homes.size(), battle_view.owners.size()):
			if homes[team] != who or battle_view.owners[team] == who: continue
			battle_view.owners[team] = who
			battle_view.brains[team] = -1
			battle_view.missing[team] = 0
		message.merge(seats_now().merged({"board": Link.wrap(battle_view.latest())}, true))
		message.missing = message.missing.duplicate()
		for team in message.owners.size(): if message.owners[team] == who: message.missing.erase(team)
	elif is_instance_valid(scene) and scene is DuelScreen:
		var none := range(scene.battle.teams).map(func(_t): return 0)
		message.merge({"drivers": none, "owners": none, "missing": {}, "board": Link.wrap([scene.battle])})
	else: return      # the table is open again and they came like anybody else
	for guest in link.guests(): if guest.id == who: link.send(guest, message)

## A guest comes back into the middle of a match.
func see_state(message: Dictionary) -> void:
	var boards := Link.unwrap(message.board)
	if boards.is_empty() or not Link.fair_seats(message, boards.back().teams):
		cut_off("fault")
		return
	mission = ""
	card = message.card
	game = mini(card, 2)
	var now: Battle = boards.pop_back()
	seating = message
	if now.winner < 0:
		share_board(now, message, boards)
		return
	playing = true
	worn = [message.flags, message.tones]
	if battle_view != null: battle_view.link = null
	show_result(now)

## A guest hears who is missing and who is back.
func sit_down() -> void:
	if battle_view == null or link == null or not Link.fair_seats(seating, battle_view.owners.size()): return
	var before := battle_view.missing
	battle_view.missing = {}
	for team in seating.missing: battle_view.missing[team] = 0 if seating.missing[team] == 0 else Time.get_ticks_msec() + seating.missing[team] * 1000
	for team in seating.owners.size():
		var line := ""
		if battle_view.missing.has(team): line = "" if before.has(team) else "dropped"
		elif seating.drivers[team] >= 0 and battle_view.brains[team] < 0: line = "gone"
		elif before.has(team) or (seating.drivers[team] < 0 and battle_view.brains[team] >= 0): line = "back"
		if line != "": battle_view.hud.banner(Words.NET[line], Ui.SIDES[team], 1.8)
	battle_view.owners = seating.owners.duplicate()
	battle_view.brains = seating.drivers.duplicate()

## The host's copy on the disk, in case it is the host who drops out.
func keep_table() -> void:
	if link == null or battle_view == null or battle_view.battle.winner >= 0 and battle_view.over: return
	Saved.write(Saved.TABLE, battle_view.battle, {"drivers": battle_view.brains, "owners": battle_view.owners, "homes": homes, "tickets": link.tickets, "room": link.room.code if link.room != null else "", "scenery": scenery, "card": card, "first": first, "biome": biome,
		"seats": seats, "crews": crews.get(Defs.CARDS[card], []), "worn": worn, "feats": watch.pack()})

## The host opens a match again after it went away; the friends find their seats by their tickets.
func reopen_table() -> void:
	var kept := Saved.read(Saved.TABLE)
	connect_link()
	var code := Online.read_code(str(kept.get("room", "")))      # the friends keep calling the code they know
	if kept.is_empty() or not (link.host() if code == "" else link.host_far(code)):
		drop_link()
		if is_instance_valid(scene) and scene is NetScreen: scene.trouble = "port" if code == "" else "epic"
		return
	link.open = false
	link.tickets = kept.tickets
	mission = ""
	card = kept.card
	game = mini(card, 2)
	first = kept.first
	biome = kept.biome
	seats = kept.seats
	homes = kept.homes
	parted.clear()
	if not kept.crews.is_empty(): crews[Defs.CARDS[card]] = kept.crews
	var missing := {}
	for team in kept.owners.size(): if kept.owners[team] > 0: missing[team] = 0
	worn = kept.worn
	if kept.battle.winner >= 0:
		playing = true
		show_result(kept.battle)
	else: share_board(kept.battle, {"drivers": kept.drivers, "owners": kept.owners, "scenery": kept.scenery, "flags": worn[0], "tones": worn[1], "missing": missing, "clock": Link.CLOCKS[settings.clock], "kept": kept})

# --- the campaign ------------------------------------------------------------------------

func open_campaign() -> void:
	campaign = Campaign.restore()
	tell("prologue", Story.PROLOGUE, show_campaign)

## A conversation, and what comes after it. Whatever was told once is not told again.
func tell(label: String, lines: Array, then: Callable) -> void:
	if label in campaign.heard:
		then.call()
		return
	campaign.heard.append(label)
	campaign.save()
	swap_scene(func():
		var story := StoryScreen.new()
		story.lines = lines
		story.done.connect(then)
		return screen(story))

func show_campaign() -> void:
	Sfx.tune("music_menu")
	if not campaign.offer.is_empty(): ask_perk()
	elif campaign.crossroads: ask_ending()
	else:
		swap_scene(func():
			var map := CampaignScreen.new()
			map.campaign = campaign
			map.running = running(campaign)
			map.resume.connect(resume_mission)
			map.back.connect(show_menu)
			map.again.connect(func():
				var level := campaign.level
				campaign = Campaign.new()
				campaign.level = level
				campaign.save()
				Saved.drop(Saved.MISSION)
				tell("prologue", Story.PROLOGUE, show_campaign))
			map.go.connect(func(id: String): tell(id, Story.TALES[id][0], show_mission.bind(id)))
			return screen(map))

func ask_perk() -> void:
	swap_scene(func():
		var ask := ChoiceScreen.new()
		ask.title = Story.UI.perk
		for perk in campaign.offer: ask.options.append({"title": Story.PERKS[perk][0], "about": Story.PERKS[perk][1], "icon": Story.PERK_ICONS[perk]})
		ask.chosen.connect(func(index: int):
			campaign.choose(campaign.offer[index])
			campaign.save()
			show_campaign())
		return screen(ask))

func ask_ending() -> void:
	swap_scene(func():
		var ask := ChoiceScreen.new()
		ask.title = Story.UI.last
		for one in Story.CROSSROADS: ask.options.append({"title": one[0], "about": one[1], "who": one[2]})
		ask.chosen.connect(func(index: int):
			campaign.decide(index == 0)
			campaign.save()
			if index == 0: tell("peace", Story.ENDINGS.peace, show_campaign)
			else: show_campaign())
		return screen(ask))

func show_mission(id: String) -> void:
	mission = id
	randomize()
	var setup := campaign.setup(id, randi_range(1, 999999))
	board_mission(LevelGen.make(setup), campaign.level, randi_range(1, 999999))

func board_mission(battle: Battle, level: int, around: int, kept := {}) -> void:
	Sfx.tune("music_boss" if mission in ["boss", "self", "lawyer"] else "music_" + battle.biome, -6.0)
	swap_scene(func():
		var view := open_board(battle, [-1, level], around, [], kept)
		# Who went and with what: on the map the crew may be changed meanwhile.
		var fit := campaign.fit.duplicate(true)
		view.changed.connect(func(): Saved.write(Saved.MISSION, view.battle, {"drivers": view.brains, "scenery": scenery, "mission": mission, "fit": fit, "feats": watch.pack()}))
		view.finished.connect(close_mission)
		return view, battle.biome)

## Which mission of this campaign waits half done, or "".
func running(of: Campaign) -> String:
	var id: String = Saved.read(Saved.MISSION).get("mission", "")
	return id if id in of.open() else ""

func resume_mission() -> void:
	var kept := Saved.read(Saved.MISSION)
	if kept.is_empty() or kept.mission not in campaign.open():
		show_campaign()
		return
	mission = kept.mission
	campaign.fit = kept.fit
	campaign.tidy(false)
	if kept.battle.winner >= 0: close_mission(kept.battle)
	else: board_mission(kept.battle, kept.drivers[1], kept.scenery, kept)

func close_mission(battle: Battle) -> void:
	var id := mission
	var recruited := false
	# A draw is no answer to a claim.
	if battle.winner == 0:
		var before := campaign.roster.size()
		campaign.win(id, battle)
		if id == "boss" and not settings.giant_unlocked:
			settings.giant_unlocked = true
			recruited = true
		if recruited or campaign.roster.size() > before: Sfx.play("unlock", 0.0, -5.0)
	else: campaign.lose(id)
	campaign.save()
	if recruited: Store.write(SETTINGS, settings)
	Saved.drop(Saved.MISSION)
	Sfx.tune("music_menu")
	swap_scene(func():
		var result := DuelScreen.new()
		result.battle = battle
		result.mission = true
		result.recruit_unlocked = recruited
		result.done.connect(show_campaign)
		result.again.connect(func():
			if battle.winner != 0: show_mission(id)
			elif campaign.ended == "screw": tell(id + "+", Story.TALES[id][1] + Story.ENDINGS.screw, show_campaign)
			else: tell(id + "+", Story.TALES[id][1], show_campaign))
		return screen(result))

func show_pause(menu := false) -> void:
	if overlay != null or swapping: return
	pad.reset_focus()
	if battle_view != null:
		battle_view.paused = true
		battle_view.hud.visible = false
	var pause := PauseScreen.new()
	pause.app = self
	pause.in_menu = menu
	pause.drill = battle_view != null and battle_view.drill >= 0
	if link != null: pause.shared = "host" if link.hosting else "guest"
	pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(pause)
	layer.move_child(pause, 0)
	overlay = pause
	pause.closed.connect(close_pause)
	pause.picture.connect(show_graphics)
	pause.gamepad.connect(show_gamepad)
	# Every caption is made with its screen, so both come anew.
	pause.speak.connect(func(language: String):
		settings.language = language
		speak()
		apply_settings()
		close_pause()
		show_menu()
		await swapped
		while swapping: await get_tree().process_frame
		show_pause(true))
	pause.leave.connect(func():
		var drill := battle_view != null and battle_view.drill >= 0
		give_up()
		if drill: show_drills()
		else: show_campaign() if mission != "" else (show_menu() if link == null else leave_friends()))

## Graphics open over the pause; the scene shows through.
func show_graphics() -> void:
	if overlay == null or graphics != null: return
	pad.reset_focus()
	# The system may have changed the window behind our back.
	if Picture.full(get_window()) != (Picture.now.window > 0): Picture.now.window = 2 if Picture.full(get_window()) else 0
	overlay.visible = false
	graphics = PictureScreen.new()
	graphics.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(graphics)
	layer.move_child(graphics, 0)
	graphics.changed.connect(change_picture)
	graphics.closed.connect(close_graphics)

func show_gamepad() -> void:
	if overlay == null or graphics != null: return
	pad.reset_focus()
	overlay.visible = false
	graphics = PadScreen.new()
	graphics.app = self
	graphics.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(graphics)
	layer.move_child(graphics, 0)
	graphics.closed.connect(close_graphics)

func show_firewall() -> void:
	if graphics != null or swapping or not scene is NetScreen: return
	pad.reset_focus()
	graphics = preload("res://game/ui/firewall_screen.gd").new()
	graphics.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(graphics)
	layer.move_child(graphics, 0)
	graphics.closed.connect(close_graphics)

func close_graphics() -> void:
	if graphics != null:
		pad.reset_focus()
		graphics.queue_free()
	graphics = null
	if overlay != null: overlay.visible = true

func change_picture() -> void:
	slow = 1.0 / 60.0
	settle = 0
	Picture.apply(get_window())
	apply_settings()

## F11 and Alt+Enter: the whole screen and back; the game remembers it.
func toggle_full() -> void:
	Picture.now.window = 0 if Picture.full(get_window()) else 2
	change_picture()
	if graphics is PictureScreen: graphics.name_all()

## Out of a match that is not over. It stays paused, so that it cannot end while the curtain falls.
func give_up() -> void:
	close_pause()
	if battle_view != null: battle_view.paused = true

func close_pause() -> void:
	close_graphics()
	if overlay == null: return
	pad.reset_focus()
	overlay.queue_free()
	overlay = null
	if battle_view != null:
		battle_view.paused = false
		battle_view.hud.visible = true

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo(): return
	if event.physical_keycode == KEY_F11 or (event.physical_keycode == KEY_ENTER and event.alt_pressed):
		# Otherwise the same Enter would also end the turn.
		get_viewport().set_input_as_handled()
		toggle_full()
	elif event.physical_keycode == KEY_ESCAPE:
		if not step_out() and battle_view != null and not battle_view.over and not battle_view.cancel(): show_pause()
	elif graphics != null:
		if graphics is SeaPage: graphics.press(event.physical_keycode)
		return
	elif chat.open: return      # Enter belongs to the message, not to the page under it
	elif event.physical_keycode == KEY_T and chat.ready_to_talk() and overlay == null and not swapping:
		get_viewport().set_input_as_handled()
		chat.toggle()
	elif overlay == null and not swapping and is_instance_valid(scene) and scene is SeaPage: scene.press(event.physical_keycode)

## One page back; false when there is only a match.
func step_out() -> bool:
	if graphics != null: close_graphics()
	elif chat.open: chat.shut()
	elif overlay != null: close_pause()
	elif swapping or not is_instance_valid(scene) or not scene is SeaPage: return false
	else: scene.press(KEY_ESCAPE)
	return true
