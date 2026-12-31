class_name Brain
## The computer plays by the same rules as a person and sees nothing more. Pure data, so it may think in a thread.
## Levels: 3 is for children and mostly just wanders about, 0 leaves chances lying about, 1 takes the best thing at hand,
## 2 also asks what the others will do about it. The numbers are in saved games, so the order for people is in LADDER.

const WORTH := {"": 0.0, "saw": 4.0, "harpoon": 3.0, "hammer": 3.0, "torch": 4.0, "eel": 3.0, "mortar": 3.0, "catapult": 3.0, "plunger": 3.0, "battery": 4.0, "weight": 1.5, "magnet": 1.0, "bubble": 2.0, "rocket": 2.0, "armor": 3.0, "propeller": 3.0, "speaker": 2.5, "kit": 6.0, "brew": 0.8, "glue": 1.0, "espresso": 1.2}
const LADDER := [3, 0, 1, 2]
const SLOPPY := [6.0, 0.6, 0.0, 9.0]
const LAZY := [0.45, 0.0, 0.0, 0.6]      # how often it does not see a chance at all
const DOZY := [0.35, 0.0, 0.0, 0.6]      # how many of the crew do not think of hitting anybody this turn
const REPLIES := 4           # how many of its best ideas the clever one thinks through

## {"t": "move" | "swap" | "attack" | "end", ...}
static func decide(b: Battle, rng: RandomNumberGenerator, level := 1) -> Dictionary:
	var ideas := list(b, rng, SLOPPY[level], LAZY[level], DOZY[level])
	if ideas[0].do.t != "swap" and level == 2 and ideas.size() > 1:
		for idea in ideas.slice(0, REPLIES): idea.worth = idea.worth * 0.5 + after_reply(b, idea, rng) * 0.5
		ideas = ideas.slice(0, REPLIES)
		ideas.sort_custom(func(x, y): return x.worth > y.worth)
	return ideas[0].do

## The best single thing to do; what tests play with.
static func think(b: Battle, rng: RandomNumberGenerator, sloppy := 0.0) -> Dictionary: return list(b, rng, sloppy)[0].do

## Everything that beats doing nothing, the best first: {"do": command, "worth", "then": what follows the step}.
static func list(b: Battle, rng: RandomNumberGenerator, sloppy := 0.0, lazy := 0.0, dozy := 0.0) -> Array:
	var me := b.side
	var ideas := [{"do": {"t": "end"}, "worth": value(b, me) + 0.01, "then": {}}]
	for unit in b.team(me):
		var found := b.swappable(unit)
		if found != 0 and WORTH[b.kind_of(found)] > WORTH[b.kind_of(unit.get(b.slot_of(found)))]:
			return [{"do": {"t": "swap", "id": unit.id}, "worth": 0.0, "then": {}}]
		if unit.acted: continue
		var dozing := dozy > 0.0 and dozes(b, unit, dozy)
		var spots: Array = [unit.pos] + b.reachable(unit).keys()
		for cell in spots:
			var base := b
			if cell != unit.pos:
				base = b.clone()
				base.do_move(base.by_id(unit.id), cell)
				ideas.append({"do": {"t": "move", "id": unit.id, "to": cell}, "worth": value(base, me) + rng.randf() * sloppy, "then": {}})
			var actor := base.by_id(unit.id)
			if dozing: continue
			var idle := value(base, me)
			for weapon in Defs.WEAPONS:
				var aims := base.targets(actor, weapon)
				# It does not matter which of them a round blow is aimed at.
				if base.attack_of(actor, weapon) in Defs.ROUND: aims = aims.slice(0, 1)
				for at in aims:
					if lazy > 0.0 and rng.randf() < lazy: continue
					for turn in base.sides(actor, weapon, at):
						var trial := base.clone()
						trial.do_attack(trial.by_id(unit.id), weapon, at, turn)
						# Hitting a friend has to be good for something; the secretaries kept blowing at a manager nobody moves.
						var friend := base.at(at)
						if friend != null and friend.team == me and value(trial, me) <= idle + 0.001: continue
						var blow := {"t": "attack", "id": unit.id, "weapon": weapon, "at": at, "turn": turn}
						var here: bool = cell == unit.pos
						ideas.append({"do": blow if here else {"t": "move", "id": unit.id, "to": cell}, "worth": value(trial, me) + rng.randf() * sloppy, "then": {} if here else blow})
	var floor_worth: float = ideas[0].worth
	ideas = ideas.filter(func(i): return i.worth >= floor_worth)
	ideas.sort_custom(func(x, y): return x.worth > y.worth)
	return ideas

## The same answer for the whole turn, however many times it is asked.
static func dozes(b: Battle, unit: Borg, dozy: float) -> bool:
	return rand_from_seed(hash([b.round_no, unit.id, b.units.map(func(u): return u.kind)]))[0] / 4294967296.0 < dozy

