class_name Battle
extends RefCounted
## Complete rules without any presentation. Every change is appended to `log` as an
## event dictionary, which the view replays. A clone of the battle is used for previews,
## so a preview can never differ from what then happens.

const NOWHERE := Vector2i(99, 99)

var cells := {}              # Vector2i -> {"t": "sand" | "rock" | "abyss", "flow": -1 or a direction, "vent"?, "anemone"?}
var biome := "reef"
var units: Array[Borg] = []
var modules := {}            # number -> kind; every module ever seen in this match
var loose := {}              # Vector2i -> number of the module lying there
var log: Array[Dictionary] = []
var side := 0
var first := 0
var round_no := 1
var game := 1                # index to Defs.GAMES
var winner := -1             # 0, 1, or 2 for a draw
var crate := {}              # {"at", "module"}: what is on its way down; its shadow is already visible
var rng := RandomNumberGenerator.new()
var torn := {}               # who already lost a module during this action
var chain := 0               # how many things went wrong for somebody in this action
var best_chain := 0
var tears := [0, 0]          # modules torn off by each side

func clone() -> Battle:
	var b := Battle.new()
	b.cells = cells           # the board itself never changes
	for unit in units: b.units.append(unit.clone())
	b.biome = biome
	b.modules = modules.duplicate(); b.loose = loose.duplicate(); b.crate = crate.duplicate()
	b.side = side; b.first = first; b.round_no = round_no; b.game = game; b.winner = winner
	b.best_chain = best_chain; b.tears = tears.duplicate()
	b.rng.seed = rng.seed; b.rng.state = rng.state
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

func slot_of(module: int) -> String: return Defs.MODULES[modules[module]].slot

func wears(unit: Borg, kind: String) -> bool:
	return kind_of(unit.claw) == kind or kind_of(unit.back) == kind

func ground(cell: Vector2i) -> String: return cells[cell].t if cells.has(cell) else "rock"

func has(cell: Vector2i, what: String) -> bool: return cells.has(cell) and cells[cell].get(what, false)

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
			if from != unit.pos and has(from, "anemone") and not flies: continue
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
	var free := {"claw": unit.claw == 0, "back": unit.back == 0}
	var count := 0
	for cell in way:
		if loose.has(cell) and free[slot_of(loose[cell])] and at(cell) == null:
			free[slot_of(loose[cell])] = false
			count += 1
	return count

## "base" is what the animal was born with, "claw" what is mounted on it.
func attack_of(unit: Borg, weapon: String) -> String:
	if unit.is_charger(): return ""
	return Defs.BORGS[unit.kind].attack if weapon == "base" else kind_of(unit.claw)

func can_attack(unit: Borg, weapon: String) -> bool:
	return unit.alive and unit.team == side and winner < 0 and not unit.acted and attack_of(unit, weapon) != ""

## First unit in a straight line; rocks and the rim of the board stop it, the abyss does not.
func ray(from: Vector2i, dir: int, reach: int) -> Borg:
	var cell := from
	for step in reach:
		cell = Hex.neighbor(cell, dir)
		if ground(cell) == "rock": return null
		var other := at(cell)
		if other != null: return other
	return null

func targets(unit: Borg, weapon: String) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not can_attack(unit, weapon): return result
	var how := attack_of(unit, weapon)
	var data: Dictionary = Defs.ATTACKS[how]
	if how == "magnet": return pulls(unit)
	for dir in 6:
		var other := ray(unit.pos, dir, data.range)
		if other == null: continue
		if how == "roll" and not rolls(unit, dir, other.pos): continue
		if how == "bubble" and other.bubbled: continue
		if other.is_charger() and (not data.chargers or other.team == side): continue
		if other.team == side and not data.friends: continue
		result.append(other.pos)
	return result

## The magnet takes the back of an opponent, or a module nobody stands on.
func pulls(unit: Borg) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for other in units:
		if other.alive and other.team != side and other.back != 0 and Hex.distance(unit.pos, other.pos) <= Defs.ATTACKS.magnet.range: result.append(other.pos)
	for cell in loose:
		if at(cell) == null and Hex.distance(unit.pos, cell) <= Defs.MAGNET_LOOSE: result.append(cell)
	return result

## The hermit needs a clear floor all the way to whoever it wants to hit.
func rolls(unit: Borg, dir: int, target: Vector2i) -> bool:
	var cell := Hex.neighbor(unit.pos, dir)
	while cell != target:
		if ground(cell) != "sand" or has(cell, "anemone"): return false
		cell = Hex.neighbor(cell, dir)
	return true

