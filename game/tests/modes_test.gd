extends SceneTree
## The other ways to play: their rules one by one, then whole matches between computers of every level.
## GAMES=20 FROM=0 [ONLY=duel,last3,last4,score,hill,levels] Godot --headless --path . -s res://game/tests/modes_test.gd
var bad := 0
var count := 0

func expect(ok: bool, what: String) -> void:
	count += 1
	if ok: return
	bad += 1
	print("FAIL  ", what)

func same(got: Variant, want: Variant, what: String) -> void: expect(got == want, "%s: got %s, want %s" % [what, got, want])
func c(x: int, y: int) -> Vector2i: return Vector2i(x, y)
func types(b: Battle) -> Array: return b.log.map(func(e): return e.type)

func _initialize() -> void:
	var only := OS.get_environment("ONLY").split(",", false)
	if only.is_empty() or "rules" in only: rules()
	for label in ["duel", "last3", "last4", "score", "hill"]:
		if only.is_empty() or label in only: matches(label)
	if "levels" in only: levels()
	print("%d checks, %d wrong" % [count, bad])
	print("MODES PASS" if bad == 0 else "MODES FAILED")
	quit(1 if bad else 0)

## An empty floor with one lonely crab per team, unless the test wants more.
func board(teams := 2, goal := "crew") -> Battle:
	var b := Battle.new()
	b.cells = LevelGen.plain()
	b.teams = teams
	b.goal = goal
	b.game = 2
	b.score = []; b.tears = []; b.perks = []
	for who in teams:
		b.score.append(0); b.tears.append(0); b.perks.append([])
		b.add_unit("crab", who, Hex.DIRS[LevelGen.CORNERS[teams][who]] * 4)
	return b

func go(b: Battle) -> void:
	b.start()
	b.crate = {}
	for unit in b.team(0): unit.steps = 3
	b.take_log()

