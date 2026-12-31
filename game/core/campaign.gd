class_name Campaign
extends RefCounted
## One claim, eleven offices: where the crew has been, who is in it and what it managed to tear off on the way.
## Only data and rules; the words are in Story, the pictures in CampaignScreen.

## at: place on the map (0 to 1 across, office floor down). next: what opens after a win; of two only one gets visited.
## crew: how many may go. foes: see LevelGen.make. The rest goes straight into the rules.
const MISSIONS := {
	"gate": {"at": Vector2(0.5, 0), "next": ["depot", "mail"], "crew": 2, "biome": "reef", "goal": "crew", "gain": "lobster",
		"foes": [{"kind": "crab", "module": "saw", "hp": 4}, {"kind": "shrimp", "module": "weight", "hp": 4}]},
	"depot": {"at": Vector2(0.24, 1), "next": ["queue"], "crew": 3, "biome": "wreck", "goal": "score", "target": 6, "crates": 1, "loot": 1, "gain": "hermit", "perk": true,
		"foes": [{"kind": "hermit", "module": "magnet"}, {"kind": "crab", "module": "battery"}, {"kind": "hermit", "module": "armor", "hp": 4}]},
	"mail": {"at": Vector2(0.76, 1), "next": ["queue"], "crew": 3, "biome": "reef", "goal": "crew", "chargers": [1], "gain": "hermit", "perk": true,
		"foes": [{"kind": "shrimp", "module": "bubble"}, {"kind": "shrimp", "module": "weight", "hp": 3}, {"kind": "lobster", "module": "battery"}]},
	"queue": {"at": Vector2(0.5, 2), "next": ["lunch"], "crew": 3, "biome": "vents", "goal": "hill", "target": 4, "gain": "crayfish", "perk": true,
		"foes": [{"kind": "crab", "module": "weight"}, {"kind": "hermit", "module": "plunger"}, {"kind": "boxer", "module": "rocket"}]},
	"lunch": {"at": Vector2(0.5, 3), "next": ["canteen", "nursery"], "crew": 3, "biome": "garden", "goal": "survive", "rounds": 6, "loot": 1, "gain": "fiddler",
		"foes": [{"kind": "lobster", "module": "harpoon", "hp": 4}, {"kind": "crab", "module": "propeller"}],
		"waves": [{"round": 3, "team": 1, "at": Vector2i(3, 0), "units": [{"kind": "shrimp", "module": "saw", "hp": 4}]}, {"round": 5, "team": 1, "at": Vector2i(0, -3), "units": [{"kind": "lobster", "module": "battery", "hp": 3}]}]},
	"canteen": {"at": Vector2(0.24, 4), "next": ["lawyer"], "crew": 3, "biome": "vents", "goal": "crew", "boil": 3, "crates": 1, "gain": "isopod", "perk": true,
		"foes": [{"kind": "lobster", "module": "saw", "spares": ["armor"]}, {"kind": "crab", "module": "torch"}, {"kind": "hermit", "module": "battery"}]},
	"nursery": {"at": Vector2(0.76, 4), "next": ["lawyer"], "crew": 3, "biome": "garden", "goal": "crew", "crates": 1, "gain": "isopod", "perk": true,
		"foes": [{"kind": "shrimp", "module": "bubble", "hp": 2}, {"kind": "shrimp", "module": "rocket", "hp": 2}, {"kind": "shrimp", "module": "eel", "hp": 2}, {"kind": "shrimp", "module": "speaker", "hp": 2}, {"kind": "crab", "module": "magnet", "hp": 5}]},
	"lawyer": {"at": Vector2(0.5, 5), "next": ["stamp"], "crew": 1, "strikes": 2, "more": 4, "crates": 1, "loot": 1, "biome": "reef", "goal": "crew", "gain": "boxer",
		"foes": [{"kind": "boxer", "module": "saw", "spares": ["armor", "hammer", "weight"], "hp": 9}]},
	"stamp": {"at": Vector2(0.5, 6), "next": ["boss"], "crew": 3, "biome": "wreck", "goal": "reach", "rounds": 8, "exits": [Vector2i(4, 0), Vector2i(4, -4)], "gain": "spiny", "perk": true,
		"foes": [{"kind": "crab", "module": "mortar", "spares": ["weight"]}, {"kind": "lobster", "module": "bubble"}, {"kind": "hermit", "module": "catapult"}, {"kind": "shrimp", "module": "battery"}]},
	"boss": {"at": Vector2(0.5, 7), "next": ["self"], "crew": 3, "biome": "vents", "goal": "boss", "rounds": 12, "crates": 1,
		"foes": [{"kind": "lobster", "module": "saw", "spares": ["armor", "harpoon", "weight", "magnet"], "hp": 10, "strikes": 2, "boss": true}, {"kind": "shrimp", "module": "bubble", "hp": 3}, {"kind": "shrimp", "module": "weight", "hp": 3}]},
	"self": {"at": Vector2(0.5, 8), "next": [], "crew": 3, "biome": "wreck", "goal": "crew", "boil": 4, "crates": 1, "foes": []},
}
const HEROES := ["crab", "shrimp"]
const START := ["saw", "battery", "weight"]
const LEAST := 4             # so many modules the crew always has; the insurance pays for the rest
const MOST := 10             # and more do not fit into the hold; of what there is twice one goes first
const CHOICES := 3
static var SAVE: String:
	get: return "user://%skampan.json" % ("test_%d_" % OS.get_process_id() if OS.has_environment("SEABORGS_TEST") else "")