## The crab chooses between two ways to shove; everybody else has just one.
func sides(unit: Borg, weapon: String, target: Vector2i) -> Array[int]:
	var other := at(target)
	if attack_of(unit, weapon) == "shove" and other != null and not other.is_charger(): return [0, 1]
	return [0]

func shove_dir(unit: Borg, target: Vector2i, turn: int) -> int:
	return posmod(Hex.toward(unit.pos, target) + (1 if turn == 1 else -1), 6)

## Module that could be exchanged for one already worn, right where the unit stands.
func swappable(unit: Borg) -> int:
	if not unit.alive or unit.team != side or winner >= 0 or not loose.has(unit.pos): return 0
	return loose[unit.pos] if unit.get(slot_of(loose[unit.pos])) != 0 else 0

# --- what a player does ----------------------------------------------------------

func do_move(unit: Borg, to: Vector2i) -> bool:
	var paths := reachable(unit)
	if not paths.has(to): return false
	begin()
	unit.steps -= paths[to].size()
	travel(unit, paths[to], "fly" if wears(unit, "rocket") else "walk")
	return true

## Along a path of cells, picking up whatever fits. `how`: walk, fly or roll.
func travel(unit: Borg, path: Array, how: String) -> void:
	var walked: Array[Vector2i] = [unit.pos]
	for cell in path:
		var open := walkable(cell)       # somebody flying may be above a rock or somebody else
		unit.dir = Hex.toward(unit.pos, cell)
		unit.pos = cell
		walked.append(cell)
		if open and loose.has(cell) and unit.get(slot_of(loose[cell])) == 0:
			emit("walk", {"id": unit.id, "path": walked, "how": how})
			snap_on(unit)
			walked = [cell]
	if walked.size() > 1: emit("walk", {"id": unit.id, "path": walked, "how": how})

func do_swap(unit: Borg) -> bool:
	var found := swappable(unit)
	if found == 0: return false
	begin()
	var slot := slot_of(found)
	var old: int = unit.get(slot)
	unit.set(slot, found)
	loose[unit.pos] = old
	emit("swap", {"id": unit.id, "took": found, "left": old, "slot": slot, "at": unit.pos})
	return true

func do_attack(unit: Borg, weapon: String, target: Vector2i, turn := 0) -> bool:
	if target not in targets(unit, weapon) or turn not in sides(unit, weapon, target): return false
	begin()
	var how := attack_of(unit, weapon)
	var data: Dictionary = Defs.ATTACKS[how]
	var victim := at(target)
	var dir := Hex.toward(unit.pos, target) if how == "magnet" else Hex.line_dir(unit.pos, target)
	var foes := team(1 - side).size()
	unit.dir = dir
	unit.acted = true
	unit.steps = 0
	emit("attack", {"id": unit.id, "how": how, "weapon": weapon, "victim": victim.id if victim != null else -1, "at": target, "dir": dir})
	match how:
		"shove":
			var way := shove_dir(unit, target, turn)
			hit(victim, data.damage, way)
			push(victim, way, data.push)
		"blast": push(victim, dir, data.push)
		"snip", "saw": hit(victim, data.damage, dir)
		"punch":
			for blow in 2: hit(victim, data.damage, dir)
		"roll":
			var way: Array[Vector2i] = []
			var cell := Hex.neighbor(unit.pos, dir)
			while cell != target:
				way.append(cell)
				cell = Hex.neighbor(cell, dir)
			if not way.is_empty(): travel(unit, way, "roll")
			push(victim, dir, data.push)
		"magnet": attract(unit, victim, target)
		"bubble":
			victim.bubbled = true
			victim.braced = false
			emit("bubble", {"id": victim.id})
		"harpoon":
			hit(victim, data.damage, dir + 3)
			pull(victim, dir + 3, Hex.distance(unit.pos, victim.pos) - 1)
	# The boxer never stops at one.
	if unit.kind == "boxer" and unit.alive and winner < 0 and team(1 - side).size() < foes:
		unit.acted = false
		unit.steps = 0 if unit.stuck else 1
		emit("again", {"id": unit.id})
	close()
	return true

## Straight into a free slot, otherwise to the floor beside whoever pulls.
func attract(unit: Borg, victim: Borg, from: Vector2i) -> void:
	var module: int = victim.back if victim != null else loose[from]
	if victim != null:
		victim.back = 0
		torn[victim.id] = true
		tears[side] += 1
		chain += 1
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

