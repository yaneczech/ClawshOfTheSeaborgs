class_name LevelGen
## Symmetric boards: whatever one player has, all the others have too. Same recipe as in sim/sim.cpp.

const STARTS: Array[Vector2i] = [Vector2i(-4, 1), Vector2i(-4, 2), Vector2i(-4, 3)]
const EXTRA: Array[Vector2i] = [Vector2i(-3, 1), Vector2i(-3, 2)]           # for crews of more than three
const CHARGERS: Array[Vector2i] = [Vector2i(-3, -1), Vector2i(-3, 4)]
const CORNERS := {2: [3, 0], 3: [3, 5, 1], 4: [3, 4, 0, 1]}                 # directions where lonely players start

## crews: for both sides three of {"kind", "module"}; empty for the trio of the first games.
static func match_for_two(level_seed: int, game := 1, first := 0, crews := [], biome := "reef") -> Battle:
	return make({"seed": level_seed, "game": game, "first": first, "crews": crews, "biome": biome})

## Any match. Keys: seed, game, mode, first, biome, crews (one list per team; an entry may also have "hp", "spares",
## "strikes" and "boss"), and whatever should differ from the mode: goal, target, rounds, chargers (true, false or a list
## of teams), crates, boil, loot, perks, exits, waves.
static func make(setup: Dictionary) -> Battle:
	var mode: Dictionary = Defs.MODES[setup.get("mode", "match")].duplicate()
	mode.merge(setup, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = setup.seed
	var biome: String = setup.get("biome", "reef")
	var crews: Array = setup.get("crews", [])
	if crews.is_empty(): crews = [usual(Defs.TEAM), usual(Defs.TEAM)]
	var b := Battle.new()
	b.teams = crews.size()
	b.mode = setup.get("mode", "match")
	b.goal = mode.goal
	b.target = mode.get("target", 0)
	b.rounds = mode.get("rounds", Defs.ROUNDS)
	b.crate_every = mode.get("crates", Defs.CRATE_EVERY)
	b.boil_from = mode.get("boil", 0)
	b.score = []
	b.tears = []
	b.perks = []
	b.fury = []
	for who in b.teams:
		b.score.append(0)
		b.tears.append(0)
		b.fury.append(0)
		b.perks.append(setup.get("perks", {}).get(who, []))
	var starts := []
	for who in b.teams: starts.append(places(b.teams, who, crews[who].size()))
	var keep: Array[Vector2i] = [Vector2i.ZERO]
	for list in starts: keep.append_array(list)
	for who in 2: for cell in STARTS + CHARGERS: if b.teams == 2: keep.append(mirror(cell, who))
	if b.goal == "hill":
		for cell in plain():
			if Hex.distance(cell, Vector2i.ZERO) <= Defs.HILL: b.hill.append(cell)
		keep.append_array(b.hill)
	for cell in setup.get("exits", []):
		b.exits.append(cell)
		keep.append_array(orbit(cell, b.teams))      # whatever is built on the other side is built here too
	while true:
		b.cells = floor_plan(rng, biome, b.teams, keep)
		if connected(b.cells, starts[0][0]): break
	b.rng.seed = setup.seed
	b.game = setup.get("game", 2)
	b.fury_full = mode.get("fury", Defs.FURY) if b.rule("bang") else 0
	b.biome = biome
	b.first = setup.get("first", 0)
	var powered = mode.get("chargers", false)
	for who in b.teams:
		for i in crews[who].size():
			var one: Dictionary = crews[who][i]
			var unit := b.add_unit(one.kind, who, starts[who][i], one.get("module", ""))
			unit.skin = one.get("skin", "")
			unit.strikes = Defs.borg(unit.kind).get("strikes", mode.get("strikes", 1))
			unit.max_hp += mode.get("hp", 0)
			b.dress(unit, one)
		if powered is Array and who in powered or powered is bool and powered:
			for cell in CHARGERS: b.add_unit("charger", who, mirror(cell, who))
	# A module for everybody on the line halfway between the teams.
	var near := 1 if b.teams == 2 else 3
	var spots: Array = b.cells.keys().filter(func(c): return b.free_floor(c) and b.cells[c].flow < 0 and absi(c.x) <= near and Hex.distance(c, Vector2i.ZERO) >= 2 and c not in b.exits)
	var spot: Vector2i = spots[rng.randi_range(0, spots.size() - 1)]
	var found: String = "harpoon"
	# The first game explains the harpoon only; later any claw may lie there.
	var claws := Defs.MODULES.keys().filter(func(k): return Defs.slot(k) == "claw" and (b.rule("all") or k in Defs.BASIC))
	if b.rule("crates"): found = claws[rng.randi_range(0, claws.size() - 1)]
	for cell in orbit(spot, b.teams): b.lay(b.add_module(found), cell)
	var fresh := Defs.MODULES.keys().filter(func(k): return k != found and (k != "speaker" or crews[0].size() > 1))
	for i in Defs.BIOMES[biome].loot + mode.get("loot", 0):
		spots = b.cells.keys().filter(func(c): return b.free_floor(c) and b.cells[c].flow < 0 and absi(c.x) <= 1 + near and c != Vector2i.ZERO and c not in b.exits)
		if spots.is_empty(): break
		spot = spots[rng.randi_range(0, spots.size() - 1)]
		found = fresh.pop_at(rng.randi_range(0, fresh.size() - 1)) if b.rule("all") else "battery"
		for cell in orbit(spot, b.teams): b.lay(b.add_module(found), cell)
	b.waves = setup.get("waves", [])
	b.start()
	b.take_log()
	return b

static func places(teams: int, who: int, count: int) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	if teams == 2 and count > 1:
		for cell in STARTS + EXTRA: list.append(mirror(cell, who))
		if count == 2: list.remove_at(1)
		return list
	var corner: Vector2i = Hex.DIRS[CORNERS[teams][who]] * Defs.RADIUS
	if teams == 2: corner = mirror(STARTS[1], who)
	for dir in [-1, 0, 1, 2, 3, 4, 5]:
		var cell := corner if dir < 0 else Hex.neighbor(corner, dir)
		if Hex.distance(cell, Vector2i.ZERO) <= Defs.RADIUS: list.append(cell)
	return list.slice(0, count)

static func usual(kinds: Array) -> Array: return kinds.map(func(k): return {"kind": k, "module": Defs.BORGS[k].module})

## Different animals with different modules; `spares` more of them in the pocket of each.
static func random_crew(rng: RandomNumberGenerator, count := 3, spares := 0) -> Array:
	var kinds := Defs.BORGS.keys()
	var modules := Defs.MODULES.keys().filter(func(k): return k != "speaker" or count > 1)      # it plays for others
	var crew := []
	for i in count: crew.append({"kind": kinds.pop_at(rng.randi_range(0, kinds.size() - 1)), "module": modules.pop_at(rng.randi_range(0, modules.size() - 1))})
	if spares > 0:
		for one in crew:
			one.spares = []
			for i in spares: one.spares.append(modules.pop_at(rng.randi_range(0, modules.size() - 1)))
	return crew

static func mirror(cell: Vector2i, who: int) -> Vector2i: return -cell if who == 1 else cell

## The same place as everybody else sees it: half a turn for two and four players, a third for three.
static func orbit(cell: Vector2i, teams := 2) -> Array[Vector2i]:
	if teams != 3: return [cell, -cell]
	return [cell, Vector2i(-cell.x - cell.y, cell.x), Vector2i(cell.y, -cell.x - cell.y)]

static func plain() -> Dictionary:
	var cells := {}
	var r := Defs.RADIUS
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			if absi(x + y) <= r: cells[Vector2i(x, y)] = {"t": "sand", "flow": -1}
	return cells

static func floor_plan(rng: RandomNumberGenerator, biome := "reef", teams := 2, keep: Array[Vector2i] = []) -> Dictionary:
	var cells := plain()
	var plan: Dictionary = Defs.BIOMES[biome]
	var taken := {}
	for cell in keep: taken[cell] = true
	var open := func(c: Vector2i) -> bool: return cells.has(c) and not taken.has(c) and cells[c].t == "sand" and cells[c].flow < 0 and not cells[c].has("anemone")
	var pick := func() -> Vector2i:
		var choices: Array = cells.keys().filter(open)
		return choices[rng.randi_range(0, choices.size() - 1)]
	var all := func(c: Vector2i, terrain: String):
		for one in orbit(c, teams): cells[one].t = terrain
	for i in plan.rock if teams != 3 else ceili(plan.rock * 0.6): all.call(pick.call(), "rock")
	var hole: Vector2i = pick.call()
	all.call(hole, "abyss")
	var beside := range(6).map(func(d): return Hex.neighbor(hole, d)).filter(open)
	if plan.abyss > 1 and teams != 3 and not beside.is_empty(): all.call(beside[rng.randi_range(0, beside.size() - 1)], "abyss")
	var stream: Vector2i = pick.call()
	var dir := rng.randi_range(0, 5)
	for i in plan.stream:
		if not open.call(stream): break
		var where := orbit(stream, teams)
		for k in where.size(): cells[where[k]].flow = (dir + k * (3 if teams != 3 else 2)) % 6
		stream = Hex.neighbor(stream, dir)
	# A vent beside the place where somebody starts would be a bad joke.
	for i in plan.vent if teams != 3 else 1:
		var spots: Array = cells.keys().filter(func(c): return open.call(c) and range(6).all(func(d): return not (taken.has(Hex.neighbor(c, d)) and Hex.distance(Hex.neighbor(c, d), Vector2i.ZERO) > 2)))
		if spots.is_empty(): break
		var spot: Vector2i = spots[rng.randi_range(0, spots.size() - 1)]
		if plan.vent == 0: break
		all.call(spot, "rock")
		for c in orbit(spot, teams): cells[c].vent = true
	for i in plan.anemone if teams != 3 else ceili(plan.anemone * 0.6):
		var spot: Vector2i = pick.call()
		for c in orbit(spot, teams): cells[c].anemone = true
	if plan.get("hole", false):
		# Far enough from the middle to be a shortcut, not at the very edge where nobody goes, and nothing drifts into it.
		var spots: Array = cells.keys().filter(func(c): return open.call(c) and Hex.distance(c, Vector2i.ZERO) in [2, 3] and range(6).all(func(d): return cells.get(Hex.neighbor(c, d), {"flow": -1}).flow != posmod(d + 3, 6)))
		if not spots.is_empty():
			for c in orbit(spots[rng.randi_range(0, spots.size() - 1)], teams): cells[c].hole = true
	return cells

static func connected(cells: Dictionary, from := STARTS[0]) -> bool:
	var seen := {from: true}
	var open: Array[Vector2i] = [from]
	while not open.is_empty():
		var here: Vector2i = open.pop_back()
		for dir in 6:
			var to := Hex.neighbor(here, dir)
			if cells.has(to) and cells[to].t == "sand" and not seen.has(to):
				seen[to] = true
				open.append(to)
	return cells.keys().all(func(c): return cells[c].t != "sand" or seen.has(c))