var done: Array = []         # missions won, in order
var roster: Array = HEROES.duplicate()
var garage: Array = START.duplicate()      # every module the crew owns, worn ones included
var fit: Array = []          # {"kind", "claw", "back", "pocket"} of whoever goes, the first ones first
var perks: Array = []
var offer: Array = []        # perks waiting for a choice
var fails := {}              # mission -> how often it was lost
var level := 0               # of the rivals, see Brain
var heard: Array = []        # stories already told
var crossroads := false      # the boss is beaten and the claim may be settled
var ended := ""              # "peace" or "screw"

func _init() -> void: tidy()

func open() -> Array: return [] if ended != "" or crossroads else (["gate"] if done.is_empty() else MISSIONS[done[-1]].next)

# --- the crew ---------------------------------------------------------------------------

## Three places, no animal twice, nothing worn that is not in the garage; empty places get what is left.
func tidy(fill := true) -> void:
	for i in 3:
		if i >= fit.size(): fit.append({"kind": "", "claw": "", "back": "", "pocket": ""})
		if fit[i].kind == "" and i < roster.size(): fit[i].kind = roster.filter(func(k): return fit.all(func(f): return f.kind != k)).front()
	var left := garage.duplicate()
	for one in fit:
		for slot in ["claw", "back", "pocket"]:
			if one[slot] == "" : continue
			if one[slot] in left and one.kind != "" and (slot != "pocket" or "pocket" in perks): left.erase(one[slot])
			else: one[slot] = ""
	if not fill: return
	left.sort_custom(func(a, b): return Brain.WORTH[a] > Brain.WORTH[b])
	for one in fit:
		if one.kind == "": continue
		for slot in ["claw", "back"]:
			if one[slot] != "": continue
			for kind in left:
				if Defs.MODULES[kind].slot != slot: continue
				one[slot] = kind
				left.erase(kind)
				break

## What nobody wears: kind -> how many.
func stock() -> Dictionary:
	var left := garage.duplicate()
	for one in fit: for slot in ["claw", "back", "pocket"]: left.erase(one[slot])
	var result := {}
	for kind in Defs.MODULES: if kind in left: result[kind] = left.count(kind)
	return result

func turn_kind(index: int, way: int) -> void:
	var here: String = fit[index].kind
	if here == "" : return
	var next: String = roster[posmod(roster.find(here) + way, roster.size())]
	# Whoever stands elsewhere changes places with this one; the modules stay where they are.
	for one in fit: if one.kind == next: one.kind = here
	fit[index].kind = next

