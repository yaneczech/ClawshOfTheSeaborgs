class_name Battle
extends RefCounted
## Complete rules without any presentation. Every change is appended to `log` as an
## event dictionary, which the view replays. A clone of the battle is used for previews,
## so a preview can never differ from what then happens.

const NOWHERE := Vector2i(99, 99)
const DRAW := 9

var cells := {}              # Vector2i -> {"t": "sand" | "rock" | "abyss", "flow": -1 or a direction, "vent"?, "anemone"?, "hole"?}
var biome := "reef"
var units: Array[Borg] = []
var modules := {}            # number -> kind; every module ever seen in this match
var loose := {}              # Vector2i -> number of the module lying there
var log: Array[Dictionary] = []
var side := 0
var first := 0
var round_no := 1
var game := 1                # index to Defs.GAMES
var winner := -1             # a team, or DRAW
var crate := {}              # {"at", "module"}: what is on its way down; its shadow is already visible
var rng := RandomNumberGenerator.new()
var torn := {}               # who already lost a module during this action
var bass := 0                # who the first blow of this attack is for, when it is a louder one
var chain := 0               # how many things went wrong for somebody in this action
var best_chain := 0
var tears := [0, 0]          # modules torn off by each side
var teams := 2
var mode := "match"
var goal := "crew"           # see Defs.MODES; missions add survive, reach and boss
var target := 0              # points that win
var score := [0, 0]
var rounds := Defs.ROUNDS
var hill: Array[Vector2i] = []
var exits: Array[Vector2i] = []      # where the first team wants to get
var boil := 99               # cells farther from the middle than this are boiling
var boil_from := 0           # round after which the water starts to boil, 0 for never
var crate_every := Defs.CRATE_EVERY
var perks := [[], []]        # small advantages of each team, see Defs.PERKS
var waves := []              # {"round", "team", "at", "units"}: who else turns up
var fury := [0, 0]           # what each team has lost since its last bang
var fury_full := 0           # with this much of it somebody may bang; 0 for never
var merit := true            # false while the sea itself does the damage

func clone() -> Battle:
	var b := Battle.new()
	b.cells = cells           # the board itself never changes
	for unit in units: b.units.append(unit.clone())
	b.biome = biome
	b.modules = modules.duplicate(); b.loose = loose.duplicate(); b.crate = crate.duplicate()
	b.side = side; b.first = first; b.round_no = round_no; b.game = game; b.winner = winner
	b.best_chain = best_chain; b.tears = tears.duplicate()
	b.teams = teams; b.mode = mode; b.goal = goal; b.target = target; b.score = score.duplicate(); b.rounds = rounds
	b.hill = hill; b.exits = exits; b.boil = boil; b.boil_from = boil_from; b.crate_every = crate_every
	b.perks = perks; b.waves = waves
	b.fury = fury.duplicate(); b.fury_full = fury_full
	b.rng.seed = rng.seed; b.rng.state = rng.state
	return b

# --- on the disk ---------------------------------------------------------------

const PASSING := ["units", "rng", "log", "torn", "chain", "merit"]      # these are packed apart, or mean nothing between two actions

## The variables of an object as plain data.
static func fields(of: Object, but := []) -> Dictionary:
	var data := {}
	for one in of.get_property_list():
		if one.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and one.name not in but: data[one.name] = of.get(one.name)
	return data

## And back. What an older version did not know yet stays as it is; false when something is of another kind.
static func refill(into: Object, data: Dictionary, but := []) -> bool:
	for key in fields(into, but):
		if not data.has(key): continue
		var now = into.get(key)
		if typeof(now) != typeof(data[key]): return false
		if now is Array and now.is_typed():
			for one in data[key]: if typeof(one) != now.get_typed_builtin(): return false
			now.assign(data[key])
		else: into.set(key, data[key])
	return true

func pack() -> Dictionary:
	var data := fields(self, PASSING)
	data.units = units.map(func(u): return u.pack())
	data.dice = [rng.seed, rng.state]
	return data

## A battle from what pack() gave, or null when this version of the game does not know everything in it.
static func unpack(data: Dictionary) -> Battle:
	var b := Battle.new()
	if not refill(b, data, PASSING) or not data.get("units") is Array or not Link.numbers(data.get("dice"), 2, -0x7fffffffffffffff - 1, 0x7fffffffffffffff): return null
	for one in data.units:
		var unit: Borg = Borg.unpack(one) if one is Dictionary else null
		if unit == null: return null
		b.units.append(unit)
	b.rng.seed = data.dice[0]
	b.rng.state = data.dice[1]
	if b.cells.is_empty() or b.units.is_empty() or b.game < 0 or b.game >= Defs.GAMES.size() or b.biome not in Defs.BIOMES or not Defs.MODES.has(b.mode): return null
	if b.teams < 2 or b.side < 0 or b.side >= b.teams or [b.score, b.tears, b.perks, b.fury].any(func(list): return list.size() != b.teams): return null
	if not b.modules.values().all(func(kind): return Defs.MODULES.has(kind) or kind in Defs.SUPPLIES): return null
	if b.crate_every < 1 or not b.loose.values().all(func(m): return b.modules.has(m)): return null
	for unit in b.units:
		if unit.team < 0 or unit.team >= b.teams or not ([unit.claw, unit.back].filter(func(m): return m != 0) + Array(unit.belt)).all(func(m): return b.modules.has(m)): return null
	return b

func emit(type: String, data := {}) -> void:
	data["type"] = type
	log.append(data)

func take_log() -> Array[Dictionary]:
	var result := log
	log = []
	return result

# --- questions -----------------------------------------------------------------

func rule(what: String) -> bool: return Defs.GAMES[game][what]

func by_id(id: int) -> Borg:
	for unit in units:
		if unit.id == id: return unit
	return null

func at(cell: Vector2i) -> Borg:
	for unit in units:
		if unit.alive and unit.pos == cell: return unit
	return null

func team(who: int) -> Array[Borg]:
	return units.filter(func(u): return u.alive and u.team == who and not u.is_charger())

func chargers(who: int) -> Array[Borg]:
	return units.filter(func(u): return u.alive and u.team == who and u.is_charger())

func kind_of(module: int) -> String: return modules.get(module, "")

func slot_of(module: int) -> String: return Defs.slot(modules[module])

func is_supply(module: int) -> bool: return kind_of(module) in Defs.SUPPLIES

## Whether this one would take it on stepping there: a module needs a free slot, a supply somebody it helps.
func fits(unit: Borg, module: int) -> bool:
	match kind_of(module):
		"kit": return unit.hp < unit.max_hp
		"brew": return unit.team == side and not unit.acted and not unit.stuck
		"glue": return rule("brace") and not unit.braced and not unit.bubbled
		"espresso": return fury_full > 0 and not furious(unit.team)
	return unit.get(slot_of(module)) == 0

func wears(unit: Borg, kind: String) -> bool:
	return kind_of(unit.claw) == kind or kind_of(unit.back) == kind

func ground(cell: Vector2i) -> String: return cells[cell].t if cells.has(cell) else "rock"

func has(cell: Vector2i, what: String) -> bool: return cells.has(cell) and cells[cell].get(what, false)

func furious(who: int) -> bool: return fury_full > 0 and fury[who] >= fury_full

func perk(who: int, what: String) -> bool: return what in perks[who]

