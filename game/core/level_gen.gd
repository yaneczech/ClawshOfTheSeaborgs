class_name LevelGen
## Point-symmetric boards: whatever one player has, the other one has too. Same recipe as in sim/sim.cpp.

const STARTS: Array[Vector2i] = [Vector2i(-4, 1), Vector2i(-4, 2), Vector2i(-4, 3)]
const CHARGERS: Array[Vector2i] = [Vector2i(-3, -1), Vector2i(-3, 4)]

## crews: for both sides three of {"kind", "module"}; empty for the trio of the first games.
static func match_for_two(level_seed: int, game := 1, first := 0, crews := [], biome := "reef") -> Battle:
	var rng := RandomNumberGenerator.new()
	rng.seed = level_seed
	var b := Battle.new()
	while true:
		b.cells = floor_plan(rng, biome)
		if connected(b.cells): break
	b.rng.seed = level_seed
	b.game = game
	b.biome = biome
	b.first = first
	for who in 2:
		var crew: Array = crews[who] if not crews.is_empty() else usual(Defs.TEAM)
		for i in 3: b.add_unit(crew[i].kind, who, mirror(STARTS[i], who), crew[i].module)
		for cell in CHARGERS: b.add_unit("charger", who, mirror(cell, who))
	# A pair of modules on the line halfway between the teams.
	var spots: Array = b.cells.keys().filter(func(c): return b.free_floor(c) and b.cells[c].flow < 0 and absi(c.x) <= 1 and Hex.distance(c, Vector2i.ZERO) >= 2)
	var spot: Vector2i = spots[rng.randi_range(0, spots.size() - 1)]
	var found: String = "harpoon"
	if b.rule("all"): found = ["saw", "harpoon", "magnet", "bubble"][rng.randi_range(0, 3)]
	for cell in [spot, -spot]: b.lay(b.add_module(found), cell)
	for i in Defs.BIOMES[biome].loot:
		spots = b.cells.keys().filter(func(c): return b.free_floor(c) and b.cells[c].flow < 0 and absi(c.x) <= 2 and c != Vector2i.ZERO)
		spot = spots[rng.randi_range(0, spots.size() - 1)]
		found = Defs.MODULES.keys()[rng.randi_range(0, Defs.MODULES.size() - 1)] if b.rule("all") else "battery"
		for cell in [spot, -spot]: b.lay(b.add_module(found), cell)
	b.start()
	b.take_log()
	return b

static func usual(kinds: Array) -> Array: return kinds.map(func(k): return {"kind": k, "module": Defs.BORGS[k].module})

## Three different animals with three different modules.
static func random_crew(rng: RandomNumberGenerator) -> Array:
	var kinds := Defs.BORGS.keys()
	var modules := Defs.MODULES.keys()
	var crew := []
	for i in 3: crew.append({"kind": kinds.pop_at(rng.randi_range(0, kinds.size() - 1)), "module": modules.pop_at(rng.randi_range(0, modules.size() - 1))})
	return crew

static func mirror(cell: Vector2i, who: int) -> Vector2i: return -cell if who == 1 else cell

static func plain() -> Dictionary:
	var cells := {}
	var r := Defs.RADIUS
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			if absi(x + y) <= r: cells[Vector2i(x, y)] = {"t": "sand", "flow": -1}
	return cells

static func floor_plan(rng: RandomNumberGenerator, biome := "reef") -> Dictionary:
	var cells := plain()
	var plan: Dictionary = Defs.BIOMES[biome]
	var taken := {Vector2i.ZERO: true}
	for cell in STARTS + CHARGERS:
		taken[cell] = true
		taken[-cell] = true
	var open := func(c: Vector2i) -> bool: return cells.has(c) and not taken.has(c) and cells[c].t == "sand" and cells[c].flow < 0 and not cells[c].has("anemone")
	var pick := func() -> Vector2i:
		var choices: Array = cells.keys().filter(open)
		return choices[rng.randi_range(0, choices.size() - 1)]
	var both := func(c: Vector2i, terrain: String):
		cells[c].t = terrain
		cells[-c].t = terrain
	for i in plan.rock: both.call(pick.call(), "rock")
	var hole: Vector2i = pick.call()
	both.call(hole, "abyss")
	var beside := range(6).map(func(d): return Hex.neighbor(hole, d)).filter(open)
	if plan.abyss > 1 and not beside.is_empty(): both.call(beside[rng.randi_range(0, beside.size() - 1)], "abyss")
	var stream: Vector2i = pick.call()
	var dir := rng.randi_range(0, 5)
	for i in plan.stream:
		if not open.call(stream): break
		cells[stream].flow = dir
		cells[-stream].flow = (dir + 3) % 6
		stream = Hex.neighbor(stream, dir)
	# A vent beside the place where somebody starts would be a bad joke.
	for i in plan.vent:
		var spots: Array = cells.keys().filter(func(c): return open.call(c) and range(6).all(func(d): return Hex.neighbor(c, d) not in STARTS and -Hex.neighbor(c, d) not in STARTS))
		var spot: Vector2i = spots[rng.randi_range(0, spots.size() - 1)]
		both.call(spot, "rock")
		for c in [spot, -spot]: cells[c].vent = true
	for i in plan.anemone:
		var spot: Vector2i = pick.call()
		for c in [spot, -spot]: cells[c].anemone = true
	return cells

static func connected(cells: Dictionary) -> bool:
	var seen := {STARTS[0]: true}
	var open: Array[Vector2i] = [STARTS[0]]
	while not open.is_empty():
		var from: Vector2i = open.pop_back()
		for dir in 6:
			var to := Hex.neighbor(from, dir)
			if cells.has(to) and cells[to].t == "sand" and not seen.has(to):
				seen[to] = true
				open.append(to)
	return cells.keys().all(func(c): return cells[c].t != "sand" or seen.has(c))