## Who else is moved when this place takes the next one: they would change places. -1 for nobody.
func partner(index: int, way := 1) -> int:
	var next: String = roster[posmod(roster.find(fit[index].kind) + way, roster.size())]
	for i in fit.size(): if i != index and fit[i].kind == next: return i
	return -1

func turn_part(index: int, slot: String, way := 1) -> void: fit[index][slot] = next_part(index, slot, way)

## What this slot would take next; "" takes off what is there.
func next_part(index: int, slot: String, way := 1) -> String:
	var left := stock()
	var choices := [""] + left.keys().filter(func(k): return slot == "pocket" or Defs.MODULES[k].slot == slot)
	var now: String = fit[index][slot]
	if now != "" and now not in choices: choices.insert(1, now)
	choices.sort_custom(func(a, b): return Defs.MODULES.keys().find(a) < Defs.MODULES.keys().find(b))
	return choices[posmod(choices.find(now) + way, choices.size())]

# --- the matches ------------------------------------------------------------------------

## What LevelGen.make needs for this mission.
func setup(id: String, level_seed: int) -> Dictionary:
	var plan: Dictionary = MISSIONS[id].duplicate(true)
	# Who keeps losing gets a discount for loyal customers.
	var mercy := 2 if level == 3 else mini(2, maxi(0, int(fails.get(id, 0)) - 1))      # children have it from the start
	var mine := []
	for one in fit.slice(0, plan.crew):
		if one.kind != "": mine.append({"kind": one.kind, "module": "", "spares": [one.claw, one.back, one.pocket], "hp": Defs.BORGS[one.kind].hp + mercy + plan.get("more", 0)})
	var foes: Array = plan.foes
	if id == "self": foes = mine.map(func(one): return {"kind": one.kind, "module": "", "spares": one.spares.duplicate(), "hp": Defs.BORGS[one.kind].hp})
	plan.merge({"chargers": false})
	for key in ["at", "next", "crew", "gain", "perk", "foes", "more"]: plan.erase(key)
	plan.merge({"mode": "match", "game": 2, "seed": level_seed, "first": 0, "crews": [mine, foes], "perks": {0: perks.duplicate()}}, true)
	return plan

## The board after a victory decides what the crew owns now: worn, in pockets, on the floor. What enemies kept is theirs.
func win(id: String, b: Battle) -> void:
	var before := garage.duplicate()
	var plan: Dictionary = MISSIONS[id]
	var gone: Array = fit.slice(0, plan.crew)
	garage = []
	for kind in stock_of(before, gone): garage.append(kind)
	var mine := b.units.filter(func(u): return u.team == 0)
	for i in gone.size():
		var one: Dictionary = gone[i]
		if one.kind == "" : continue
		for slot in ["claw", "back", "pocket"]: one[slot] = ""
		var unit: Borg = mine[i]
		if not unit.alive: continue
		for slot in ["claw", "back"]: one[slot] = b.kind_of(unit.get(slot))
		for number in [unit.claw, unit.back] + Array(unit.belt): if number != 0: garage.append(b.kind_of(number))
	for number in b.loose.values(): if not b.is_supply(number): garage.append(b.kind_of(number))
	var rng := dice()
	while garage.size() < LEAST: garage.append(Defs.BASIC[rng.randi() % Defs.BASIC.size()])
	trim()
	done.append(id)
	if plan.has("gain") and plan.gain not in roster: roster.append(plan.gain)
	if plan.get("perk", false):
		var free := Defs.PERKS.filter(func(p): return p not in perks)
		offer = []
		for i in mini(CHOICES, free.size()): offer.append(free.pop_at(rng.randi() % free.size()))
	if id == "boss": crossroads = true
	if id == "self": ended = "screw"
	tidy()