func boiling(cell: Vector2i) -> bool: return Hex.distance(cell, Vector2i.ZERO) > boil

## Everybody of the other teams who can walk.
func foes(who: int) -> Array[Borg]: return units.filter(func(u): return u.alive and u.team != who and not u.is_charger())

func boss_of(who: int) -> Borg:
	for unit in units:
		if unit.boss and unit.team == who: return unit
	return null

func rumbling() -> bool: return round_no % Defs.VENT_EVERY == 0

func walkable(cell: Vector2i) -> bool: return ground(cell) == "sand" and at(cell) == null

## What is left of a team; decides a match that ran out of rounds.
func strength(who: int) -> int:
	var total := 0
	for unit in units:
		if unit.alive and unit.team == who: total += unit.hp
	return total

## cell -> path to it (without the start). Of equally long ways it takes the one with modules to pick up.
func reachable(unit: Borg) -> Dictionary:
	var paths := {}
	if not unit.alive or unit.acted or unit.team != side or winner >= 0 or unit.is_charger(): return paths
	var best := {unit.pos: 0.0}
	paths[unit.pos] = []
	var rim: Array[Vector2i] = [unit.pos]
	var flies := wears(unit, "rocket")
	for step in unit.steps:
		var next: Array[Vector2i] = []
		for from in rim:
			if from != unit.pos and (has(from, "anemone") or has(from, "hole")) and not flies: continue
			for dir in 6:
				var to := Hex.neighbor(from, dir)
				if not cells.has(to) or (not flies and not walkable(to)): continue
				var way: Array = paths[from] + [to]
				var worth := way.size() - loot(unit, way) * 0.1
				if best.has(to) and best[to] <= worth: continue
				if not best.has(to): next.append(to)
				best[to] = worth
				paths[to] = way
		rim = next
	paths.erase(unit.pos)
	if flies:
		for cell in paths.keys():
			if not walkable(cell): paths.erase(cell)
	return paths

func loot(unit: Borg, way: Array) -> int:
	var free := {"claw": unit.claw == 0, "back": unit.back == 0, "use": true}
	var count := 0
	for cell in way:
		if loose.has(cell) and free[slot_of(loose[cell])] and fits(unit, loose[cell]) and at(cell) == null:
			free[slot_of(loose[cell])] = false
			count += 1
	return count

## "base" is what the animal was born with, "claw" what is mounted on it, "bang" what a furious crew may do once.
func attack_of(unit: Borg, weapon: String) -> String:
	if unit.is_charger(): return ""
	if weapon == "bang": return Defs.borg(unit.kind).bang if fury_full > 0 else ""
	return Defs.borg(unit.kind).attack if weapon == "base" else kind_of(unit.claw)

func can_attack(unit: Borg, weapon: String) -> bool:
	return unit.alive and unit.team == side and winner < 0 and not unit.acted and unit.used.size() < unit.strikes and weapon not in unit.used and attack_of(unit, weapon) != "" and (weapon != "bang" or furious(side))

## First unit in a straight line; rocks and the rim of the board stop it, the abyss does not.
func ray(from: Vector2i, dir: int, reach: int) -> Borg:
	var cell := from
	for step in reach:
		cell = Hex.neighbor(cell, dir)
		if ground(cell) == "rock": return null
		var other := at(cell)
		if other != null: return other
	return null