## A blow takes the claw, a crash takes the back. A torn module softens the blow to one life.
func hit(unit: Borg, damage: int, dir: int, crash := false) -> void:
	if not unit.alive: return
	var force := damage
	if unit.braced: damage -= 1
	if unit.kind == "hermit" and not unit.guard and not crash:
		unit.guard = true
		damage -= 1
	var slot := "back" if crash else "claw"
	if not unit.is_charger() and not torn.has(unit.id) and unit.get(slot) != 0 and (crash or force >= 2):
		tear_off(unit, slot, dir)
		damage = mini(damage, 1)
	if damage <= 0:
		emit("held", {"id": unit.id})
		return
	unit.hp = maxi(0, unit.hp - damage)
	chain += 1
	emit("hurt", {"id": unit.id, "amount": damage, "hp": unit.hp})
	if unit.hp == 0: knock_out(unit, dir)

func tear_off(unit: Borg, slot: String, dir: int) -> void:
	var module: int = unit.get(slot)
	unit.set(slot, 0)
	torn[unit.id] = true
	chain += 1
	if unit.team != side: tears[side] += 1
	var to := landing(unit.pos, dir)
	emit("tear", {"id": unit.id, "module": module, "slot": slot, "from": unit.pos, "to": to, "lost": lands_in_abyss(to)})
	lay(module, to)

## One cell behind whoever was hit. If there is no room, clockwise around, then the nearest free cell.
func landing(from: Vector2i, dir: int) -> Vector2i:
	var behind := Hex.neighbor(from, dir)
	if ground(behind) == "abyss" or free_floor(behind): return behind
	if ground(behind) == "rock" and free_floor(from): return from
	for turn in range(1, 6):
		var cell := Hex.neighbor(from, dir + turn)
		if free_floor(cell): return cell
	return nearest_free(from)

func free_floor(cell: Vector2i) -> bool: return walkable(cell) and not loose.has(cell)

func nearest_free(from: Vector2i) -> Vector2i:
	var best := NOWHERE
	for cell in cells:
		if free_floor(cell) and (best == NOWHERE or Hex.distance(from, cell) < Hex.distance(from, best)): best = cell
	return best

func lands_in_abyss(cell: Vector2i) -> bool: return cell == NOWHERE or ground(cell) == "abyss"

func lay(module: int, cell: Vector2i) -> void:
	if not lands_in_abyss(cell): loose[cell] = module

func snap_on(unit: Borg) -> void:
	var module: int = loose[unit.pos]
	var slot := slot_of(module)
	loose.erase(unit.pos)
	unit.set(slot, module)
	emit("snap", {"id": unit.id, "module": module, "slot": slot, "at": unit.pos})

func push(unit: Borg, dir: int, distance: int) -> void:
	if not unit.alive or unit.is_charger() or distance <= 0: return
	dir = posmod(dir, 6)
	if unit.braced:
		emit("held", {"id": unit.id})
		return
	if unit.bubbled: distance = 99
	if wears(unit, "weight"): distance = mini(distance, 1)
	var path: Array[Vector2i] = [unit.pos]
	for step in distance:
		var to := Hex.neighbor(unit.pos, dir)
		var other := at(to)
		if ground(to) == "rock" or other != null:
			if path.size() > 1: emit("slide", {"id": unit.id, "path": path})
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
		if ground(to) == "abyss" or has(to, "anemone"): break
	emit("slide", {"id": unit.id, "path": path})
	if ground(unit.pos) == "abyss": swallow(unit)
	else: stick(unit)

func pop(unit: Borg) -> void:
	if not unit.bubbled: return
	unit.bubbled = false
	emit("pop", {"id": unit.id})

## Whoever did not come on their own is glued to the anemone.
func stick(unit: Borg) -> void:
	if not unit.alive or not has(unit.pos, "anemone"): return
	pop(unit)
	unit.stuck = true
	unit.steps = 0
	chain += 1
	emit("stuck", {"id": unit.id})

## The harpoon only drags: whatever is in the way stops it without a crash.
func pull(unit: Borg, dir: int, distance: int) -> void:
	if not unit.alive or unit.is_charger() or distance <= 0: return
	if unit.braced:
		emit("held", {"id": unit.id})
		return
	if wears(unit, "weight"): distance = mini(distance, 1)
	var path: Array[Vector2i] = [unit.pos]
	for step in distance:
		var to := Hex.neighbor(unit.pos, dir)
		if ground(to) == "rock" or at(to) != null: break
		unit.pos = to
		path.append(to)
		if ground(to) == "abyss" or has(to, "anemone"): break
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
	emit("out", {"id": unit.id, "at": unit.pos, "dropped": dropped})
	judge()