## Over the limit the shelf loses doubles first, then what is worth least; what somebody wears stays.
func trim() -> void:
	while garage.size() > MOST:
		var shelf := stock()
		if shelf.is_empty(): return
		var kinds := shelf.keys()
		kinds.sort_custom(func(a, b): return garage.count(a) * 10.0 - Brain.WORTH[a] > garage.count(b) * 10.0 - Brain.WORTH[b])
		garage.erase(kinds[0])

## The garage without what those who went had on them.
static func stock_of(all: Array, gone: Array) -> Array:
	var left := all.duplicate()
	for one in gone: for slot in ["claw", "back", "pocket"]: left.erase(one[slot])
	return left

func lose(id: String) -> void: fails[id] = int(fails.get(id, 0)) + 1

func choose(perk: String) -> void:
	perks.append(perk)
	offer = []
	tidy()

## The last question: sign, or insist.
func decide(sign: bool) -> void:
	crossroads = false
	if sign: ended = "peace"

## The same campaign offers the same things, however often it is opened.
func dice() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([done, garage])
	return rng

# --- on the disk ------------------------------------------------------------------------

const KEPT := ["done", "roster", "garage", "fit", "perks", "offer", "fails", "level", "heard", "crossroads", "ended"]

func save() -> void:
	var data := {}
	for key in KEPT: data[key] = get(key)
	Store.write(SAVE, data)

static func exists() -> bool: return Store.exists(SAVE)

## A damaged file starts the campaign again rather than breaking the game.
static func restore() -> Campaign:
	var fresh := Campaign.new()
	if not exists(): return fresh
	var data := Store.read(SAVE)
	if data.is_empty(): return fresh
	var c := Campaign.new()
	for key in KEPT:
		if not data.has(key): continue
		if typeof(data[key]) == typeof(c.get(key)): c.set(key, data[key])
		elif data[key] is float and c.get(key) is int: c.set(key, int(data[key]))
	var sound: bool = c.done.all(func(m): return MISSIONS.has(m)) and c.roster.all(func(k): return Defs.BORGS.has(k)) and c.garage.all(func(m): return Defs.MODULES.has(m)) \
		and c.perks.all(func(p): return p in Defs.PERKS) and c.offer.all(func(p): return p in Defs.PERKS) and c.roster.size() >= 2 and c.ended in ["", "peace", "screw"] \
		and c.fit.all(func(f): return f is Dictionary and f.has_all(["kind", "claw", "back", "pocket"]) and (f.kind == "" or f.kind in c.roster and c.fit.filter(func(o): return o is Dictionary and o.get("kind") == f.kind).size() == 1))
	if not sound: return fresh
	c.level = clampi(c.level, 0, 3)
	# A campaign from an older version: whoever joins after a mission that is already done has not come yet.
	for id in c.done: if MISSIONS[id].has("gain") and MISSIONS[id].gain not in c.roster: c.roster.append(MISSIONS[id].gain)
	c.tidy(false)
	return c

# --- for tests --------------------------------------------------------------------------

## A crew as it usually looks when it gets there.
func trial(id: String, level_seed: int) -> Dictionary:
	reach(id, level_seed)
	return setup(id, level_seed)

func reach(id: String, level_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = level_seed
	var floor_now := int(MISSIONS[id].at.y)
	for other in MISSIONS:
		var plan: Dictionary = MISSIONS[other]
		if plan.at.y < floor_now and plan.has("gain") and plan.gain not in roster: roster.append(plan.gain)
	for i in floor_now: garage.append(Defs.MODULES.keys()[rng.randi() % Defs.MODULES.size()])
	var free := Defs.PERKS.duplicate()
	for i in [0, 0, 1, 2, 2, 3, 3, 4, 4][floor_now]: perks.append(free.pop_at(rng.randi() % free.size()))
	fit = []
	var kinds := roster.duplicate()
	for i in mini(3, kinds.size()): fit.append({"kind": kinds.pop_at(rng.randi() % kinds.size()), "claw": "", "back": "", "pocket": ""})
	tidy()