## The cells a lance goes through: over animals and the abyss, as far as the first rock.
func lance(from: Vector2i, dir: int, reach: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var cell := from
	for step in reach:
		cell = Hex.neighbor(cell, dir)
		if ground(cell) == "rock": break
		result.append(cell)
	return result

func targets(unit: Borg, weapon: String) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not can_attack(unit, weapon): return result
	var how := attack_of(unit, weapon)
	var data: Dictionary = Defs.ATTACKS[how]
	if how == "magnet": return pulls(unit)
	if how in ["trade", "burrow"] and unit.stuck: return result      # no attack takes it out of an anemone
	if how == "burrow":
		for other in foes(side): if not other.boss and Hex.distance(unit.pos, other.pos) <= data.range: result.append(other.pos)
		return result
	if how == "mortar":
		for other in units:
			if other.alive and other.team != side and Hex.distance(unit.pos, other.pos) == data.range: result.append(other.pos)
		return result
	if how == "hug":     # the first one in every direction; nobody pulls a charger or the manager
		for dir in 6:
			var other := ray(unit.pos, dir, data.range)
			if other != null and other.team != side and (not (other.is_charger() or other.boss) or Hex.distance(unit.pos, other.pos) == 1): result.append(other.pos)
		return result
	if how in Defs.ROUND or how == "trade":
		for other in units:
			if not other.alive or other == unit or Hex.distance(unit.pos, other.pos) > data.range: continue
			if (other.team == side and (not data.friends or other.is_charger())) or (other.is_charger() and not data.chargers): continue
			if how != "trade" or not other.boss: result.append(other.pos)
		return result
	if how in ["lunge", "skewer"]:     # only a rock stops the lance; the skewer may be aimed at either of the two
		for dir in 6:
			for cell in lance(unit.pos, dir, data.range):
				var other := at(cell)
				if other != null and other.team != side and (how == "skewer" or Hex.distance(unit.pos, cell) == data.range): result.append(cell)
		return result
	if how == "plunger":
		for dir in 6:
			var to := grip(unit, dir, data.range)
			if to != NOWHERE: result.append(to)
		return result
	for dir in 6:
		var other := ray(unit.pos, dir, data.range)
		if other == null: continue
		if how == "roll" and not rolls(unit, dir, other.pos): continue
		if how == "bubble" and other.bubbled: continue
		if other.is_charger() and (not data.chargers or other.team == side): continue
		if other.team == side and not data.friends: continue
		result.append(other.pos)
	return result

## Why a click on somebody hits nobody: "done", "line" when only the direction is wrong, "blocked" when something stands
## in the way, "near" when it is too close for a lance, otherwise "far". A key of Words.BATTLE.
func refusal(unit: Borg, weapons: Array, cell: Vector2i) -> String:
	if unit.acted or unit.used.size() >= unit.strikes: return "done"
	var why := "far"
	for weapon in weapons:
		if not can_attack(unit, weapon): continue
		var how := attack_of(unit, weapon)
		if how in ["magnet", "mortar", "trade", "burrow"] or how in Defs.ROUND or Hex.distance(unit.pos, cell) > Defs.ATTACKS[how].range: continue
		var dir := Hex.line_dir(unit.pos, cell)
		if dir < 0: why = "line"
		elif how in ["lunge", "skewer"]:
			if cell not in lance(unit.pos, dir, Defs.ATTACKS[how].range): return "blocked"
			why = "near"
		else:
			var first := ray(unit.pos, dir, Defs.ATTACKS[how].range)
			if first == null or first.pos != cell: return "blocked"
	return why

## The magnet takes the back of an opponent, or a module nobody stands on.
func pulls(unit: Borg) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for other in units:
		if other.alive and other.team != side and other.back != 0 and Hex.distance(unit.pos, other.pos) <= Defs.ATTACKS.magnet.range: result.append(other.pos)
	for cell in loose:
		if at(cell) == null and not is_supply(loose[cell]) and Hex.distance(unit.pos, cell) <= Defs.MAGNET_LOOSE: result.append(cell)
	return result

## Who else gets some of it: whoever stands behind the first one in the flame, or beside whom the lightning struck.
## It does not ask whose side they are on; only the own chargers are earthed.
func splash(unit: Borg, how: String, target: Vector2i, dir: int) -> Array[Borg]:
	var result: Array[Borg] = []
	if how in Defs.ROUND:
		# Those farther away go first and make room for the others.
		for reach in range(Defs.ATTACKS[how].range, 0, -1):
			for other in units:
				if other.alive and other.pos != target and Hex.distance(unit.pos, other.pos) == reach and other.pos in targets(unit, "bang"): result.append(other)
		return result
	var cells_hit: Array[Vector2i] = []
	if how == "torch" and Hex.distance(unit.pos, target) == 1: cells_hit = [Hex.neighbor(target, dir)]
	elif how == "skewer":
		cells_hit = lance(unit.pos, dir, Defs.ATTACKS[how].range).filter(func(c): return c != target and at(c) != null and at(c).team != side)
	elif how == "eel":
		for d in 6: cells_hit.append(Hex.neighbor(target, d))
	for cell in cells_hit:
		var other := at(cell)
		if other != null and other != unit and not (other.is_charger() and other.team == side): result.append(other)
	return result

## Where a rival may get to in its next turn, and what it could hit from there: {"walk", "hit"}, cells as the keys.
## With what it wears now and everybody standing where they stand. The swap of places is left out: it reaches everywhere and hurts nobody.
func threat(rival: Borg) -> Dictionary:
	var result := {"walk": {}, "hit": {}}
	if not rival.alive or rival.is_charger() or winner >= 0: return result
	var then := clone()
	if posmod(rival.team - first, teams) <= posmod(side - first, teams): then.round_no += 1
	then.side = rival.team
	then.start_turn()
	var unit := then.by_id(rival.id)
	then.roam(unit, {}, result.walk)
	var hows := []
	for weapon in ["base", "claw", "bang"]:
		if weapon != "bang" or then.furious(unit.team): hows.append(then.attack_of(unit, weapon))
	var home := unit.pos
	for from in [home] + result.walk.keys():
		unit.pos = from
		for how in hows: for cell in then.sweep(unit, how): result.hit[cell] = true
	return result

## Every cell the steps are enough for, also behind the holes. `ends`: only where it can stay, which is not a hole that leads on.
func roam(unit: Borg, into: Dictionary, ends: Dictionary) -> void:
	var from := unit.pos
	var steps := unit.steps
	var paths := reachable(unit)
	for cell in paths:
		var left: int = steps - paths[cell].size()
		var known: bool = into.has(cell) and into[cell] >= left
		if not known: into[cell] = left
		var out: Vector2i = way_out(cell) if has(cell, "hole") else cell
		var leads: bool = out != cell and (at(out) == null or at(out) == unit)
		ends[out if leads else cell] = true
		if known or not leads or into.get(out, -1) >= left: continue
		into[out] = left
		unit.pos = out
		unit.steps = left
		roam(unit, into, ends)
		unit.pos = from
		unit.steps = steps

## The cells where an attack would find a rival from here. The same rules as in `targets`, only for empty places.
func sweep(unit: Borg, how: String) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if how in ["", "trade"] or (how == "burrow" and unit.stuck): return result
	var reach: int = Defs.ATTACKS[how].range
	if how in ["magnet", "mortar", "burrow"] or (how in Defs.ROUND and how != "hug"):
		for cell in cells:
			var far := Hex.distance(unit.pos, cell)
			if far == reach or (how != "mortar" and far > 0 and far < reach): result.append(cell)
		return result
	for dir in 6:
		if how in ["lunge", "skewer"]:
			var line := lance(unit.pos, dir, reach)
			if how == "skewer": result.append_array(line)
			elif line.size() == reach: result.append(line[-1])
			continue
		var cell := unit.pos
		for step in reach:
			cell = Hex.neighbor(cell, dir)
			if ground(cell) == "rock" or (how == "roll" and not rolls(unit, dir, cell)): break
			result.append(cell)
			if at(cell) != null: break
	return result

## The hermit needs a clear floor all the way to whoever it wants to hit.
func rolls(unit: Borg, dir: int, target: Vector2i) -> bool:
	var cell := Hex.neighbor(unit.pos, dir)
	if unit.stuck and cell != target: return false
	while cell != target:
		if ground(cell) != "sand" or has(cell, "anemone") or has(cell, "hole"): return false
		cell = Hex.neighbor(cell, dir)
	return true

## The crab chooses between two ways to shove and the fiddler which way round; everybody else has just one.
func sides(unit: Borg, weapon: String, target: Vector2i) -> Array[int]:
	var other := at(target)
	var how := attack_of(unit, weapon)
	if how in ["shove", "slap"] and other != null and not other.is_charger(): return [0, 1]
	if how == "clap" and units.any(func(u): return u.alive and u != unit and not u.is_charger() and Hex.distance(unit.pos, u.pos) == 1): return [0, 1]
	return [0]

## Friends beside it with a bass box: the first blow is one harder, however many there are. A bang is loud enough by itself.
func backers(unit: Borg, weapon := "base") -> Array:
	if weapon == "bang": return []
	return units.filter(func(u): return u.alive and u != unit and u.team == unit.team and wears(u, "speaker") and Hex.distance(u.pos, unit.pos) == 1)

## Away and aside for the crab, sideways for the fiddler.
func shove_dir(unit: Borg, target: Vector2i, turn: int, weapon := "base") -> int:
	var far := 2 if attack_of(unit, weapon) in Defs.AROUND else 1
	return posmod(Hex.toward(unit.pos, target) + (far if turn == 1 else -far), 6)

## Something hard behind whoever is in the press: a rock, the rim of the board or anybody at all.
func pressed(dir: int, target: Vector2i) -> bool:
	var wall := Hex.neighbor(target, dir)
	return ground(wall) == "rock" or at(wall) != null

## Where the crayfish jumps when it kicks that way. It never jumps into the abyss on its own.
func hop_cell(unit: Borg, dir: int) -> Vector2i:
	var back := Hex.neighbor(unit.pos, dir + 3)
	return back if walkable(back) and not unit.stuck else NOWHERE

## Around `unit`, always one cell from it. In a bubble it slips off and flies straight on.
func spin(unit: Borg, victim: Borg, turn: int, far: int) -> void:
	var way := 1 if turn == 1 else -1
	push(victim, Hex.toward(unit.pos, victim.pos) + way * 2, far, way)

## Who goes first when several of them go round: whoever has the most room in front.
func carousel(unit: Borg, crowd: Array[Borg], turn: int) -> Array[Borg]:
	var way := 1 if turn == 1 else -1
	var spots := {}
	for other in crowd: spots[Hex.toward(unit.pos, other.pos)] = other
	var from := 0
	var most := -1
	for d in spots:
		var room := 0
		while room < 5 and not spots.has(posmod(d + way * (room + 1), 6)): room += 1
		if room > most:
			most = room
			from = d
	var result: Array[Borg] = []
	for step in 6:
		var d := posmod(from - way * step, 6)
		if spots.has(d): result.append(spots[d])
	return result

## What the plunger sticks to that way: whoever stands there first, or a rock. Only a rival is worth it when there is nowhere to go.
func grip(unit: Borg, dir: int, reach: int) -> Vector2i:
	var cell := unit.pos
	for step in reach:
		cell = Hex.neighbor(cell, dir)
		if not cells.has(cell): return NOWHERE
		var other := at(cell)
		if other == null and ground(cell) != "rock": continue
		return cell if (other != null and other.team != unit.team) or not haul(unit, dir, cell).is_empty() else NOWHERE
	return NOWHERE

## The way to whatever the plunger holds, as far as there is something to stand on. Over the abyss it only flies.
func haul(unit: Borg, dir: int, target: Vector2i) -> Array[Vector2i]:
	var way: Array[Vector2i] = []
	if unit.stuck: return way
	var cell := Hex.neighbor(unit.pos, dir)
	while cell != target:
		way.append(cell)
		cell = Hex.neighbor(cell, dir)
	while not way.is_empty() and not walkable(way[-1]): way.pop_back()
	return way

## Module that could be exchanged for one already worn, right where the unit stands.
func swappable(unit: Borg) -> int:
	if not unit.alive or unit.team != side or winner >= 0 or not loose.has(unit.pos) or is_supply(loose[unit.pos]): return 0
	return loose[unit.pos] if unit.get(slot_of(loose[unit.pos])) != 0 else 0

# --- what a player does ----------------------------------------------------------

func do_move(unit: Borg, to: Vector2i) -> bool:
	var paths := reachable(unit)
	if not paths.has(to): return false
	begin()
	unit.steps -= paths[to].size()
	travel(unit, paths[to], "fly" if wears(unit, "rocket") else "walk")
	rest(unit)
	arrive(unit)
	return true

## Whoever has hit all it may is done, unless a propeller still has some steps to give.
func rest(unit: Borg) -> void:
	if unit.used.size() < unit.strikes or (unit.steps > 0 and wears(unit, "propeller")): return
	unit.acted = true
	unit.steps = 0

## The first team wants somebody to stand on the marked cells.
func arrive(unit: Borg) -> void:
	if winner >= 0 or not unit.alive or unit.team != 0 or unit.pos not in exits: return
	winner = 0
	emit("exit", {"id": unit.id, "at": unit.pos})

## Along a path of cells, picking up whatever fits. `how`: walk, fly or roll.
func travel(unit: Borg, path: Array, how: String) -> void:
	var walked: Array[Vector2i] = [unit.pos]
	for cell in path:
		var open := walkable(cell)       # somebody flying may be above a rock or somebody else
		unit.dir = Hex.toward(unit.pos, cell)
		unit.pos = cell
		walked.append(cell)
		if open and loose.has(cell) and fits(unit, loose[cell]):
			emit("walk", {"id": unit.id, "path": walked, "how": how})
			pick_up(unit)
			walked = [cell]
	if walked.size() > 1: emit("walk", {"id": unit.id, "path": walked, "how": how})
	if has(unit.pos, "anemone"): unit.steps = 0      # it stops everybody, however they got there
	if how != "burrow": dive(unit)

## Whoever gets into a hole comes out of the other one, unless somebody stands there.
func dive(unit: Borg) -> void:
	if not unit.alive or not has(unit.pos, "hole"): return
	var out := way_out(unit.pos)
	if not walkable(out): return
	var path: Array[Vector2i] = [unit.pos, out]
	unit.pos = out
	emit("walk", {"id": unit.id, "path": path, "how": "dive"})
	if loose.has(out) and fits(unit, loose[out]): pick_up(unit)

func way_out(hole: Vector2i) -> Vector2i: return LevelGen.orbit(hole, teams)[1]

func do_swap(unit: Borg) -> bool:
	var found := swappable(unit)
	if found == 0: return false
	begin()
	var slot := slot_of(found)
	var old: int = unit.get(slot)
	unit.set(slot, found)
	loose[unit.pos] = old
	rest(unit)
	emit("swap", {"id": unit.id, "took": found, "left": old, "slot": slot, "at": unit.pos})
	return true

func do_attack(unit: Borg, weapon: String, target: Vector2i, turn := 0) -> bool:
	if target not in targets(unit, weapon) or turn not in sides(unit, weapon, target): return false
	begin()
	var how := attack_of(unit, weapon)
	var data: Dictionary = Defs.ATTACKS[how]
	var victim := at(target)
	var dir := Hex.toward(unit.pos, target) if how in ["magnet", "mortar", "trade", "burrow"] + Defs.ROUND else Hex.line_dir(unit.pos, target)
	var before := foes(side).size()
	var also := splash(unit, how, target, dir)
	unit.dir = dir
	if weapon == "bang":
		fury[side] = 0
		for other in [victim] + also: other.braced = false
	# Changing places is not a blow: whoever did it may still walk and hit.
	if how != "trade": unit.used.append(weapon)
	# Whoever may attack twice keeps its steps until the last blow.
	rest(unit)
	var far: int = data.push + (1 if data.push > 0 and perk(side, "spring") else 0)
	if weapon == "bang": emit("bang", {"id": unit.id, "how": how, "side": side})
	emit("attack", {"id": unit.id, "how": how, "weapon": weapon, "victim": victim.id if victim != null else -1, "at": target, "dir": dir, "turn": turn, "also": also.map(func(u): return u.id), "hard": how == "press" and pressed(dir, target)})
	bass = victim.id if victim != null and not backers(unit, weapon).is_empty() else 0
	match how:
		"shove":
			var way := shove_dir(unit, target, turn)
			strike(unit, victim, data.damage, way)
			push(victim, way, far)
		"slap":
			strike(unit, victim, data.damage, dir)
			spin(unit, victim, turn, far)
		"clap":
			var crowd: Array[Borg] = [victim]
			crowd = carousel(unit, crowd + also, turn)
			for other in crowd:
				if other.team != side: strike(unit, other, data.damage, Hex.toward(unit.pos, other.pos))
			# All of them go one cell and then the next, so that nobody runs into somebody who is about to leave.
			for lap in far:
				var going: Array[Borg] = []
				for other in crowd:
					var was := other.pos
					spin(unit, other, turn, 1)
					if other.alive and other.pos != was and not other.stuck and not wears(other, "weight") and Hex.distance(unit.pos, other.pos) == 1: going.append(other)
				if going.is_empty(): break
				crowd = carousel(unit, going, turn)
		"blast": push(victim, dir, far)
		"plow": plow(unit, victim, dir, far)
		"boom", "whirl":
			var crowd: Array[Borg] = also.duplicate()
			var close_by := also.filter(func(u): return Hex.distance(unit.pos, u.pos) < Hex.distance(unit.pos, target)).size()
			crowd.insert(crowd.size() - close_by, victim)
			for other in crowd:
				var way := Hex.toward(unit.pos, other.pos)
				strike(unit, other, data.damage, way)
				push(other, way, far)
		"uppercut":
			strike(unit, victim, data.damage, dir)
			push(victim, dir, far)
		"trade": trade(unit, victim)
		"kick":
			var room := hop_cell(unit, dir)
			strike(unit, victim, data.damage if room != NOWHERE else data.damage - 1, dir)
			if room != NOWHERE and unit.alive and winner < 0:
				travel(unit, [room], "hop")
				unit.dir = dir       # it goes backwards
		"tow":
			strike(unit, victim, data.damage, dir)
			push(victim, dir + 3, far, 0, true)
		"press": strike(unit, victim, Defs.PRESSED if pressed(dir, target) else data.damage, dir)
		"hug":
			for other in also + [victim]:
				var way := Hex.toward(unit.pos, other.pos)
				if Hex.distance(unit.pos, other.pos) > 1: pull(other, way + 3, 1)
			var held: Array = ([victim] + also).filter(func(u): return u.alive and Hex.distance(unit.pos, u.pos) == 1)
			emit("squeeze", {"id": unit.id, "all": held.map(func(u): return u.id)})
			for other in held: strike(unit, other, data.damage, Hex.toward(unit.pos, other.pos))
		"skewer":
			for other in [victim] + also: strike(unit, other, data.damage, dir)
		"pinch":     # a free claw takes the other one's tool; the armour is there first
			if victim.claw != 0 and unit.claw == 0 and not wears(victim, "armor"): attract(unit, victim, target, "claw")
			strike(unit, victim, data.damage, dir)
		"burrow": burrow(unit, victim, dir, far)
		"snip", "saw", "mortar", "lunge": strike(unit, victim, data.damage, dir)
		"catapult":     # nobody is dug in deep enough
			if victim.braced and not victim.boss:
				victim.braced = false
				emit("dug", {"id": victim.id})
			if victim.team != side: strike(unit, victim, data.damage, dir)
			push(victim, dir + 3, far, 0, true)
		"plunger":
			var way := haul(unit, dir, target)
			if not way.is_empty():
				travel(unit, way, "plunge")
			if victim != null and victim.team != side: strike(unit, victim, data.damage, dir)
		"hammer":
			strike(unit, victim, data.damage, dir)
			push(victim, dir, far)
		"torch", "eel":
			strike(unit, victim, data.damage, dir)
			for other in also: strike(unit, other, 1, dir if how == "torch" else Hex.toward(target, other.pos))
		"punch":
			for blow in 2: strike(unit, victim, data.damage, dir)
		"roll":
			var way: Array[Vector2i] = []
			var cell := Hex.neighbor(unit.pos, dir)
			while cell != target:
				way.append(cell)
				cell = Hex.neighbor(cell, dir)
			if not way.is_empty(): travel(unit, way, "roll")
			push(victim, dir, far)
		"magnet": attract(unit, victim, target)
		"bubble":
			victim.bubbled = true
			victim.braced = false
			emit("bubble", {"id": victim.id})
		"harpoon":
			strike(unit, victim, data.damage, dir + 3)
			pull(victim, dir + 3, Hex.distance(unit.pos, victim.pos) - 1)
	bass = 0
	rest(unit)      # the blow may have cost it the propeller, or the steps
	# The boxer never stops at one.
	if unit.kind == "boxer" and unit.alive and winner < 0 and foes(side).size() < before:
		unit.acted = false
		unit.used.clear()
		unit.steps = 0 if unit.stuck else maxi(1, unit.steps if wears(unit, "propeller") else 0)
		emit("again", {"id": unit.id})
	if unit.alive and winner < 0 and not unit.acted and unit.used.size() >= unit.strikes: emit("spin", {"id": unit.id})
	for one in units: arrive(one)      # a friend may have been thrown there
	close()
	return true

## The crab runs after whoever it shoves, as far as that one went, and takes what lies on the way.
func plow(unit: Borg, victim: Borg, dir: int, far: int) -> void:
	var from := victim.pos
	strike(unit, victim, Defs.ATTACKS.plow.damage, dir)
	push(victim, dir, far)
	var way: Array[Vector2i] = []
	var cell := from
	while cell != victim.pos and walkable(cell):
		way.append(cell)
		if has(cell, "anemone") or has(cell, "hole"): break
		cell = Hex.neighbor(cell, dir)
	if unit.alive and not unit.stuck and not way.is_empty(): travel(unit, way, "plow")

## The langoustine digs its way under everything and comes up where the other one stood, or beside, when that one did not go.
## Nothing reaches it down there, so not even the armour gives anything back.
func burrow(unit: Borg, victim: Borg, dir: int, far: int) -> void:
	var from := victim.pos
	strike(unit, victim, Defs.ATTACKS.burrow.damage, dir, false)
	push(victim, dir, far)
	var to := from
	if not walkable(to):
		to = unit.pos
		if Hex.distance(unit.pos, from) > 1:
			for d in range(3, 9):      # its own side first
				if walkable(Hex.neighbor(from, dir + d)):
					to = Hex.neighbor(from, dir + d)
					break
	if to != unit.pos: travel(unit, [to], "burrow")
	else: emit("walk", {"id": unit.id, "path": [to, to] as Array[Vector2i], "how": "burrow"})

## Two of them change places and everything they wear.
func trade(unit: Borg, other: Borg) -> void:
	var here := unit.pos
	unit.pos = other.pos
	other.pos = here
	if has(unit.pos, "anemone"): unit.steps = 0
	for slot in ["claw", "back"]:
		var mine: int = unit.get(slot)
		unit.set(slot, other.get(slot))
		other.set(slot, mine)
	emit("trade", {"id": unit.id, "other": other.id, "from": here, "to": unit.pos, "mine": [unit.claw, unit.back], "theirs": [other.claw, other.back]})

## Whatever a crew loses makes it angrier.
func enrage(who: int, amount: int) -> void:
	if fury_full == 0 or fury[who] >= fury_full: return
	fury[who] = mini(fury_full, fury[who] + amount)
	emit("fury", {"side": who, "now": fury[who], "full": furious(who)})

## Straight into a free slot, otherwise to the floor beside whoever pulls.
func attract(unit: Borg, victim: Borg, from: Vector2i, worn_as := "back") -> void:
	var module: int = victim.get(worn_as) if victim != null else loose[from]
	if victim != null:
		victim.set(worn_as, 0)
		torn[victim.id] = true
		enrage(victim.team, 1)
		tears[side] += 1
		chain += 1
		score_tear(victim)
	else: loose.erase(from)
	var slot := slot_of(module)
	var worn: bool = unit.get(slot) == 0
	var to := unit.pos if worn else landing(unit.pos, Hex.toward(unit.pos, from))
	emit("attract", {"id": unit.id, "victim": victim.id if victim != null else -1, "module": module, "slot": slot, "from": from, "to": to, "worn": worn, "lost": not worn and lands_in_abyss(to)})
	if worn: unit.set(slot, module)
	else: lay(module, to)

func begin() -> void:
	torn.clear()
	chain = 0

func close() -> void:
	best_chain = maxi(best_chain, chain)
	if chain > 0: emit("chain", {"count": chain})

# --- hits, tearing off, shoving ----------------------------------------------------

## A blow in an attack. Reactive armour swallows the first one whole, and whoever dealt it from beside gets some back.
func strike(by: Borg, unit: Borg, damage: int, dir: int, near := true) -> void:
	if bass == unit.id and unit.alive and unit.team != by.team and damage > 0:
		bass = 0
		damage += Defs.BASS
		emit("loud", {"id": by.id, "from": backers(by).map(func(u): return u.id)})
	if not unit.alive or not wears(unit, "armor"):
		hit(unit, damage, dir)
		return
	var plate := unit.back
	unit.back = 0
	emit("burst", {"id": unit.id, "at": unit.pos, "module": plate, "dir": dir + 3})
	if near and Hex.distance(by.pos, unit.pos) == 1: hit(by, Defs.ARMOR_RETURN, Hex.toward(unit.pos, by.pos))

## A blow takes the claw, a crash takes the back. A torn module softens the blow to one life.
func hit(unit: Borg, damage: int, dir: int, crash := false) -> void:
	if not unit.alive: return
	var force := damage
	if unit.braced: damage -= 1
	if unit.kind == "hermit" and not unit.guard and not crash:
		unit.guard = true
		damage -= 1
	var slot := "back" if crash else "claw"
	if not unit.is_charger() and not torn.has(unit.id) and unit.get(slot) != 0 and (crash or force >= (1 if merit and unit.team != side and perk(side, "crowbar") else 2)):
		tear_off(unit, slot, dir)
		damage = mini(damage, 1)
	if damage <= 0:
		emit("held", {"id": unit.id})
		return
	var had := unit.hp
	unit.hp = maxi(0, had - damage)
	chain += 1
	emit("hurt", {"id": unit.id, "amount": damage, "hp": unit.hp})
	enrage(unit.team, had - unit.hp)
	if unit.hp == 0: knock_out(unit, dir)

func tear_off(unit: Borg, slot: String, dir: int) -> void:
	var module: int = unit.get(slot)
	unit.set(slot, 0)
	torn[unit.id] = true
	chain += 1
	if unit.team != side and merit:
		tears[side] += 1
		score_tear(unit)
	var to := landing(unit.pos, dir)
	emit("tear", {"id": unit.id, "module": module, "slot": slot, "from": unit.pos, "to": to, "lost": lands_in_abyss(to)})
	lay(module, to)
	enrage(unit.team, 1)

## One cell behind whoever was hit. If there is no room, clockwise around, then the nearest free cell.
func landing(from: Vector2i, dir: int) -> Vector2i:
	var behind := Hex.neighbor(from, dir)
	if ground(behind) == "abyss" or free_floor(behind): return behind
	if ground(behind) == "rock" and free_floor(from): return from
	for turn in range(1, 6):
		var cell := Hex.neighbor(from, dir + turn)
		if free_floor(cell): return cell
	return nearest_free(from)

func free_floor(cell: Vector2i) -> bool: return walkable(cell) and not loose.has(cell) and not has(cell, "hole")

func nearest_free(from: Vector2i) -> Vector2i:
	var best := NOWHERE
	for cell in cells:
		if free_floor(cell) and (best == NOWHERE or Hex.distance(from, cell) < Hex.distance(from, best)): best = cell
	return best

func lands_in_abyss(cell: Vector2i) -> bool: return cell == NOWHERE or ground(cell) == "abyss"

func lay(module: int, cell: Vector2i) -> void:
	if not lands_in_abyss(cell): loose[cell] = module

## Whatever lies under somebody: onto the shell, or used up at once.
func pick_up(unit: Borg) -> void:
	var module: int = loose[unit.pos]
	if not is_supply(module):
		snap_on(unit)
		return
	loose.erase(unit.pos)
	var kind := kind_of(module)
	var amount := 0
	match kind:
		"kit":
			amount = mini(Defs.KIT_HEAL, unit.max_hp - unit.hp)
			unit.hp += amount
		"brew":
			amount = Defs.BREW_STEPS
			unit.steps += amount
		"glue": unit.braced = true
		"espresso": amount = mini(Defs.ESPRESSO, fury_full - fury[unit.team])
	emit("use", {"id": unit.id, "module": module, "kind": kind, "amount": amount, "hp": unit.hp, "at": unit.pos})
	if kind == "espresso": enrage(unit.team, amount)

func snap_on(unit: Borg) -> void:
	var module: int = loose[unit.pos]
	var slot := slot_of(module)
	loose.erase(unit.pos)
	unit.set(slot, module)
	emit("snap", {"id": unit.id, "module": module, "slot": slot, "at": unit.pos})

## `bend`: how the way turns after every cell; the fiddler sends people round itself.
## `over`: first over whoever stands right there, that is the crayfish throwing somebody behind itself.
func push(unit: Borg, dir: int, distance: int, bend := 0, over := false) -> void:
	if not unit.alive or unit.is_charger() or distance <= 0: return
	dir = posmod(dir, 6)
	if unit.braced:
		emit("held", {"id": unit.id})
		return
	if unit.boss:
		pop(unit)
		emit("held", {"id": unit.id})
		return
	if unit.bubbled: distance = 99; bend = 0
	if unit.kind == "giant" or wears(unit, "weight"): distance = mini(distance, 1)
	var path: Array[Vector2i] = [unit.pos]
	for step in distance:
		var to := Hex.neighbor(unit.pos, dir)
		if over and step == 0: to = Hex.neighbor(to, dir)
		var other := at(to)
		if ground(to) == "rock" or other != null:
			if path.size() > 1: emit("slide", {"id": unit.id, "path": path, "over": over})
			chain += 1
			emit("bump", {"id": unit.id, "other": other.id if other != null else -1, "dir": dir, "at": to})
			pop(unit)
			hit(unit, 1, dir, true)
			if other == null: return
			if not wears(other, "armor"):
				hit(other, 1, dir, true)
				return
			# The armour takes the crash instead of its owner and is used up.
			var plate := other.back
			other.back = 0
			emit("burst", {"id": other.id, "at": other.pos, "module": plate, "dir": dir + 3})
			hit(unit, Defs.ARMOR_DAMAGE, dir + 3)
			return
		unit.pos = to
		path.append(to)
		if ground(to) == "abyss" or has(to, "anemone") or has(to, "hole"): break
		dir = posmod(dir + bend, 6)
	emit("slide", {"id": unit.id, "path": path, "over": over})
	if ground(unit.pos) == "abyss": swallow(unit)
	else: stick(unit)

func pop(unit: Borg) -> void:
	if not unit.bubbled: return
	unit.bubbled = false
	emit("pop", {"id": unit.id})

## Whoever did not come on their own is glued to the anemone, or falls through the hole.
func stick(unit: Borg) -> void:
	if unit.alive and has(unit.pos, "hole"):
		pop(unit)
		dive(unit)
		return
	if not unit.alive or not has(unit.pos, "anemone"): return
	pop(unit)
	if perk(unit.team, "grip"): return
	unit.stuck = true
	unit.steps = 0
	chain += 1
	emit("stuck", {"id": unit.id})

## The harpoon only drags: whatever is in the way stops it without a crash.
func pull(unit: Borg, dir: int, distance: int) -> void:
	if not unit.alive or unit.is_charger() or distance <= 0: return
	if unit.braced or unit.boss:
		emit("held", {"id": unit.id})
		return
	if unit.kind == "giant" or wears(unit, "weight"): distance = mini(distance, 1)
	var path: Array[Vector2i] = [unit.pos]
	for step in distance:
		var to := Hex.neighbor(unit.pos, dir)
		if ground(to) == "rock" or at(to) != null: break
		unit.pos = to
		path.append(to)
		if ground(to) == "abyss" or has(to, "anemone") or has(to, "hole"): break
	if path.size() > 1: emit("slide", {"id": unit.id, "path": path, "pulled": true})
	if ground(unit.pos) == "abyss": swallow(unit)
	elif path.size() > 1: stick(unit)

func swallow(unit: Borg) -> void:
	chain += 1
	unit.alive = false
	unit.hp = 0
	emit("fall", {"id": unit.id, "at": unit.pos, "modules": [unit.claw, unit.back].filter(func(m): return m != 0)})
	unit.claw = 0
	unit.back = 0
	unit.belt.clear()
	enrage(unit.team, Defs.FURY_LOST)
	if unit.team != side and merit: earn(Defs.knockout_points(unit.kind))
	judge()

func knock_out(unit: Borg, dir: int) -> void:
	chain += 1
	unit.alive = false
	var dropped := []
	for slot in ["claw", "back"]:
		var module: int = unit.get(slot)
		if module == 0: continue
		unit.set(slot, 0)
		var to := landing(unit.pos, dir)
		lay(module, to)
		dropped.append({"module": module, "slot": slot, "to": to, "lost": lands_in_abyss(to)})
	for module in unit.belt:
		var to := landing(unit.pos, dir)
		lay(module, to)
		dropped.append({"module": module, "slot": "belt", "to": to, "lost": lands_in_abyss(to)})
	unit.belt.clear()
	emit("out", {"id": unit.id, "at": unit.pos, "dropped": dropped})
	if unit.team != side and merit: earn(Defs.knockout_points(unit.kind))
	judge()

## What the sea does it does to everybody at once, so it is judged after all of it.
func judge() -> void:
	if winner >= 0 or not merit: return
	var left := range(teams).filter(func(who): return not beaten(who))
	if left.is_empty(): winner = DRAW
	elif left.size() == 1: winner = left[0]

func beaten(who: int) -> bool:
	var boss := boss_of(who)
	if boss != null and not boss.alive: return true
	# Whoever still expects company is not beaten yet.
	if team(who).is_empty(): return not waves.any(func(w): return w.team == who and w.round > round_no)
	return units.any(func(u): return u.team == who and u.is_charger()) and chargers(who).is_empty()

## The first module taken from the two-slot giant is a bonus in Scrap.
func score_tear(unit: Borg) -> void:
	var bonus := goal == "score" and unit.kind == "giant" and not unit.bounty_claimed
	if bonus: unit.bounty_claimed = true
	earn(Defs.SCORE_TEAR + int(bonus))

## Points for whoever plays, where points count.
func earn(points: int, who := side, by := "score") -> void:
	if goal != by or winner >= 0: return
	score[who] += points
	emit("score", {"side": who, "points": points, "score": score.duplicate()})
	if score[who] >= target: winner = who

## The rounds are over: whoever has more, first in points, then in lives.
func settle() -> void:
	match goal:
		"survive":
			winner = 0
			return
		"reach", "boss":
			winner = 1
			return
	var worth := range(teams).map(func(who): return score[who] * 1000 + strength(who) if not beaten(who) else -1)
	winner = worth.find(worth.max()) if worth.count(worth.max()) == 1 else DRAW

# --- turns -----------------------------------------------------------------------

func start() -> void:
	side = first
	foretell()
	start_turn()

func start_turn() -> void:
	var team_now := team(side)
	var steps := Defs.FIRST_STEPS if round_no == 1 and side == first else Defs.STEPS
	var extra := 1 if round_no == 1 and perk(side, "coffee") else 0
	for unit in team_now:
		if wears(unit, "battery"): extra += 1
	for unit in team_now:
		unit.acted = false
		unit.used.clear()
		unit.braced = false
		unit.guard = false
		unit.steps = 0 if unit.stuck else mini(steps, Defs.borg(unit.kind).get("steps", steps)) + extra
	emit("turn", {"side": side, "round": round_no})
	if perk(side, "tape") and round_no in Defs.TAPE_ROUNDS:
		for unit in team_now:
			if unit.hp >= unit.max_hp: continue
			unit.hp += 1
			emit("heal", {"id": unit.id, "hp": unit.hp})
	var charged := team_now.filter(func(u): return wears(u, "battery")).size()
	for unit in team_now: refit(unit)
	# Whoever was shoved onto a module gets it now.
	for unit in team_now:
		if loose.has(unit.pos) and fits(unit, loose[unit.pos]): pick_up(unit)
	# A battery that has just come on counts from this turn.
	charged = team_now.filter(func(u): return wears(u, "battery")).size() - charged
	for unit in team_now: if not unit.stuck: unit.steps += charged

## Out of the pocket into an empty slot.
func refit(unit: Borg) -> void:
	for slot in ["claw", "back"]:
		if unit.get(slot) != 0: continue
		for module in unit.belt:
			if slot_of(module) != slot: continue
			unit.belt.erase(module)
			unit.set(slot, module)
			emit("refit", {"id": unit.id, "module": module, "slot": slot, "at": unit.pos})
			break

## Who plays after this one; teams without a crew are left out.
func next_side() -> int:
	for step in range(1, teams + 1):
		var who := (side + step) % teams
		if not team(who).is_empty(): return who
	return side

func end_turn() -> void:
	if winner >= 0: return
	begin()
	if rule("brace"):
		var dug_in := team(side).filter(func(u): return u.used.is_empty() and not u.acted and not u.bubbled)
		for unit in dug_in: unit.braced = true
		if not dug_in.is_empty(): emit("brace", {"ids": dug_in.map(func(u): return u.id)})
	for unit in team(side):
		unit.stuck = false
		pop(unit)
	var next := next_side()
	if posmod(next - first, teams) <= posmod(side - first, teams):
		by_the_sea()
		if winner < 0 and goal == "hill": count_hill()
		if winner >= 0: return
		round_no += 1
		if round_no > rounds:
			round_no = rounds
			settle()
			return
		heat_up()
		for wave in waves:
			if wave.round == round_no: reinforce(wave)
		if not crate.is_empty(): land_crate()
		foretell()
		# The sea may have taken whoever was next.
		next = first if not team(first).is_empty() else next
		if team(next).is_empty(): next = next_side()
	side = next
	start_turn()

## All of it counts as one blow: whoever the current takes and whoever boils in the same round end together.
func by_the_sea() -> void:
	merit = false
	flow()
	if rumbling(): erupt()
	scald()
	merit = true
	judge()
	for unit in units: arrive(unit)      # the current may have carried somebody to the exit

## Boiling water hurts everybody who stayed in it.
func scald() -> void:
	if boil >= Defs.RADIUS: return
	var hot := units.filter(func(u): return u.alive and not u.is_charger() and boiling(u.pos))
	if hot.is_empty(): return
	emit("scald", {"ids": hot.map(func(u): return u.id)})
	for unit in hot:
		var damage := mini(unit.hp, Defs.BOIL_DAMAGE)
		unit.hp -= damage
		emit("hurt", {"id": unit.id, "amount": damage, "hp": unit.hp})
		enrage(unit.team, damage)
		if unit.hp == 0: knock_out(unit, Hex.toward(unit.pos, Vector2i.ZERO) if unit.pos != Vector2i.ZERO else 0)

## The edge comes closer; there is a whole round to leave.
func heat_up() -> void:
	if boil_from == 0 or round_no < boil_from or (round_no - boil_from) % Defs.BOIL_EVERY != 0: return
	var now := maxi(1, mini(boil, Defs.RADIUS) - 1)
	if now == boil: return
	boil = now
	emit("boil", {"radius": boil})

## The radius left dry after the next step of the edge, when that comes with the next round; 0 when it does not.
func next_boil() -> int:
	var next := round_no + 1
	if boil_from == 0 or next < boil_from or next > rounds or (next - boil_from) % Defs.BOIL_EVERY != 0: return 0
	var now := maxi(1, mini(boil, Defs.RADIUS) - 1)
	return now if now != boil else 0

## Whoever has more of its crew on the hill at the end of the round gets the point.
func count_hill() -> void:
	var there := range(teams).map(func(who): return team(who).filter(func(u): return u.pos in hill).reduce(func(total, u): return total + Defs.crew_slots(u.kind), 0))
	var most: int = there.max()
	if most > 0 and there.count(most) == 1: earn(1, there.find(most), "hill")

func reinforce(wave: Dictionary) -> void:
	for one in wave.units:
		var cell: Vector2i = nearest_free(wave.at)
		if cell == NOWHERE: return
		var unit := add_unit(one.kind, wave.team, cell, one.get("module", ""))
		dress(unit, one)
		emit("join", {"id": unit.id, "at": cell})

## The current carries everything in it by one cell; only those who braced hold on.
func flow() -> void:
	var waiting: Array = cells.keys().filter(func(c): return cells[c].flow >= 0)
	var moves := []
	var drowned: Array[Borg] = []
	while not waiting.is_empty():
		# Those in front go first, so that a queue moves together.
		var from: Vector2i = waiting[0]
		for cell in waiting:
			if Hex.neighbor(cell, cells[cell].flow) not in waiting:
				from = cell
				break
		waiting.erase(from)
		var to := Hex.neighbor(from, cells[from].flow)
		if ground(to) == "rock": continue
		var unit := at(from)
		if unit != null and not unit.is_charger() and not unit.braced and not unit.boss and not perk(unit.team, "grip") and at(to) == null and not moves.any(func(m): return m.get("id", -1) == unit.id):
			unit.pos = to
			moves.append({"id": unit.id, "from": from, "to": to})
			if ground(to) == "abyss": drowned.append(unit)
		if loose.has(from) and not moves.any(func(m): return m.get("module", 0) == loose[from]) and not loose.has(to):
			moves.append({"module": loose[from], "from": from, "to": to, "lost": ground(to) == "abyss"})
			if ground(to) != "abyss": loose[to] = loose[from]
			loose.erase(from)
	if moves.is_empty(): return
	emit("current", {"moves": moves})
	for unit in drowned: swallow(unit)
	for move in moves:
		if move.has("id"): stick(by_id(move.id))

## Every vent throws whoever stands beside it. It is nobody's merit, so nobody gets the points.
func erupt() -> void:
	var vents: Array = cells.keys().filter(func(c): return has(c, "vent"))
	if vents.is_empty(): return
	emit("erupt", {"cells": vents})
	var thrown := {}
	for cell in vents:
		for dir in 6:
			var unit := at(Hex.neighbor(cell, dir))
			if unit == null or unit.is_charger() or thrown.has(unit.id) or perk(unit.team, "grip"): continue
			thrown[unit.id] = true
			push(unit, dir, Defs.VENT_PUSH)

## Chooses where the next crate lands, one round ahead and about equally far from both teams.
func foretell() -> void:
	crate = {}
	if not rule("crates") or (round_no + 1) % crate_every != 0 or round_no >= rounds: return
	var best := {}
	for cell in cells:
		if not free_floor(cell) or cells[cell].flow >= 0 or Hex.distance(cell, Vector2i.ZERO) >= boil: continue
		var far := []
		for who in teams:
			var crew := team(who)
			if not crew.is_empty(): far.append(crew.map(func(u): return Hex.distance(cell, u.pos)).min())
		if far.is_empty(): return
		var gap := maxi(1, far.max() - far.min())
		if not best.has(gap): best[gap] = []
		best[gap].append(cell)
	if best.is_empty(): return
	var spots: Array = best[best.keys().min()]
	crate = {"at": spots[rng.randi_range(0, spots.size() - 1)], "module": add_module(next_drop())}
	emit("shadow", crate.duplicate())

## What the crate brings: always something there is least of, and no more iron onto a floor full of it.
func next_drop() -> String:
	var there := {}
	var lying := 0
	for module in loose.values():
		there[kind_of(module)] = there.get(kind_of(module), 0) + 1
		if not is_supply(module): lying += 1
	for unit in units:
		if not unit.alive: continue
		for module in [unit.claw, unit.back] + Array(unit.belt): there[kind_of(module)] = there.get(kind_of(module), 0) + 1
	var kinds: Array = Defs.MODULES.keys() if rule("all") else Defs.BASIC
	if rng.randf() < Defs.SUPPLY_SHARE or lying >= Defs.CLUTTER: kinds = ["kit", "kit", "brew", "glue"] if rule("all") else ["kit"]
	if "glue" in kinds and fury_full > 0: kinds.append("espresso")
	# Nobody has anybody to play for when all are alone.
	if range(teams).all(func(who): return team(who).size() < 2): kinds = kinds.filter(func(k): return k != "speaker")
	var least: int = kinds.map(func(k): return there.get(k, 0)).min()
	kinds = kinds.filter(func(k): return there.get(k, 0) == least)
	return kinds[rng.randi_range(0, kinds.size() - 1)]

## Whoever stands under it catches it.
func land_crate() -> void:
	var to: Vector2i = crate.at
	if loose.has(to): to = nearest_free(to)
	var unit := at(to)
	emit("crate", {"at": to, "module": crate.module, "id": unit.id if unit != null else -1})
	lay(crate.module, to)
	if unit != null and not unit.is_charger() and not is_supply(crate.module) and fits(unit, crate.module): snap_on(unit)
	crate = {}

# --- building ----------------------------------------------------------------------

func add_module(kind: String) -> int:
	modules[modules.size() + 1] = kind
	return modules.size()

func add_unit(kind: String, who: int, cell: Vector2i, module := "") -> Borg:
	var unit := Borg.new()
	unit.id = units.size() + 1
	unit.kind = kind
	unit.team = who
	unit.pos = cell
	unit.dir = (5 if who == 0 else 2) if teams == 2 else Hex.toward(cell, Vector2i.ZERO)
	unit.max_hp = Defs.CHARGER_HP if kind == "charger" else Defs.borg(kind).hp
	unit.hp = unit.max_hp
	if module != "":
		var number := add_module(module)
		unit.set(slot_of(number), number)
	units.append(unit)
	return unit

## What a crew list says beyond kind and module.
func dress(unit: Borg, one: Dictionary) -> void:
	unit.boss = one.get("boss", false)
	unit.strikes = one.get("strikes", unit.strikes)
	if one.has("hp"): unit.max_hp = one.hp
	unit.max_hp += int(perk(unit.team, "tank"))
	unit.hp = unit.max_hp
	for kind in one.get("spares", []):
		if kind == "": continue
		var number := add_module(kind)
		var slot := slot_of(number)
		if unit.get(slot) == 0: unit.set(slot, number)
		else: unit.belt.append(number)

## Fingerprint of everything the rules depend on.
func checksum() -> int:
	var state := [side, round_no, winner, loose.keys(), loose.values(), crate, score, boil, fury]
	for unit in units: state.append([unit.id, unit.pos, unit.hp, unit.alive, unit.claw, unit.back, unit.steps, unit.acted, unit.braced, unit.stuck, unit.bubbled, unit.guard, unit.bounty_claimed, unit.used, unit.belt])
	return hash(state)