func judge() -> void:
	if winner >= 0: return
	var beaten := [0, 1].map(func(who): return team(who).is_empty() or chargers(who).is_empty())
	if beaten[0] and beaten[1]: winner = 2
	elif beaten[0]: winner = 1
	elif beaten[1]: winner = 0

# --- turns -----------------------------------------------------------------------

func start() -> void:
	side = first
	foretell()
	start_turn()

func start_turn() -> void:
	var team_now := team(side)
	var steps := Defs.FIRST_STEPS if round_no == 1 and side == first else Defs.STEPS
	for unit in team_now:
		if wears(unit, "battery"): steps += 1
	for unit in team_now:
		unit.acted = false
		unit.braced = false
		unit.guard = false
		unit.steps = 0 if unit.stuck else steps
	emit("turn", {"side": side, "round": round_no})
	# Whoever was shoved onto a module gets it now.
	for unit in team_now:
		if loose.has(unit.pos) and unit.get(slot_of(loose[unit.pos])) == 0: snap_on(unit)

func end_turn() -> void:
	if winner >= 0: return
	begin()
	if rule("brace"):
		var dug_in := team(side).filter(func(u): return not u.acted and not u.bubbled)
		for unit in dug_in: unit.braced = true
		if not dug_in.is_empty(): emit("brace", {"ids": dug_in.map(func(u): return u.id)})
	for unit in team(side):
		unit.stuck = false
		pop(unit)
	if side != first:
		flow()
		if winner < 0 and rumbling(): erupt()
		if winner >= 0: return
		round_no += 1
		if round_no > Defs.ROUNDS:
			round_no = Defs.ROUNDS
			var gap := strength(0) - strength(1)
			winner = 2 if gap == 0 else (0 if gap > 0 else 1)
			return
		if not crate.is_empty(): land_crate()
		foretell()
	side = 1 - side
	start_turn()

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
		if unit != null and not unit.is_charger() and not unit.braced and at(to) == null and not moves.any(func(m): return m.get("id", -1) == unit.id):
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
	var before := tears.duplicate()
	emit("erupt", {"cells": vents})
	var thrown := {}
	for cell in vents:
		for dir in 6:
			var unit := at(Hex.neighbor(cell, dir))
			if unit == null or unit.is_charger() or thrown.has(unit.id): continue
			thrown[unit.id] = true
			push(unit, dir, Defs.VENT_PUSH)
	tears = before

## Chooses where the next crate lands, one round ahead and about equally far from both teams.
func foretell() -> void:
	crate = {}
	if not rule("crates") or (round_no + 1) % Defs.CRATE_EVERY != 0 or round_no >= Defs.ROUNDS: return
	var best := {}
	for cell in cells:
		if not free_floor(cell) or cells[cell].flow >= 0: continue
		var far := [99, 99]
		for who in 2:
			for unit in team(who): far[who] = mini(far[who], Hex.distance(cell, unit.pos))
		var gap := maxi(1, absi(far[0] - far[1]))
		if not best.has(gap): best[gap] = []
		best[gap].append(cell)
	if best.is_empty(): return
	var spots: Array = best[best.keys().min()]
	var kinds: Array = Defs.MODULES.keys() if rule("all") else Defs.BASIC
	crate = {"at": spots[rng.randi_range(0, spots.size() - 1)], "module": add_module(kinds[rng.randi_range(0, kinds.size() - 1)])}
	emit("shadow", crate.duplicate())

## Whoever stands under it catches it.
func land_crate() -> void:
	var to: Vector2i = crate.at
	if loose.has(to): to = nearest_free(to)
	var unit := at(to)
	emit("crate", {"at": to, "module": crate.module, "id": unit.id if unit != null else -1})
	lay(crate.module, to)
	if unit != null and not unit.is_charger() and unit.get(slot_of(crate.module)) == 0: snap_on(unit)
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
	unit.dir = 5 if who == 0 else 2
	unit.max_hp = Defs.CHARGER_HP if kind == "charger" else Defs.BORGS[kind].hp
	unit.hp = unit.max_hp
	if module != "":
		var number := add_module(module)
		unit.set(slot_of(number), number)
	units.append(unit)
	return unit

## Fingerprint of everything the rules depend on.
func checksum() -> int:
	var state := [side, round_no, winner, loose.keys(), loose.values(), crate]
	for unit in units: state.append([unit.id, unit.pos, unit.hp, unit.alive, unit.claw, unit.back, unit.steps, unit.acted, unit.braced, unit.stuck, unit.bubbled, unit.guard])
	return hash(state)
