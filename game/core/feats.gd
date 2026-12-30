class_name Feats
extends RefCounted
## Ten achievements, one for every leg of a decapod; whoever has them all gets the tenth crustacean.
## It only watches what the rules report about a match and never changes anything in it.

const LIST := ["swim", "back", "taxi", "alibi", "pair", "soup", "bare", "last", "nine", "boss"]
const REWARD := "scampi"

## Only what people at this computer do counts; the app says which teams these are.
var got: Array = []          # what has just been earned and not collected yet
var crews: Array = []        # kinds that have won so far
var stolen := {}             # module -> the teams that tore it off somebody else
var armed: Array = []        # teams that have attacked with a claw module
var thrown := {}             # own ones that somebody of the crew has moved this turn
var late := false            # did not see the match from its start, so nobody knows what was not done in it

static func whole(earned: Array) -> bool: return LIST.all(func(key): return key in earned)

func pack() -> Dictionary: return {"stolen": stolen, "armed": armed, "thrown": thrown, "late": late}

func refill(data: Variant) -> void:
	late = not data is Dictionary or not data.get("stolen") is Dictionary or not data.get("armed") is Array or not data.get("thrown") is Dictionary
	if late: return
	stolen = data.stolen
	armed = data.armed
	thrown = data.thrown
	late = data.get("late", false) == true

func earn(key: String) -> void: if key not in got: got.append(key)

## `log` is what the rules said about one command, `mine` the teams of the people here, `battle` how it ended.
func see(log: Array[Dictionary], battle: Battle, mine: Array) -> void:
	var blow := {}           # the attack that is going on
	var cause := ""          # or what the sea is doing
	var fallen := []         # rivals this blow has got rid of
	var side := -1
	for event in log:
		var unit := battle.by_id(event.get("id", -1))
		match event.type:
			"attack":
				blow = event.duplicate()
				side = unit.team
				if event.weapon == "claw" and side not in armed: armed.append(side)
				blow.module = blow_module(battle, unit, log) if event.weapon == "claw" else 0
			"turn":
				thrown.clear()
				cause = ""
				blow = {}
			"current", "erupt": cause = "sea"
			"scald": cause = "soup"
			"tear", "attract":
				var victim := unit if event.type == "tear" else battle.by_id(event.victim)
				if victim != null and side >= 0 and victim.team != side:
					var takers: Array = stolen.get(event.module, [])
					if side not in takers: takers.append(side)
					stolen[event.module] = takers
			"slide": if not blow.is_empty() and unit.team == side and unit.id != blow.id: thrown[unit.id] = true
			"trade":
				var other := battle.by_id(event.other)
				if other.team == side: thrown[other.id] = true
			"fall", "out":
				if unit.is_charger(): continue
				if not blow.is_empty():
					if side not in mine or unit.team == side: continue
					fallen.append(unit.id)
					if event.type == "fall": earn("swim")
					if side in stolen.get(blow.module, []): earn("back")
					if thrown.has(blow.id): earn("taxi")
					if fallen.size() == 2: earn("pair")
				elif cause != "" and mine.any(func(who): return who != unit.team and not battle.team(who).is_empty()): earn("alibi" if cause == "sea" else "soup")
	if battle.winner >= 0 and battle.winner in mine: won(battle)

## The module it was done with. The blow itself may have cost it, so the log is asked first.
static func blow_module(battle: Battle, unit: Borg, log: Array[Dictionary]) -> int:
	for event in log:
		if event.type == "tear" and event.id == unit.id and event.slot == "claw": return event.module
		if event.type == "out" and event.id == unit.id:
			for one in event.dropped: if one.slot == "claw": return one.module
		if event.type == "fall" and event.id == unit.id:
			for module in event.modules: if battle.slot_of(module) == "claw": return module
	return unit.claw

func won(battle: Battle) -> void:
	var who := battle.winner
	var crew := battle.units.filter(func(u): return u.team == who and not u.is_charger())
	var left := battle.team(who)
	for unit in crew: if Defs.BORGS.has(unit.kind) and unit.kind not in crews: crews.append(unit.kind)
	if Defs.BORGS.keys().all(func(kind): return kind in crews): earn("nine")
	# A crew of one is always on its last leg.
	if crew.size() > 1 and left.size() == 1 and left[0].hp <= 2: earn("last")
	# The first two games are there to teach what modules are for.
	if not late and battle.rule("all") and who not in armed: earn("bare")
	if battle.boss_of(1 - who) != null and battle.teams == 2: earn("boss")
