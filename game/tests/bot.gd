## Plays by the same rules as a person. Used only by tests: it looks for the best single step or attack.
const WORTH := {"": 0.0, "saw": 4.0, "harpoon": 3.0, "battery": 4.0, "weight": 1.5, "magnet": 1.0, "bubble": 2.0, "rocket": 2.0, "armor": 1.8}

## {"t": "move" | "swap" | "attack" | "end", ...}
static func think(b: Battle, rng: RandomNumberGenerator, sloppy := 0.0) -> Dictionary:
	var me := b.side
	var best := {"t": "end"}
	var top := value(b, me) + 0.01
	for unit in b.team(me):
		var spots: Array = [unit.pos] + b.reachable(unit).keys()
		for cell in spots:
			var base := b
			if cell != unit.pos:
				base = b.clone()
				base.do_move(base.by_id(unit.id), cell)
				var worth := value(base, me) + rng.randf() * sloppy
				if worth > top: top = worth; best = {"t": "move", "id": unit.id, "to": cell}
			var actor := base.by_id(unit.id)
			var found := base.swappable(actor)
			if found != 0 and WORTH[base.kind_of(found)] > WORTH[base.kind_of(actor.get(base.slot_of(found)))] and cell == unit.pos:
				return {"t": "swap", "id": unit.id}
			for weapon in ["base", "claw"]:
				for at in base.targets(actor, weapon):
					for turn in base.sides(actor, weapon, at):
						var trial := base.clone()
						trial.do_attack(trial.by_id(unit.id), weapon, at, turn)
						var worth := value(trial, me) + rng.randf() * sloppy
						if worth <= top: continue
						top = worth
						best = {"t": "attack", "id": unit.id, "weapon": weapon, "at": at, "turn": turn} if cell == unit.pos else {"t": "move", "id": unit.id, "to": cell}
	return best

static func obey(b: Battle, c: Dictionary) -> bool:
	match c.t:
		"move": return b.do_move(b.by_id(c.id), c.to)
		"swap": return b.do_swap(b.by_id(c.id))
		"attack": return b.do_attack(b.by_id(c.id), c.weapon, c.at, c.turn)
	b.end_turn()
	return true

static func value(b: Battle, me: int) -> float:
	if b.winner >= 0: return 0.0 if b.winner == 2 else (1000.0 - b.round_no if b.winner == me else -1000.0)
	var total := 0.0
	for unit in b.units:
		if not unit.alive: continue
		var worth := 0.0
		if unit.is_charger():
			worth = unit.hp * 3.0 + 5.0 + (0.0 if b.chargers(unit.team).size() == 2 else 9.0)
		else:
			worth = unit.hp * 3.0 + 8.0 + WORTH[b.kind_of(unit.claw)] + WORTH[b.kind_of(unit.back)]
			var near := 99
			for other in b.units:
				if other.alive and other.team != unit.team: near = mini(near, Hex.distance(unit.pos, other.pos))
			worth -= near * 0.35
			if unit.bubbled: worth -= 1.5
			if unit.stuck: worth -= 2.0
			if b.rumbling():
				for d in 6:
					if b.has(Hex.neighbor(unit.pos, d), "vent"): worth -= 1.0
			if not unit.braced and near <= 4:
				for d in 6:
					if b.ground(Hex.neighbor(unit.pos, d)) == "abyss": worth -= 1.6
			var stream: int = b.cells[unit.pos].flow
			if stream >= 0 and b.ground(Hex.neighbor(unit.pos, stream)) == "abyss": worth -= 12.0
			for cell in b.loose:
				if unit.get(b.slot_of(b.loose[cell])) == 0: worth += WORTH[b.kind_of(b.loose[cell])] * maxi(0, 5 - Hex.distance(cell, unit.pos)) * 0.06
		total += worth if unit.team == me else -worth
	return total
