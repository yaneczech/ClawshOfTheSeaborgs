extends SceneTree
## The campaign without pictures: its rules, and how often the normal computer in the player's place gets through each mission.
## GAMES=20 FROM=0 [ONLY=gate,boss] [MIND=1 LEVEL=1] Godot --headless --path . -s res://game/tests/campaign_test.gd
var bad := 0
var count := 0
func expect(ok: bool, what: String) -> void:
	count += 1
	if ok: return
	bad += 1
	print("FAIL  ", what)
func env(label: String, usual: int) -> int: return int(OS.get_environment(label)) if OS.has_environment(label) else usual
func _initialize() -> void:
	OS.set_environment("SEABORGS_TEST", "1")
	var only := OS.get_environment("ONLY").split(",", false)
	if only.is_empty() or "rules" in only: rules(); travel()
	for id in Campaign.MISSIONS: if only.is_empty() or id in only: rate(id)
	print("%d checks, %d wrong" % [count, bad])
	print("CAMPAIGN PASS" if bad == 0 else "CAMPAIGN FAILED")
	quit(1 if bad else 0)

func rules() -> void:
	for id in Campaign.MISSIONS:
		expect(Story.MISSIONS.has(id) and Story.TALES.has(id) and Story.goal(id) != "", "%s has its words" % id)
		for part in Story.TALES[id]: for line in part: expect(Story.PEOPLE.has(line[0]), "%s speaks in %s" % [line[0], id])
		for next in Campaign.MISSIONS[id].next: expect(Campaign.MISSIONS[next].at.y == Campaign.MISSIONS[id].at.y + 1, "%s leads one floor down" % id)
	for perk in Defs.PERKS: expect(Story.PERKS.has(perk), "%s has its words" % perk)
	DirAccess.remove_absolute(Campaign.SAVE)
	expect(not Campaign.exists(), "no campaign at first")
	var c := Campaign.new()
	expect(c.open() == ["gate"] and c.fit[0].kind == "crab" and c.fit[2].kind == "", "it starts at the gate with two")
	expect(c.fit[0].claw == "saw" and c.fit[0].back == "battery" and c.fit[1].back == "weight", "and with everything on: %s" % [c.fit])
	c.turn_part(0, "claw"); expect(c.fit[0].claw == "" and c.stock() == {"saw": 1}, "a module goes to the shelf")
	c.turn_part(1, "claw"); expect(c.fit[1].claw == "saw" and c.stock().is_empty(), "and onto somebody else")
	c.turn_kind(0, 1); expect(c.fit[0].kind == "shrimp" and c.fit[1].kind == "crab", "two change places")
	# A victory by hand: one falls, one tears something off.
	var b := LevelGen.make(c.setup("gate", 3))
	expect(b.team(0).size() == 2 and b.team(1).size() == 2 and b.chargers(1).is_empty(), "two against two")
	var mine := b.team(0); var foes := b.team(1)
	mine[0].belt.append(b.add_module("rocket"))
	b.side = 1; b.knock_out(mine[1], 0); b.side = 0
	for foe in foes: b.knock_out(foe, 0)
	expect(b.winner == 0, "the gate is open")
	var there: int = b.loose.size() + 2
	c.win("gate", b)
	expect(c.garage.size() == there and "rocket" in c.garage, "worn, pocketed and lying things are ours: %s" % [c.garage])
	expect("lobster" in c.roster and c.fit[2].kind == "lobster" and c.open() == ["depot", "mail"], "somebody joins and the way forks")
	c.save()
	var again := Campaign.restore()
	expect(again.done == c.done and again.garage == c.garage and again.fit == c.fit and again.level == c.level, "it can be saved")
	var file := FileAccess.open(Campaign.SAVE, FileAccess.WRITE); file.store_string('{"done": ["nic"], "level": 7}'); file.close()
	expect(Campaign.restore().done.is_empty(), "a damaged file starts again")
	c.done.append("depot"); c.done.append("queue"); c.roster.erase("crayfish"); c.save()
	expect("crayfish" in Campaign.restore().roster, "whoever joins since a newer version is there after an old campaign too")
	c.done = c.done.slice(0, 1); c.fit[1].kind = c.fit[0].kind; c.save()
	expect(Campaign.restore().done.is_empty(), "nobody goes twice")
	c.fit[1].kind = "shrimp" if c.fit[0].kind != "shrimp" else "crab"
	DirAccess.remove_absolute(Campaign.SAVE)
	c.lose("depot"); c.lose("depot"); c.lose("depot")
	expect(c.setup("depot", 1).crews[0][0].hp == Defs.BORGS[c.fit[0].kind].hp + 2, "whoever keeps losing gets a discount")
	c = Campaign.new(); c.reach("self", 1)
	var plan := c.setup("self", 1)
	expect(plan.crews[1].size() == 3 and plan.crews[1][0].kind == plan.crews[0][0].kind and plan.crews[1][0].spares == plan.crews[0][0].spares, "at the end wait our own copies")

## All the way down on both roads, with victories handed out.
func travel() -> void:
	for road in 2:
		var c := Campaign.new()
		var steps := 0
		while not c.open().is_empty() and steps < 20:
			var id: String = c.open()[mini(road, c.open().size() - 1)]
			var b := LevelGen.make(c.setup(id, 40 + steps))
			for foe in b.team(1): b.knock_out(foe, 0)
			b.winner = 0
			c.win(id, b)
			expect(c.garage.size() >= Campaign.LEAST and c.garage.size() <= Campaign.MOST, "never without anything, never too much")
			if not c.offer.is_empty():
				expect(c.offer.size() == 3, "three to choose from")
				c.choose(c.offer[road])
			if c.crossroads:
				expect(c.open().is_empty(), "first the question")
				c.decide(road == 0)
			for one in c.fit: for slot in ["claw", "back"]: expect(one[slot] == "" or Defs.MODULES[one[slot]].slot == slot, "%s is worn where it belongs" % one[slot])
			c.save(); c = Campaign.restore()
			steps += 1
		expect(c.ended == ["peace", "screw"][road] and steps == 8 + road and c.roster.size() == Defs.BORGS.size(), "road %d ends: %s after %d" % [road, c.ended, steps])
	DirAccess.remove_absolute(Campaign.SAVE)

func rate(id: String) -> void:
	var games := env("GAMES", 8); var from := env("FROM", 0)
	var won := 0; var rounds := 0; var kept := 0
	for number in range(from, from + games):
		var c := Campaign.new(); c.level = env("LEVEL", 1)
		var b := LevelGen.make(c.trial(id, 70 + number))
		var rng := RandomNumberGenerator.new(); rng.seed = number
		var acts := 0
		while b.winner < 0 and acts < 900:
			var plan := Brain.decide(b, rng, env("MIND", 1) if b.side == 0 else env("LEVEL", 1))
			if not Brain.obey(b, plan): expect(false, "%s: legal %s" % [id, plan]); break
			b.log.clear()
			acts += 1
		expect(b.winner >= 0, "%s %d ends" % [id, number])
		rounds += b.round_no
		if b.winner == 0:
			won += 1
			var had := c.garage.size()
			c.win(id, b)
			kept += c.garage.size() - had
	print("RATE %-8s won %d of %d, %.1f rounds, %+.1f modules per win" % [id, won, games, rounds / float(games), kept / maxf(1, won)])