func rules() -> void:
	# Turns with more players.
	var b := board(3)
	go(b)
	b.end_turn(); same([b.side, b.round_no], [1, 1], "the second player follows")
	b.end_turn(); same([b.side, b.round_no], [2, 1], "then the third")
	b.end_turn(); same([b.side, b.round_no], [0, 2], "then a new round")
	b.knock_out(b.team(1)[0], 0)
	same(b.winner, -1, "two of three go on")
	b.end_turn(); same(b.side, 2, "whoever is out is skipped")
	b.end_turn(); same([b.side, b.round_no], [0, 3], "and the round still ends")
	b.knock_out(b.team(0)[0], 0)
	same(b.winner, 2, "the last one standing wins")
	b = board(4); b.first = 2
	go(b)
	b.knock_out(b.team(2)[0], 0)
	b.end_turn(); b.end_turn(); same(b.round_no, 1, "a round lasts until everybody played")
	b.end_turn(); b.end_turn(); expect(b.round_no == 2 and b.side == 3, "even without the one who started it")
	# Two attacks and a pocket.
	b = board()
	var a := b.add_unit("lobster", 0, c(0, 0), "saw")
	var foe := b.add_unit("lobster", 1, c(1, 0), "saw")
	a.strikes = 2
	foe.belt.append(b.add_module("harpoon"))
	go(b)
	b.do_attack(a, "claw", foe.pos)
	expect(not a.acted and a.steps == 3 and a.points() == 4, "after the first of two attacks everything else is still there")
	expect(not b.can_attack(a, "claw") and b.can_attack(a, "base"), "but not the same weapon again")
	b.do_attack(a, "base", foe.pos)
	expect(a.acted and a.steps == 0, "the second attack ends the turn")
	b.end_turn()
	same(b.kind_of(foe.claw), "harpoon", "a spare from the pocket fills the empty slot")
	expect(foe.belt.is_empty() and "refit" in types(b), "and is no longer in the pocket")
	expect(not a.braced, "whoever attacked once is not braced")
	foe.belt.append(b.add_module("weight"))
	b.knock_out(foe, 0)
	same(b.loose.size(), 3, "everything falls out, the pocket too")
	# Points.
	b = board(2, "score"); b.target = 3
	a = b.add_unit("lobster", 0, c(0, 0))
	foe = b.add_unit("lobster", 1, c(1, 0), "saw")
	go(b)
	b.do_attack(a, "base", foe.pos)
	same(b.score, [1, 0], "a torn module is a point")
	a.acted = false; a.used.clear(); foe.hp = 1
	b.do_attack(a, "base", foe.pos)
	expect(b.score == [3, 0] and b.winner == 0, "a knock-out two, and enough points win")
	# The hill.
	b = board(2, "hill"); b.target = 2; b.hill.assign([c(0, 0), c(1, 0)])
	a = b.add_unit("lobster", 0, c(0, 0))
	go(b)
	b.end_turn(); same(b.score, [0, 0], "the hill counts at the end of the round")
	b.end_turn(); same(b.score, [1, 0], "for whoever holds it")
	foe = b.add_unit("lobster", 1, c(1, 0))
	b.end_turn(); b.end_turn(); same(b.score, [1, 0], "but not when both are there")
	b.knock_out(foe, 0); b.end_turn(); b.end_turn(); same(b.winner, 0, "enough points win")
	# Boiling water.
	b = board(); b.boil_from = 2
	a = b.add_unit("lobster", 0, c(0, 0))
	go(b)
	b.end_turn(); b.end_turn(); same(b.boil, 3, "the edge starts to boil")
	same(b.team(0)[0].hp, 5, "there is a round to leave")
	b.end_turn(); b.end_turn(); same(b.team(0)[0].hp, 3, "whoever stays gets burnt")
	same(a.hp, 5, "the middle is fine")
	b.end_turn(); b.end_turn(); same(b.boil, 2, "and it comes closer")
	expect(b.team(0).size() == 2 and b.team(0)[0].hp == 1, "every round hurts")
	b.end_turn(); b.end_turn(); same(b.winner, 0, "the sea can end a match")
	# Goals of the missions.
	b = board(2, "reach"); b.exits.assign([c(2, 0)])
	a = b.add_unit("lobster", 0, c(0, 0))
	go(b)
	b.do_move(a, c(2, 0)); same(b.winner, 0, "whoever gets there has won")
	b = board(2, "reach"); b.exits.assign([c(2, 0)]); b.rounds = 1
	a = b.add_unit("lobster", 0, c(1, 0)); b.add_unit("lobster", 1, c(-3, 0))
	b.cells[c(1, 0)].flow = 0
	go(b)
	a.used.append("base")      # whoever did something does not brace
	b.end_turn(); b.end_turn()
	expect(a.pos == c(2, 0) and b.winner == 0, "carried there by the current in the last round counts: %s %d" % [a.pos, b.winner])
	b = board(2, "survive"); b.rounds = 2
	b.waves = [{"round": 2, "team": 1, "at": c(0, 0), "units": [{"kind": "shrimp", "module": "saw", "hp": 2}]}]
	go(b)
	b.knock_out(b.team(1)[0], 0); same(b.winner, -1, "somebody else is still to come")
	b.end_turn()
	expect(b.team(1).size() == 1 and b.team(1)[0].hp == 2 and b.side == 1 or b.side == 0, "and comes")
	while b.winner < 0: b.end_turn()
	same(b.winner, 0, "whoever holds out wins")
	b = board(2, "boss")
	var boss := b.add_unit("lobster", 1, c(1, 0), "saw"); boss.boss = true; boss.max_hp = 9; boss.hp = 9
	a = b.add_unit("shrimp", 0, c(0, 0))
	go(b)
	b.do_attack(a, "base", boss.pos); same(boss.pos, c(1, 0), "nobody moves a boss")
	b.knock_out(boss, 0); same(b.winner, 0, "without its boss a team is beaten")
	# Small advantages.
	b = board(); b.perks = [["spring", "crowbar"], ["grip"]]
	a = b.add_unit("shrimp", 0, c(-2, 0)); foe = b.add_unit("lobster", 1, c(-1, 0), "saw")
	var crab := b.add_unit("crab", 0, c(0, 3)); var other := b.add_unit("lobster", 1, c(1, 3), "saw")
	b.cells[c(-1, 0)].flow = 1
	go(b)
	b.do_attack(a, "base", foe.pos); same(foe.pos, c(2, 0), "springs shove one cell farther")
	b.do_attack(crab, "base", other.pos, 0); same(other.claw, 0, "a crowbar tears off with any blow")
	foe.pos = c(-1, 0); foe.used.append("base"); b.end_turn(); foe.used.append("base"); b.end_turn(); same(foe.pos, c(-1, 0), "whoever has a grip stays in the current")
	b = board(); b.perks = [["coffee", "tape"], []]
	b.start(); same(b.team(0)[0].steps, 3, "coffee adds a step to the first turn")
	b.team(0)[0].hp = 2
	for i in 4: b.end_turn()
	same(b.team(0)[0].hp, 3, "sticky tape mends one life")