## The next one of whoever may sit there: people first, then the computers from the mildest.
static func turn(level: int, way: int, lowest := 0) -> int:
	var all := range(lowest, 0) + LADDER
	return all[posmod(all.find(level) + way, all.size())]

## How things look once whoever comes next has had one good blow.
static func after_reply(b: Battle, idea: Dictionary, rng: RandomNumberGenerator) -> float:
	var me := b.side
	var trial := b.clone()
	obey(trial, idea.do)
	if not idea.then.is_empty() and trial.side == me: obey(trial, idea.then)
	if trial.side == me and trial.winner < 0:
		retreat(trial, trial.by_id(idea.do.get("id", 0)))
		trial.end_turn()
	if trial.winner >= 0 or trial.side == me: return value(trial, me)
	var answer: Dictionary = list(trial, rng)[0]
	obey(trial, answer.do)
	if not answer.then.is_empty() and trial.side != me: obey(trial, answer.then)
	return value(trial, me)

## With a propeller the blow is not the end: it goes where it is best off before the others answer.
static func retreat(b: Battle, unit: Borg) -> void:
	if unit == null or not unit.alive or unit.acted or unit.used.is_empty(): return
	var best := unit.pos
	var most := value(b, unit.team)
	for cell in b.reachable(unit):
		var trial := b.clone()
		trial.do_move(trial.by_id(unit.id), cell)
		var worth := value(trial, unit.team)
		if worth > most:
			most = worth
			best = cell
	if best != unit.pos: b.do_move(unit, best)

static func obey(b: Battle, c: Dictionary) -> bool:
	match c.t:
		"move": return b.do_move(b.by_id(c.id), c.to)
		"swap": return b.do_swap(b.by_id(c.id))
		"attack": return b.do_attack(b.by_id(c.id), c.weapon, c.at, c.turn)
	b.end_turn()
	return true

static func value(b: Battle, me: int) -> float:
	if b.winner >= 0: return 0.0 if b.winner == Battle.DRAW else (1000.0 - b.round_no if b.winner == me else -1000.0)
	var total := 0.0
	# With more than one opponent each of them matters less than oneself.
	var others := 1.0 if b.teams == 2 else 1.3 / (b.teams - 1)
	var scale := 3.0 if b.units.size() > b.teams else 4.0
	for unit in b.units:
		if not unit.alive: continue
		var worth := 0.0
		if unit.is_charger():
			worth = unit.hp * 3.0 + 5.0 + (0.0 if b.chargers(unit.team).size() == 2 else 9.0)
		else:
			worth = unit.hp * scale + 8.0 + WORTH[b.kind_of(unit.claw)] + WORTH[b.kind_of(unit.back)] + unit.belt.size()
			if unit.boss: worth += unit.hp * 4.0
			elif unit.kind == "giant": worth += 8.0
			var near := 99
			for other in b.units:
				if other.alive and other.team != unit.team: near = mini(near, Hex.distance(unit.pos, other.pos))
			if near == 99: near = 0
			worth -= near * 0.35
			if unit.bubbled: worth -= 1.5
			if not b.backers(unit).is_empty(): worth += 0.8
			if unit.stuck: worth -= 2.0
			if b.rumbling():
				for d in 6:
					if b.has(Hex.neighbor(unit.pos, d), "vent"): worth -= 1.0
			if not unit.braced and not unit.boss and near <= 4:
				for d in 6:
					if b.ground(Hex.neighbor(unit.pos, d)) == "abyss": worth -= 1.6
			var stream: int = b.cells[unit.pos].flow
			if stream >= 0 and b.ground(Hex.neighbor(unit.pos, stream)) == "abyss" and not unit.boss and not b.perk(unit.team, "grip"): worth -= 12.0
			for cell in b.loose:
				if b.fits(unit, b.loose[cell]): worth += WORTH[b.kind_of(b.loose[cell])] * maxi(0, 5 - Hex.distance(cell, unit.pos)) * 0.06
			var out := Hex.distance(unit.pos, Vector2i.ZERO) - b.boil
			if out > 0: worth -= 5.0 + out * 2.0
			match b.goal:
				"hill": worth += Defs.crew_slots(unit.kind) * (5.0 if unit.pos in b.hill else -0.6 * Hex.distance(unit.pos, Vector2i.ZERO))
				"reach":
					if unit.team == 0:
						var way := 99
						for cell in b.exits: way = mini(way, Hex.distance(unit.pos, cell))
						worth -= way * 1.8
		total += worth if unit.team == me else -worth * others
	if b.fury_full > 0:
		for who in b.teams: total += b.fury[who] * 3.0 / b.fury_full * (1.0 if who == me else -others)
	if b.goal in ["score", "hill"]:
		for who in b.teams: total += b.score[who] * (9.0 if b.goal == "score" else 14.0) * (1.0 if who == me else -others)
	return total