func setup_of(label: String, number: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + number
	var mode := label.trim_suffix("3").trim_suffix("4")
	var teams := 3 if label == "last3" else (4 if label == "last4" else 2)
	var plan: Dictionary = Defs.MODES[mode]
	var crews := []
	for who in teams: crews.append(LevelGen.random_crew(rng, plan.crew, plan.get("spares", 0)))
	return {"mode": mode, "seed": 4000 + number, "crews": crews, "biome": Defs.BIOMES.keys()[number % Defs.BIOMES.size()], "first": (number / 4) % teams}

func matches(label: String) -> void:
	var games := int(OS.get_environment("GAMES")) if OS.has_environment("GAMES") else 12
	var from := int(OS.get_environment("FROM"))
	var won := {}; var rounds := 0; var first := 0; var acts_all := 0; var draws := 0; var kinds := {}
	for number in range(from, from + games):
		var setup := setup_of(label, number)
		var b := LevelGen.make(setup)
		var rng := RandomNumberGenerator.new(); rng.seed = number
		var acts := 0
		while b.winner < 0 and acts < 900:
			var plan := Brain.think(b, rng, 1.0)
			var trial := b.clone()
			Brain.obey(trial, plan)
			expect(Brain.obey(b, plan), "%s: legal move %s" % [label, plan])
			expect(trial.checksum() == b.checksum() and trial.log == b.log, "%s: the preview was right" % label)
			expect(sane(b), "%s %d: everything has its place after %s" % [label, number, plan])
			b.log.clear()
			acts += 1
		expect(b.winner >= 0, "%s %d ends" % [label, number])
		rounds += b.round_no; acts_all += acts
		draws += int(b.winner == Battle.DRAW)
		if b.winner == b.first: first += 1
		won[b.winner] = won.get(b.winner, 0) + 1
	print("%s: %d matches, %.1f rounds, %.0f actions, starter wins %d, draws %d, seats %s" % [label, games, rounds / float(games), acts_all / float(games), first, draws, won])

func sane(b: Battle) -> bool:
	var seen := {}
	var spots := {}
	for unit in b.units:
		if not unit.alive: continue
		if spots.has(unit.pos) or b.ground(unit.pos) != "sand": return false
		spots[unit.pos] = true
		for number in [unit.claw, unit.back] + Array(unit.belt):
			if number != 0 and seen.has(number): return false
			seen[number] = true
	for cell in b.loose:
		if b.ground(cell) != "sand" or seen.has(b.loose[cell]): return false
		seen[b.loose[cell]] = true
	return true

## Every level should beat the one below it, and none may keep people waiting.
func levels() -> void:
	var games := int(OS.get_environment("GAMES")) if OS.has_environment("GAMES") else 8
	for pair in [[0, 3], [1, 0], [2, 1]]:
		var won := 0.0; var worst := 0; var sum := 0; var thoughts := 0
		for number in games:
			var rng := RandomNumberGenerator.new(); rng.seed = number + int(OS.get_environment("FROM"))
			var crew := LevelGen.random_crew(rng)
			var b := LevelGen.match_for_two(900 + rng.seed, 2, number % 2, [crew, crew.duplicate(true)], Defs.BIOMES.keys()[number % Defs.BIOMES.size()])
			var strong := (number / 2) % 2
			while b.winner < 0:
				var level: int = pair[0] if b.side == strong else pair[1]
				var from := Time.get_ticks_msec()
				var plan := Brain.decide(b, rng, level)
				var took := Time.get_ticks_msec() - from
				if level == pair[0]: worst = maxi(worst, took); sum += took; thoughts += 1
				if not Brain.obey(b, plan): expect(false, "legal %s" % plan); break
				b.log.clear()
			won += 0.5 if b.winner == Battle.DRAW else float(b.winner == strong)
		print("level %d beats %d: %.1f of %d, thinks %d ms, at worst %d" % [pair[0], pair[1], won, games, sum / maxi(1, thoughts), worst])
